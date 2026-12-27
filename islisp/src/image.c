/* An image: all cells and what is in blocks beside them, in a file. islisp begins with one that is made when we build, and save-image makes one of a
 * program. The same functions write and read it. It is the same file on both machines: words have their upper byte first, and so have floats and the
 * digits of long integers */
#include "lisp.h"

#define BLOCK 8192u
#ifndef BUILD
#define BUILD 0
#endif
static FILE *file;
static byte saving, wrong1;
byte loaded = 0;                        /* there was one */
val startup = NIL;                      /* what a program's image calls */

#ifdef OS9
#include <os9.h>
/* fread looks at each byte. This reads into the room for codes, whole sectors, and copies */
#define ROOM 1792
static int at, left;
static int get(byte *p, int n)
{
    struct registers r;
    int k, all = n;

    for (; n; n -= k, p += k, at += k, left -= k) {
        if (!left) {
            r.rg_a = file->_path; r.rg_x = (unsigned)code; r.rg_y = ROOM;
            if (_os9(I_READ, &r) < 0) return 0;
            left = r.rg_y; at = 0;
        }
        k = n > left ? left : n;
        memcpy(p, code + at, k);
    }
    return all;
}
#else
#define get(p, n) fread(p, 1, n, file)
#endif

static void bytes(void *p, int n)
{
    if (wrong1) return;
    if (saving) { if (fwrite(p, 1, n, file) != n) wrong1 = 1; }
    else if (get(p, n) != n) wrong1 = 1;
}
static void words(void *p, int n)
{
#ifdef OS9
    bytes(p, 2 * n);
#else
    unsigned short *w = p;
    byte b[2];

    for (; n; n--, w++) { b[0] = *w >> 8; b[1] = *w; bytes(b, 2); *w = b[0] << 8 | b[1]; }
#endif
}

/* the first n bytes of a block, in pieces of 256; those without a mark are left out, and are 0 */
#define PIECE 256
static void block(int b, int n, byte *m)
{
    static char buf[PIECE], none[PIECE];
    unsigned p;
    int k, j;

    for (p = 0; p < n; p += k) {
        k = n - p > PIECE ? PIECE : n - p;
        j = 0;
        if (m) while (j < PIECE / 32 && !*m) { j++; m++; }
        if (j == PIECE / 32) { if (!saving) putbig(b, p, none, k); continue; }
        if (m) m += PIECE / 32 - j;
        if (saving) getbig(b, p, buf, k);
        bytes(buf, k);
        if (!saving) putbig(b, p, buf, k);
    }
}

#ifndef OS9
/* floats and digits are turned round, as this computer has them the other way */
static void turned(void)
{
    byte x[8], c;
    unsigned n, k, j, size, p;
    val v;

    for (n = 0; n < 32768u; n += 2) {
        v = n << 1;
        if (!ismarked(v)) continue;
        if (KIND(v) == K_FLO) {
            getbig(numbers[v >> 12], v << 1 & 8191, x, 8);
            for (k = 0; k < 4; k++) { c = x[k]; x[k] = x[7 - k]; x[7 - k] = c; }
            putbig(numbers[v >> 12], v << 1 & 8191, x, 8);
        } else if (ISTYPE(v, T_BIG)) for (j = 0, size = fetch(v, O_MORE), p = fetch(v, O_PLACE); j < size; j++) {
            getbig(fetch(v, O_BLOCK) >> 8, p + 2 * j, x, 2);
            c = x[0]; x[0] = x[1]; x[1] = c;
            putbig(fetch(v, O_BLOCK) >> 8, p + 2 * j, x, 2);
        }
    }
}
#else
#define turned()
#endif

/* what they refer to by the number of a block has another number now */
static void moved(byte *old)
{
    byte map[256], *m;
    int b, k, j, step, w;
    val v, x, u;

    memset(map, 0, 256);
    for (k = 0; k < nbigs; k++) map[old[k]] = bigs[k];
    for (b = 0; b < 16; b++) {
        if (kind[b] != K_SYM && kind[b] != K_OBJ) continue;
        step = kind[b] == K_SYM ? 8 : 4; w = kind[b] == K_SYM ? S_BLOCK : O_BLOCK;
        for (m = marks + 256 * b, v = (val)b << 12, k = 256; k; k--, v += 16) {
            if (!(j = *m++)) continue;
            for (u = v; j; j >>= step >> 1, u += step) {
                if (!(j & 1)) continue;
                x = fetch(u, w);
                if (x >> 8) store(u, w, (val)map[x >> 8] << 8 | (x & 255));
            }
        }
    }
}

static void whole(void)
{
    static char sign[] = { 1, 'I', 'L', 'I', BUILD >> 8, BUILD & 255 };
    char s[6];
    byte old[BIGS], kinds[16];
    int b, k;
    val n;

    memcpy(s, sign, 6);
    bytes(s, 6);
    if (wrong1 || memcmp(s, sign, 6)) { wrong1 = 2; return; }
    memcpy(kinds, kind, 16); bytes(kinds, 16);
    n = nbigs; words(&n, 1); nbigs = n; words(usedof, nbigs);
    memcpy(old, bigs, nbigs); bytes(old, nbigs);
    if (wrong1) return;
    rooted(words);
    for (b = 0; b < 16; b++) if (kinds[b]) {
        if (!saving) {
            if (!numbers[b]) numbers[b] = newblock();
            if (!numbers[b]) { wrong1 = 3; return; }
            setkind(b, kinds[b]);
        }
        bytes(marks + 256 * b, 256);
        block(numbers[b], BLOCK, marks + 256 * b);
    }
    for (k = 0; k < nbigs; k++) {
        if (!saving) bigs[k] = newblock();
        if (!bigs[k]) { wrong1 = 3; return; }
        block(bigs[k], usedof[k], (byte *)0);
    }
    if (!saving && !wrong1) moved(old);
}

/* 0: it cannot be written. All that nobody has must be gone, and all strings together */
int saveimage(FILE *f)
{
    file = f; saving = 1; wrong1 = 0;
    turned(); whole(); turned();
    return !wrong1;
}
/* f is one. 2: it is none for this islisp, 3: there is no room, 1: it is broken */
int loadimage(FILE *f)
{
    file = f; saving = 0; wrong1 = 0;
#ifdef OS9
    left = 0;
#endif
    whole();
    if (wrong1) return wrong1;
    turned();
    reached();
    loaded = 1;
    return 0;
}

val p_saveimage(int n)
{
    char name[NAMELONG];
    FILE *f;
    int ok;

    if (g.marks) error(E_SAVE, UNBOUND);
    filename(ARG(0), name);
    outend();
    startup = n > 1 ? ARG(1) : NIL;
    if (startup != NIL && !below(classof(startup), C_FUNCTION)) error(E_FUNCTION, startup);
    for (n = 0; n <= L_COMBINED; n++) inlisp(n);         /* what is there in Lisp is compiled when it is first wanted: that is now */
    collected();
    f = fopen(name, "wb");
    if (!f) error(E_OPEN, ARG(0));
    shut(1);
    ok = saveimage(f);
    shut(0);
    startup = NIL;
    corner();
    if (fclose(f)) ok = 0;
    if (!ok) error(E_WRITE, ARG(0));
    return T;
}

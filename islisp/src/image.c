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

static char sign[] = { 1, 'I', 'L', 'I', BUILD >> 8, BUILD & 255 };

static void whole(void)
{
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
    for (n = 0; n <= L_COMPILE; n++) inlisp(n);         /* what is there in Lisp is compiled when it is first wanted: that is now */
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

/* ------------------------------------------------------------------ compiled files */
/* The sign, with a C; then for each form of the program its codes with the constants, and at the end a 0. A value is a letter and what it needs:
 * Z nil; T t; E what an unbound variable has; B a small integer in a byte, N in a word; S a symbol, its name; G one without a name. These have numbers
 * in this file, as they come: from 128 on a letter is one of the first, R any; X a symbol that gets no number, as there are too many.
 * D the symbol that has a dynamic variable's value; H one of ours; L a list, how many (M: a word), those, and what is after the last; " a string;
 * F a float; I an integer; V a vector; A an array; P a function of ours; K a class of ours; U one of the program's; C codes */
#define KNOWN 4000                      /* at most, and with names: */
#define NAMES 3000
val symbols = NIL;                        /* a vector: how many, and the symbols that have numbers. Who reads or writes a file has it meanwhile */
static val at1(int k) { return getval(fetch(symbols, O_BLOCK) >> 8, fetch(symbols, O_PLACE) + 2 * k); }
static void setat(int k, val v) { putval(fetch(symbols, O_BLOCK) >> 8, fetch(symbols, O_PLACE) + 2 * k, v); }
#define NKNOWN() INT(at1(0))
#define CACHED 32
static val whose = NIL, cached[CACHED]; /* for writing: where some of them are in the vector whose */
static int where[CACHED];

static val newknown(int size)
{
    val v = rawvector(size);
    int k;

    for (k = 0; k < size; k++) putval(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + 2 * k, k ? NIL : NUM(0));
    return v;
}
static void know(val s)
{
    int n = NKNOWN() + 1, k, size = INT(fetch(symbols, O_MORE));
    val v;

    if (n >= KNOWN) error(E_COMPILED, s);
    if (n >= size) {
        v = newknown(size * 2 > KNOWN ? KNOWN : size * 2);
        for (k = 1; k < n; k++) putval(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + 2 * k, at1(k));
        if (whose == symbols) whose = v;
        symbols = v;
    }
    setat(n, s); setat(0, NUM(n));
}
static int numberof(val s)              /* or 0 */
{
    int k, n, h = (s >> 3) % CACHED;

    if (whose != symbols) { memset(cached, 0, sizeof cached); whose = symbols; }
    if (cached[h] == s) return where[h];
    for (k = 1, n = NKNOWN(); k <= n; k++) if (at1(k) == s) { cached[h] = s; where[h] = k; return k; }
    return 0;
}

/* writing: in pieces */
static byte piece[64];
static int npiece = 0;
static void flush(void) { bytes(piece, npiece); npiece = 0; }
static void letter(int c) { if (npiece == 64) flush(); piece[npiece++] = c; }
static void word(val w) { letter(w >> 8); letter(w & 255); }
static void several(void *p, int n) { flush(); bytes(p, n); }

/* reading: mostly the byte is in the file's buffer */
#ifdef OS9
#define NEXT() (file->_n > 0 ? (file->_n--, *(byte *)file->_p++) : further())
#else
#define NEXT() further()
#endif
static int further(void) { int c = getc(file); if (c == EOF) error(E_ENDFORM, UNBOUND); return c; }
static val got(void) { val w = NEXT(); return w << 8 | NEXT(); }
static void gets1(byte *p, int n) { if (fread(p, 1, n, file) != n) error(E_ENDFORM, UNBOUND); }

static void chars(val v)                /* those of a string */
{
    unsigned n = INT(fetch(v, O_MORE)), p;
    int k;
    char buf[64];

    word(n);
    for (p = 0; p < n; p += k) {
        k = n - p > 64 ? 64 : n - p;
        getbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + p, buf, k);
        several(buf, k);
    }
}

static val *ours(int k) { return k < 3 ? &standard[k] : &handlers; }

static void put(val v)
{
    val w;
    int n, k, b;
    long x;
    double d;
    byte *c = (byte *)&d, e;

    DEEP()
    if (v == NIL) { letter('Z'); return; }
    if (v == T) { letter('T'); return; }
    if (v == UNBOUND) { letter('E'); return; }
    if (ISNUM(v) && INT(v) >= 0 && INT(v) < 256) { letter('B'); letter(INT(v)); return; }
    if (ISNUM(v) || ISCHAR(v)) { letter('N'); word(v); return; }
    switch (KIND(v)) {
    case K_PAIR:
        n = count(v);
        if (n < 256) { letter('L'); letter(n); } else { letter('M'); word(n); }
        for (; ISPAIR(v); v = CDR(v)) put(CAR(v));
        put(v);
        return;
    case K_SYM:
        if ((k = numberof(v))) {
            if (k <= 128) letter(k + 127); else { letter('R'); word(k); }
            return;
        }
        w = original(v);                /* (first, as it has the same name) */
        if (w != v) { letter('D'); put(w); return; }
        for (k = 0; k < 4; k++) if (v == *ours(k)) { letter('H'); letter(k); return; }
        w = fetch(v, S_NAME);
        if (w == NIL) { letter('G'); know(v); return; }
        if (INT(fetch(w, O_MORE)) > 127) error(E_COMPILED, v);
        if (NKNOWN() < NAMES) { letter('S'); know(v); } else letter('X');
        chars(w);
        return;
    case K_FLO:
        d = fl(v);
#ifndef OS9
        for (k = 0; k < 4; k++) { e = c[k]; c[k] = c[7 - k]; c[7 - k] = e; }
#endif
        letter('F'); several(c, 8);
        return;
    case K_OBJ:
        switch (TYPE(v)) {
        case T_STR: letter('"'); chars(v); return;
        case T_LONG: x = longof(v); letter('I'); word(0); word(2); word((unsigned)(x >> 16 & 0xffff)); word((unsigned)(x & 0xffff)); return;
        case T_BIG:
            letter('I'); word((fetch(v, O_WHAT) & 1) + 1); word(n = fetch(v, O_MORE));
            for (k = n; k--; ) { getbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + 2 * k, &w, 2); word(w); }
            return;
        case T_VEC: letter('V'); word(n = INT(fetch(v, O_MORE))); for (k = 0; k < n; k++) put(element(v, k)); return;
        case T_ARRAY: letter('A'); word(fetch(v, O_WHAT) & 255); put(fetch(v, O_MORE)); return;
        case T_PRIM: letter('P'); word(fetch(v, O_PLACE)); return;
        case T_CLASS:
            if (fetch(v, O_WHAT) & 255) { letter('U'); put(classname(v)); } else { letter('K'); word(fetch(v, O_PLACE)); }
            return;
        case T_CODE:                    /* how many arguments, its name, how many bytes; the words, where the codes begin first */
            b = fetch(v, O_BLOCK) >> 8;
            letter('C'); letter(fetch(v, O_WHAT) & 255); put(fetch(v, O_MORE));
            n = getval(b, fetch(v, O_PLACE) - 2) - 4; word(n);
            word(k = getval(b, fetch(v, O_PLACE)));
            for (n = 2; n < k; n += 2) put(getval(b, fetch(v, O_PLACE) + n));
            for (; n < (int)getval(b, fetch(v, O_PLACE) - 2) - 4; n++) { getbig(b, fetch(v, O_PLACE) + n, &e, 1); letter(e); }
            return;
        }
    }
    error(E_COMPILED, v);
}

static val gotname(void)                /* a string */
{
    unsigned n = got(), p;
    int k;
    char buf[64];
    val v = bigobject(T_STR, 0, NUM(n), n);

    for (p = 0; p < n; p += k) {
        k = n - p > 64 ? 64 : n - p;
        gets1((byte *)buf, k);
        putbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + p, buf, k);
    }
    return v;
}
static val gotsymbol(void)
{
    char buf[128];
    int n = got();

    if (n > 127) error(E_TOKEN, UNBOUND);
    gets1((byte *)buf, n);
    return intern(buf, n);
}

static val take(void)
{
    int c, n, k, m;
    val v, w, x;
    double d;
    byte *b = (byte *)&d, e, buf[32];

    DEEP()
    c = NEXT();
    if (c > 127) { k = c - 127; goto number; }
    switch (c) {
    case 'Z': return NIL;
    case 'T': return T;
    case 'E': return UNBOUND;
    case 'B': return NUM(NEXT());
    case 'N': return got();
    case 'S': v = gotsymbol(); know(v); return v;
    case 'X': return gotsymbol();
    case 'G': v = symbol(); know(v); return v;
    case 'R':
        k = got();
number: if (k > NKNOWN()) break;
        return at1(k);
    case 'D': return dynamic(take());
    case 'H': return *ours(NEXT() & 3);
    case 'L': case 'M':
        n = c == 'L' ? NEXT() : got();
        v = w = cons(NIL, NIL);
        for (; n; n--) { x = cons(take(), NIL); store(w, 1, x); w = x; }
        store(w, 1, take());
        return CDR(v);
    case '"': return gotname();
    case 'F':
        gets1(b, 8);
#ifndef OS9
        for (k = 0; k < 4; k++) { e = b[k]; b[k] = b[7 - k]; b[7 - k] = e; }
#endif
        return flonum(d);
    case 'I':
        k = got(); n = got();
        for (m = n; m--; ) ((unsigned short *)code)[m] = got();
        if (!k) return integer((long)(int32)((unsigned long)((unsigned short *)code)[1] << 16 | ((unsigned short *)code)[0]));
        return made(k - 1, n);
    case 'V':
        n = got(); v = rawvector(n);
        for (k = 0; k < n; k++) putval(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + 2 * k, NIL);
        for (k = 0; k < n; k++) { x = take(); putval(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + 2 * k, x); }
        return v;
    case 'A': n = got(); return object(T_ARRAY, n, take());
    case 'P': return primitive1(got());
    case 'K': return classobject(NUM(got()));
    case 'U': v = take(); x = classnamed(v); if (x == NIL) error(E_NOCLASS, v); return x;
    case 'C':
        k = NEXT(); x = take(); n = got(); m = got();
        v = bigobject(T_CODE, k, x, n);
        putval(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), m);
        for (k = 2; k < m; k += 2) putval(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + k, NIL);
        for (k = 2; k < m; k += 2) { x = take(); putval(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + k, x); }
        for (; k < n; k += m) {
            m = n - k > 32 ? 32 : n - k;
            gets1(buf, m); putbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + k, buf, m);
        }
        return v;
    }
    error(E_ENDFORM, UNBOUND);
    return NIL;
}

/* (%write file codes symbols): into a compiled file; codes nil: its beginning, 0: its end. It returns the symbols then, for the next */
val p_write(int n)
{
    val s = ARG(0), v = ARG(1);

    symbols = ARG(2);
    file = bytefile(s); saving = 1; wrong1 = 0; npiece = 0;
    if (v == NIL) { symbols = newknown(64); whose = NIL; sign[3] = 'C'; bytes(sign, 6); sign[3] = 'I'; }
    else if (v == NUM(0)) letter(0);
    else put(v);
    flush();
    if (wrong1) error(E_WRITE, s);
    v = symbols; symbols = NIL;
    return v;
}

/* is f a compiled file, or a text? Then the first byte is back */
int iscompiled(FILE *f)
{
    char s[6];
    int c = getc(f);

    if (c != 1) { if (c != EOF) ungetc(c, f); return 0; }
    s[0] = 1; sign[3] = 'C';
    c = fread(s + 1, 1, 5, f) != 5 || memcmp(s, sign, 6);
    sign[3] = 'I';
    if (c) error(E_OTHER, UNBOUND);
    return 1;
}

/* the next form's codes; nil at the end. *names is nil at first */
val nextcompiled(FILE *f, val *names)
{
    val v;
    int c;

    file = f;
    c = NEXT();
    if (c == 0) return NIL;
    ungetc(c, f);
    symbols = *names;
    if (symbols == NIL) symbols = newknown(64);
    v = take();
    *names = symbols; symbols = NIL;
    return v;
}

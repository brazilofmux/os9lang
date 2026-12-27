/* The cells, what is in blocks beside them, and the collector: it marks what is used, and a cell that is not marked is free. It never
 * moves a cell, so any word that looks like a value may count as one: both stacks are searched without knowing what is what */
#include "lisp.h"
#include <setjmp.h>

#define BLOCK 8192u
#define PERBLOCK 2048                   /* cells */
byte kind[16];
byte numbers[16];                       /* the blocks of memory */
byte *marks;                    /* a bit for each cell */
static byte step[KINDS] = { 1, 1, 4, 2, 2 };    /* cells for one */
/* some free cells, linked by their second word; pairs: g.free, for the machine. It knows chains[K_OBJ], too, and the kinds: they are in the
 * page of its table */
#ifdef OS9
#define chains ((val *)(g.tpg << 8 | 240))
#define KINDOF(b) ((byte *)(g.tpg << 8 | 224))[b]
#else
static val chains[KINDS];
static byte kindof[16];
#define KINDOF(b) kindof[b]
#endif
static unsigned nextfree[KINDS];        /* where the search for more goes on: a cell's number */
unsigned ncells[KINDS], gcs = 0;
byte always = 0;
byte bigs[BIGS];                 /* the blocks with strings and such */
unsigned short usedof[BIGS];
int nbigs = 0;
static int lastbig = 0;
static val table[64];                   /* the symbols by name */
static struct { val *v; int n; } root[24];
static int nroots = 0;
static jmp_buf regs;                    /* (static: what is in it is a root) */

void roots(val *v, int n)
{
    root[nroots].v = v;
    root[nroots++].n = n;
}

/* ------------------------------------------------------------------ the collector */
#define MARKS 200
#ifdef OS9
#define STACKSTEP 1                     /* values may be at odd places */
#else
#define STACKSTEP 2
#endif
static struct marker m;
byte bits[8] = { 1, 2, 4, 8, 16, 32, 64, 128 };

static void mark(val v)
{
    static val one[1];

    one[0] = v;
    markall(&m, one, one + 1, 2);
}

/* C's stack, from `from` on: what is there may be a value, or not, and when memory is full of one list then nearly every word looks like
 * one of its pairs, and holds the rest of it. So nothing is searched that cannot have any: a line that is read, or what is above that (a
 * load), jmp_bufs, and whoever has said so */
static void cstacks(char *from)
{
    struct level *l = level;
    struct input *i = in;
    char *end;

#ifndef OS9
    if (!quiet) markall(&m, regs, regs + 1, 2);
    from = (char *)((size_t)from & ~(size_t)1);
#endif
    if (quiet) from = 0;
    for (;;) {
#ifdef OS9
        end = l ? (char *)l : *(char **)0x24;
#else
        end = l ? (char *)l : cstack;
#endif
        if (i && (char *)i < end) end = (char *)i;
        if (from) markall(&m, from, end - 1, STACKSTEP);
        if (!l) break;
        markall(&m, &l->then.blocks, &l->then.blocks + 3, 2);
        from = l->from; i = l->in; l = l->old;
    }
}

/* the functions that run: the frames have their blocks and places. to: the function itself instead, or back */
static void frames(int to)
{
    val *u = g.u, v;

    if (g.blk) {
        if (to == 1) { v = getval(g.blk, PLACE(g.base) - 4); g.pc -= g.base; g.base = v; }
        else if (to == 2) { v = g.base; g.blk = fetch(v, O_BLOCK) >> 8; g.base = fetch(v, O_PLACE) + g.cwin; g.pc += g.base; }
        else mark(getval(g.blk, PLACE(g.base) - 4));
    }
    for (; u; u = TOU(u[3])) {
        if (!(u[0] & 0xff00u)) continue;
        if (to == 1) { v = getval(u[0] >> 8, PLACE(u[1]) - 4); u[2] -= u[1]; u[1] = v; }
        else if (to == 2) { v = u[1]; u[0] = fetch(v, O_BLOCK) & 0xff00u; u[1] = fetch(v, O_PLACE) + g.cwin; u[2] += u[1]; }
        else mark(getval(u[0] >> 8, PLACE(u[1]) - 4));
    }
}

/* items are: the object, how long (with these 4 bytes), the bytes */
static void move(int b1, unsigned p1, int b2, unsigned p2, unsigned n)
{
    static char buf[128];
    int k;

    if (b1 == b2 && p1 == p2) return;
    for (; n; n -= k, p1 += k, p2 += k) {
        k = n > 128 ? 128 : n;
        getbig(b1, p1, buf, k);
        putbig(b2, p2, buf, k);
    }
}

/* the strings and such that are left, together */
static void pack(void)
{
    int from, to = 0;
    unsigned p, q = 0, n;
    val v;

    frames(1);
    for (from = 0; from < nbigs; from++) {
        for (p = 0; p < usedof[from]; p += n) {
            v = getval(bigs[from], p); n = getval(bigs[from], p + 2);
            if (KIND(v) != K_OBJ || fetch(v, O_PLACE) != p + 4 || fetch(v, O_BLOCK) >> 8 != bigs[from]) continue;   /* there is another there now */
            if (!ismarked(v)) { store(v, O_WHAT, T_FREE << 8); store(v, O_PLACE, 0); continue; }
            if (q + n > BLOCK) { usedof[to++] = q; q = 0; }
            move(bigs[from], p, bigs[to], q, n);
            store(v, O_BLOCK, (val)bigs[to] << 8); store(v, O_PLACE, q + 4);
            q += n;
        }
    }
    if (nbigs) usedof[to++] = q;
    for (; to < nbigs; to++) usedof[to] = 0;
    lastbig = 0;
    /* who has their places, too */
    for (n = 0; n < 32768u; n += 2) {
        v = n << 1;
        if (KIND(v) != K_OBJ) { n = (n | 2047) - 1; continue; }
        if (!marks[n >> 3]) { n = (n | 7) - 1; continue; }
        if (ismarked(v) && TYPE(v) == T_CLO) {
            p = fetch(v, O_MORE);
            if (!ISPAIR(p)) continue;
            p = CAR(p);
            if (!ISOBJ(p)) continue;        /* it was free, and only some word looks like it */
            store(v, O_BLOCK, fetch(p, O_BLOCK)); store(v, O_PLACE, fetch(p, O_PLACE));
        }
    }
    for (from = 0; from < 64; from++) for (v = table[from]; v; v = fetch(v, S_NEXT)) setfun(v, fetch(v, S_FUN));
    frames(2);
}

/* 256 pairs, 32 bytes of marks, are kept for the reader and the compiler: when the memory is full there can be another command, that
 * makes something free. They are at the end of the first block of pairs, and look as if they were in use */
static byte *kept = 0;                  /* where their marks are; 0: there are none */
static byte truly[32];                  /* what those really are */

static byte opened = 0;
static char none[128];

static int room8(byte *c)               /* of the 32 times 8 cells there, how many times are all free */
{
    int i, n;

    for (i = n = 0; i < 32; i++) if (!c[i]) n++;
    return n;
}

static void keep(byte *there)           /* there: where they were, if that is still good; or in the block that has most room at its end */
{
    int b, i, k, n, most = -1;
    val v;

    if (!there || room8(there) < 24) for (b = 0; b < 16; b++) if (kind[b] == K_PAIR) {
        n = room8(marks + b * 256 + 224);
        if (n > most) { most = n; there = marks + b * 256 + 224; }
    }
    kept = there;
    if (!kept) return;
    memcpy(truly, kept, 32);
    memset(kept, 255, 32);
    /* what was in the free ones goes: or else a word that only looks like one of them would hold a whole list that was there */
    b = (kept - marks) >> 8;
    for (i = 0; i < 32; i++)
        if (!truly[i]) putbig(numbers[b], 7168 + i * 32, none, 32);
        else for (k = 0; k < 8; k++) if (!(truly[i] & bits[k])) { v = (val)((unsigned)b << 12 | 3584 | i << 4 | k << 1); store(v, 0, 0); store(v, 1, 0); }
}

void setkind(int b, int k)
{
    int i;

    kind[b] = KINDOF(b) = k;
    for (i = b * 16; i < b * 16 + 16; i++) {
        g.any[(signed char)i] = k == K_NONE ? 0 : numbers[b];
        g.pairs[(signed char)i] = k == K_PAIR ? numbers[b] : 0;
    }
}

#ifndef OS9
#ifdef __clang__
__attribute__((no_sanitize("address")))
#endif
#endif
void gc(int dopack)
{
    int k, i;
    byte *c, *was = kept;
    val *p, *u;

    gcs++;
    setjmp(regs);
    memset(marks, 0, 4096);
    m.lost = 0;
    mark(T); mark(UNBOUND);
    markall(&m, table, table + 64, 2);
    for (k = 0; k < nroots; k++) markall(&m, root[k].v, root[k].v + root[k].n, 2);
    mark(g.acc); mark(g.more);
    for (p = g.sp, u = g.u, i = 0; u && i < 12; p = u + FRAME, u = TOU(u[3]), i++)      /* (the words of frames are none; when there */
        if (p < u) markall(&m, p, u, 2);                                                /* are many it does not matter) */
    markall(&m, p, stack + STACK, 2);
    frames(0);
#ifdef OS9
    cstacks((char *)&dopack);
#else
    { char here; cstacks(&here); }
#endif
    while (m.lost) {                    /* there was no room for some: all that are marked once more */
        m.lost = 0;
        for (i = 0; i < 4096; i++) if (marks[i]) for (k = 0; k < 8; k++) if (marks[i] & bits[k]) {
            marks[i] &= ~bits[k];
            mark((val)((i << 3 | k) << 1));
        }
    }
    unused();
    g.free = 0;
    for (k = 0; k < KINDS; k++) { chains[k] = 0; nextfree[k] = 0; ncells[k] = 0; }
    for (k = 0; k < 16; k++) if (kind[k] && !(was && (was - marks) >> 8 == k)) {  /* a block without any can be for others */
        c = marks + k * 256;
        for (i = 0; i < 256 && !c[i]; i++) ;
        if (i == 256) setkind(k, K_NONE);
    }
    if (dopack) pack();
    opened = 0; keep(was);
}

/* for image.c. All that is in roots goes through f */
void rooted(void (*f)(void *p, int n))
{
    int k;

    f(table, 64);
    for (k = 0; k < nroots; k++) f(root[k].v, root[k].n);
}
void collected(void)                    /* only what is used is marked: without the pairs that are kept back */
{
    quiet = 1; gc(1); quiet = 0;
    if (kept) memcpy(kept, truly, 32);
}
void corner(void) { byte *k = kept; if (k) { kept = 0; keep(k); } }
void reached(void) { memset(nextfree, 0, sizeof nextfree); kept = 0; keep((byte *)0); }

/* ------------------------------------------------------------------ cells */
/* some free cells of kind k, linked; no: there are none */
#ifndef OS9
static unsigned chance(unsigned n) { static unsigned long r = 1; r = r * 1103515245 + 12345 & 0x7fffffff; return (r >> 12) % n; }
#endif

static int more(int k)
{
    static struct sweep s;
    unsigned b, want = always ? 1 : 32;

#ifndef OS9
    if (always == 3) want = 1 + chance(9);
#endif
    s.want = want; s.marks = marks; s.pairs = k == K_PAIR; s.step = step[k] * 2; s.chain = chains[k];
    for (b = nextfree[k] >> 11; b < 16 && s.want; b++, nextfree[k] = b << 11) if (kind[b] == k) {
        s.v = nextfree[k] << 1; s.end = (b << 12) + 4095;
        sweep(&s);
        if (!s.want) { nextfree[k] = (s.v & 4095) ? s.v >> 1 : (b + 1) << 11; break; }
    }
    chains[k] = s.chain;
    ncells[k] += b = want - s.want;
    return b;
}

static int blocks(int k) { int b, n; for (b = n = 0; b < 16; b++) if (kind[b] == k) n++; return n; }

/* A block belongs to a kind of cells until none of them is in use, and that can be never. So when few are left, a kind that got many cells since the
 * collector ran does not get another block before it has run again */
static int soon(int k) { return blocks(K_NONE) <= 4 && ncells[k] >= blocks(k) * 512u / step[k]; }

/* Memory for block b of the cells: the system's, or when it has no more a block of the strings that is empty since they were moved together */
static int memory(int b)
{
    if (!numbers[b]) numbers[b] = newblock();
    if (!numbers[b] && nbigs && !usedof[nbigs - 1]) numbers[b] = bigs[--nbigs];
    return numbers[b];
}
/* and for the strings: the system's, or one of the cells' that nobody needs now */
static int another(void)
{
    int b, m;

    if (nbigs == BIGS) return 0;
    m = newblock();
    for (b = 0; !m && b < 16; b++) if (!kind[b]) { m = numbers[b]; numbers[b] = 0; }
    if (!m) return 0;
    bigs[nbigs] = m; usedof[nbigs++] = 0;
    return 1;
}

static int grow(int k)
{
    unsigned p;
    int b;

    if (k == K_PAIR && blocks(K_NONE) == 1) return 0;   /* the last one is for the others: or else a list could be the end of all new names */
    for (b = 0; b < 16 && kind[b]; b++) ;
    if (b == 16) return 0;
    if (!memory(b)) return 0;
    for (p = 0; p < BLOCK; p += 128) putbig(numbers[b], p, none, 128);
    setkind(b, k);
    if (k == K_PAIR && !kept && !opened) keep(0);
    if (nextfree[k] > b * 2048u) {      /* the search goes back to here; in the blocks after it all that was free is in use by now */
        nextfree[k] = b * 2048u;
        while (++b < 16) if (kind[b] == k) memset(marks + b * 256, 255, 256);
    }
    return 1;
}

static int last(void)                   /* now they are needed */
{
    if (!kept) return 0;
    memcpy(kept, truly, 32);
    nextfree[K_PAIR] = (unsigned)(kept - marks) << 3;
    kept = 0; opened = 1;
    return more(K_PAIR);
}
void closecorner(void) { if (opened) gc(0); }       /* before a program runs: it may not have the rest of them */

val cell(int k)
{
    val v;

    if (k == K_PAIR) { chains[k] = g.free; g.free = 0; }
#ifndef OS9
    if (always == 3 && !chains[k]) { if (!chance(6)) gc(0); else if (!chance(6)) grow(k); }     /* (now and then) */
#endif
    if (always && always < 3 && !chains[k]) gc(always > 1);
    if (!chains[k] && !more(k) && (soon(k) || !(grow(k) && more(k)))) {
        gc(0);
        if (!more(k) && !(grow(k) && more(k)) && (gc(1), !more(k)) && !(grow(k) && more(k)) && !(now.urgent && k == K_PAIR && last()))
            error(E_CELLS, UNBOUND);
    }
    v = chains[k];
    chains[k] = fetch(v, 1);
    if (k == K_PAIR) g.free = chains[k];
    return v;
}

/* cons if there is no free cell at hand; cons is in fetch.asm */
val cons1(val a, val d)
{
    val v = cell(K_PAIR);

    store(v, 0, a); store(v, 1, d);
    return v;
}
#ifndef OS9
val cons(val a, val d)
{
    val v = pairof(a, d);

    return v ? v : cons1(a, d);
}
#endif

val object(int type, int small, val more)
{
    val v = cell(K_OBJ);

    store(v, O_BLOCK, 0); store(v, O_PLACE, 0); store(v, O_MORE, more);
    store(v, O_WHAT, (val)(type << 8 | small));
    return v;
}

val bigobject(int type, int small, val more, unsigned size)
{
    val v;
    int k, tries;

    v = cell(K_OBJ);                    /* (a free one, until it is complete) */
    size = (size + 5) & ~1;
    if (size > BLOCK) error(E_ROOM, UNBOUND);
    for (tries = 0; ; tries++) {
        for (k = lastbig; k < nbigs; k++) if (usedof[k] + size <= BLOCK) goto found;
        for (k = 0; k < lastbig; k++) if (usedof[k] + size <= BLOCK) goto found;
        if (another()) { k = nbigs - 1; goto found; }
        if (tries) error(E_ROOM, UNBOUND);
        gc(1);
    }
found:
    lastbig = k;
    putval(bigs[k], usedof[k], v); putval(bigs[k], usedof[k] + 2, size);
    store(v, O_BLOCK, (val)bigs[k] << 8); store(v, O_PLACE, usedof[k] + 4); store(v, O_MORE, more);
    store(v, O_WHAT, (val)(type << 8 | small));
    usedof[k] += size;
    return v;
}

val string(char *s, int n)
{
    val v = bigobject(T_STR, 0, NUM(n), n);

    if (n) putbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), s, n);
    return v;
}

/* ------------------------------------------------------------------ symbols */
val symbol(void)
{
    val v = cell(K_SYM);
    int k;

    for (k = 0; k < 8; k++) store(v, k, NIL);
    store(v, S_VALUE, UNBOUND); store(v, S_FUN, UNBOUND);
    return v;
}

val intern(char *s, int n)
{
    unsigned h = n;
    int k;
    val v, w;

    if (n == 3 && memcmp(s, "nil", 3) == 0) return NIL;
    if (n == 1 && *s == 't') return T;
    for (k = 0; k < n; k++) h = (h << 2) + h + (byte)s[k];
    h = (h ^ h >> 8) & 255;
    v = find(table[h & 63], h, s, n);
    if (v != NIL) return v;
    w = string(s, n);
    v = symbol();
    store(v, S_NAME, w); store(v, S_BLOCK, h);
    store(v, S_NEXT, table[h & 63]);
    table[h & 63] = v;
    return v;
}

/* what a call wants to know is in the symbol, too */
void setfun(val s, val f)
{
    val h = fetch(s, S_BLOCK) & 255;

    store(s, S_FUN, f);
    if (ISOBJ(f)) {
        store(s, S_WHAT, fetch(f, O_WHAT));
        store(s, S_BLOCK, (fetch(f, O_BLOCK) & 0xff00u) | h);
        store(s, S_PLACE, fetch(f, O_PLACE));
    }
}

void *room(unsigned n)
{
    void *p = malloc(n);

    if (!p) { fprintf(stderr, "islisp: there is no memory\n"); exit(1); }
    return p;
}

void initcells(void)
{
    memset(chains, 0, KINDS * sizeof(val)); memset(&KINDOF(0), 0, 16);
    marks = room(4096); memset(marks, 0, 4096); m.marks = marks; m.kind = kind;
    m.waiting = room(200 * sizeof(val)); m.end = m.waiting + 200;
    stack = room(STACK * sizeof(val));
    g.any = (byte *)room(512) + 128; g.pairs = g.any + 256;
    memset(g.any - 128, 0, 512);
    g.limit = stack + LIMIT;
    g.sp = stack + STACK; g.u = 0; g.blk = 0; g.acc = g.more = NIL;
}

void firstcells(void)
{
    val v;

    if (!grow(K_SYM) || !more(K_SYM)) { fprintf(stderr, "islisp: there is no memory\n"); exit(1); }
    /* the first three: the chain has the last on top */
    chains[K_SYM] = 0; nextfree[K_SYM] = 12;
    for (v = NIL; v <= UNBOUND; v += 8) { store(v, S_VALUE, UNBOUND); store(v, S_FUN, UNBOUND); }
    store(NIL, S_NAME, string("nil", 3)); store(T, S_NAME, string("t", 1)); store(UNBOUND, S_NAME, string("#<unbound>", 10));
    store(NIL, S_VALUE, NIL); store(T, S_VALUE, T);
}

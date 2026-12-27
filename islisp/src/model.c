/* The Mac's machine.asm: the same, as simply as can be. What the CoCo prints must be what this prints */
#include "lisp.h"

struct vm g;
static byte mem[256][8192];
static int nblocks = 0;
int maxblocks = 40;                     /* as with 512K */

static byte *cellat(val v, int w)
{
    int b = g.any[(signed char)(v >> 8)];

    if (!b || ISNUM(v)) { fprintf(stderr, "model: %04x is no cell\n", v); abort(); }
    return mem[b] + (v << 1 & 0x1fff) + 2 * w;
}
val fetch(val v, int w) { byte *p = cellat(v, w); return p[0] << 8 | p[1]; }
void store(val v, int w, val x) { byte *p = cellat(v, w); p[0] = x >> 8; p[1] = x & 255; }
void getbig(int b, unsigned p, void *to, int n) { if (p + n > 8192) abort(); memcpy(to, mem[b] + p, n); }
void putbig(int b, unsigned p, void *from, int n) { if (p + n > 8192) abort(); memcpy(mem[b] + p, from, n); }
val getval(int b, unsigned p) { return mem[b][p] << 8 | mem[b][p + 1]; }
void putval(int b, unsigned p, val v) { mem[b][p] = v >> 8; mem[b][p + 1] = v & 255; }
int newblock(void) { return nblocks < maxblocks ? ++nblocks : 0; }
void freeblocks(void) { }
void initmachine(void) { }

int text(int n, char *to)
{
    static struct { byte a, b; char *text; } texts[] = {
#define E(name, class, expected, text) { class, expected, text },
#define C(name, above, text) { above, 0, text },
#define S(class, which, text) { class, which, text },
#define P(text, min, max, f) { min, max, text },
#define F(name, text) { 0, 0, text },
#define L(name, text) { 0, 0, text },
#include "texts.h"
        { 0, 0, 0 } };

    strcpy(to, texts[n].text);
    return texts[n].a << 8 | texts[n].b;
}

val pairof(val a, val d)
{
    val v = g.free;

    if (v) { g.free = CDR(v); store(v, 0, a); store(v, 1, d); }
    return v;
}

void twoflos(val a, val b, double *x) { x[0] = fl(a); x[1] = fl(b); }
val newflo(double *x) { return 0; }
val assq(val x, val l) { for (; l != NIL; l = CDR(l)) if (CAR(CAR(l)) == x) return CAR(l); return NIL; }
int count(val l) { int n = 0; for (; ISPAIR(l); l = CDR(l)) n++; return n; }

val find(val v, unsigned h, char *s, int n)
{
    val w;

    for (; v != NIL; v = fetch(v, S_NEXT)) {
        if ((fetch(v, S_BLOCK) & 255) != h) continue;
        w = fetch(v, S_NAME);
        if (INT(fetch(w, O_MORE)) == n && memcmp(mem[fetch(w, O_BLOCK) >> 8] + fetch(w, O_PLACE), s, n) == 0) return v;
    }
    return NIL;
}

void sweep(struct sweep *s)
{
    while (s->want && s->v < s->end) {
        if (!(s->marks[s->v >> 4] & 1 << (s->v >> 1 & 7))) {
            if (!s->pairs) store(s->v, 0, 0);
            store(s->v, 1, s->chain);
            s->chain = s->v;
            s->want--;
        }
        s->v += s->step;
        if (!(s->v & 4095)) break;
    }
}

val slotof(val v, val s)
{
    val c, l;

    v = fetch(v, O_MORE); c = CAR(v);
    if (ISNUM(c)) return NIL;
    for (l = CAR(fetch(c, O_MORE)), v = CDR(v); l != NIL; l = CDR(l), v = CDR(v)) if (CAR(CAR(l)) == s) return v;
    return NIL;
}

static struct marker *mm;
static int nwaiting;

static void later(val v)
{
    if (ISNUM(v) || KIND(v) == K_NONE || ISCHAR(v)) return;
    if (mm->marks[v >> 4] & 1 << (v >> 1 & 7)) return;     /* (else a long vector is lost again each time) */
    if (mm->waiting + nwaiting < mm->end) mm->waiting[nwaiting++] = v;
    else mm->lost = 1;
}

/* what object v refers to. (The list's rest first: so a long one needs no room) */
static void children(val v)
{
    val w;
    int b;
    unsigned p, n;

    switch (KIND(v)) {
    case K_PAIR: later(CDR(v)); later(CAR(v)); break;
    case K_SYM: for (b = S_NAME; b <= S_PLIST; b++) later(fetch(v, b)); later(fetch(v, S_NEXT)); break;
    case K_OBJ:
        w = TYPE(v);
        if (w == T_CODE) {
            b = fetch(v, O_BLOCK) >> 8; p = fetch(v, O_PLACE);
            if (p < 4 || getval(b, p - 4) != v) break;  /* it was free, and only some word looks like it */
            for (n = getval(b, p); n > 2; n -= 2) later(getval(b, p + n - 2));
        }
        if (w == T_VEC) {
            b = fetch(v, O_BLOCK) >> 8; p = fetch(v, O_PLACE); n = fetch(v, O_MORE) >> 1;
            if (p < 4 || getval(b, p - 4) != v) break;
            for (; n; n--, p += 2) later(getval(b, p));
        }
        if (w == T_CODE || w == T_CLO || w == T_MACRO || w == T_INST || w == T_ARRAY || w == T_CLASS || w >= T_GENERIC) later(fetch(v, O_MORE));
        break;
    }
}

#ifdef __clang__
__attribute__((no_sanitize("address")))
#endif
void markall(struct marker *m, void *from, void *to, int step)
{
    byte *b, bit;
    val v;

    mm = m;
    for (; (char *)from < (char *)to; from = (char *)from + step) {
        nwaiting = 0;
        later(*(val *)from);
        while (nwaiting) {
            v = m->waiting[--nwaiting];
            switch (KIND(v)) {          /* (it may be one inside) */
            case K_SYM: v &= ~7; break;
            case K_OBJ: case K_FLO: v &= ~3; break;
            }
            b = m->marks + (v >> 4); bit = 1 << (v >> 1 & 7);
            if (!(*b & bit)) { *b |= bit; children(v); }
        }
    }
}

int machine(void)
{
    val d = g.acc, w, *u = g.u, *s = g.sp;
    int n, op, m;
    long r;
#define CODE (mem[g.blk])
#define BYTE() (CODE[g.pc++])
#define WORD() (g.pc += 2, (val)(CODE[g.pc - 2] << 8 | CODE[g.pc - 1]))
#define CONSTANT() (w = BYTE(), getval(g.blk, g.base + w))
#define HOP() (g.pc += (short)getval(g.blk, g.pc))
#define SKIP() (g.pc += 2)
#define LOCAL(o) (*(val *)((byte *)u + (signed char)(o)))
#define OUT(r) { g.acc = d; g.sp = s; g.u = u; return r; }
#define TEST(yes) { if (yes) SKIP(); else HOP(); }
#define COMPARE(o, rel) case O_##o: w = *s; if (!(w & d & 1)) { g.mode = op; OUT(R_ARITH) } s++; TEST((short)w rel (short)d) break;

    if (g.mode == M_ENTER) goto enter;
    if (g.mode == M_TEST) { if (d == NIL) HOP(); else SKIP(); }
    for (;;) {
        op = BYTE() >> 1;
    again:
        switch (op) {
        case O_LOCP: *--s = d; case O_LOC: n = BYTE(); d = LOCAL(n); break;
        case O_CONP: *--s = d; case O_CON: d = CONSTANT(); break;
        case O_NUMBP: *--s = d; case O_NUMB: d = WORD(); break;
        case O_NILCP: *--s = d; case O_NILC: d = NIL; break;
        case O_LBOXP: *--s = d; case O_LBOX: n = BYTE(); d = CAR(LOCAL(n)); break;
        case O_GLOP: *--s = d; case O_GLO: d = CONSTANT(); w = fetch(d, S_VALUE); if (w == UNBOUND) OUT(R_UNBOUND) d = w; break;
        case O_PUSH: *--s = d; break;
        case O_SETLOC: n = BYTE(); LOCAL(n) = d; break;
        case O_SETBOX: n = BYTE(); store(LOCAL(n), 0, d); break;
        case O_SETGLO: w = CONSTANT(); if (fetch(w, S_VALUE) == UNBOUND) { d = w; OUT(R_UNBOUND) } store(w, S_VALUE, d); break;
        case O_MKBOX: if (!g.free) OUT(R_BOX) w = g.free; g.free = CDR(w); store(w, 0, d); store(w, 1, NIL); d = w; break;
        case O_DROP: n = BYTE(); s += n / 2; break;
        case O_LOOP: if (g.stop) { g.pc--; OUT(R_BREAK) } HOP(); break;
        case O_JUMP: HOP(); break;
        case O_JNIL: TEST(d != NIL) break;
        case O_JTRUE: TEST(d == NIL) break;
        case O_JNPAIR: TEST(ISPAIR(d)) break;
        case O_JNEQ: w = *s++; TEST(w == d) break;
        COMPARE(JNLT, <) COMPARE(JNGT, >) COMPARE(JNLE, <=) COMPARE(JNGE, >=) COMPARE(JNNE, ==)
        case O_ADDK: w = WORD(); r = (long)(short)d + (short)w;
            if (!ISNUM(d) || r != (short)r) { *--s = d; d = w + 1; g.mode = O_ADD; OUT(R_ARITH) }
            d = r; break;
        case O_ADD: case O_SUB:
            r = op == O_ADD ? (long)(short)*s + (short)d - 1 : (long)(short)*s - (short)d + 1;
            if (!(*s & d & 1) || r != (short)r) { g.mode = op; OUT(R_ARITH) }
            s++; d = r; break;
        case O_MUL: r = (long)((short)*s >> 1) * (short)(d - 1) + 1;
            if (!(*s & d & 1) || r != (short)r) { g.mode = op; OUT(R_ARITH) }
            s++; d = r; break;
        case O_DIV: case O_MOD:
            if (!(*s & d & 1) || d == NUM(0)) { g.mode = op; OUT(R_ARITH) }
            n = INT(*s) / INT(d); r = INT(*s) % INT(d);
            if (r && (r < 0) != (INT(d) < 0)) { n--; r += INT(d); }
            if (n == 16384) { g.mode = op; OUT(R_ARITH) }
            s++; d = NUM(op == O_DIV ? n : r); break;
        case O_ELT: *--s = d; g.place = P_ELT; g.n = 2; OUT(R_PRIM)
        case O_AREF: *--s = d; g.place = P_AREF; g.n = 2; OUT(R_PRIM)
        case O_SETELT: *--s = d; g.place = P_SETELT; g.n = 3; OUT(R_PRIM)
        case O_SETAREF: *--s = d; g.place = P_SETAREF; g.n = 3; OUT(R_PRIM)
        case O_CAR: case O_CDR: if (!ISPAIR(d)) { g.mode = op; OUT(R_PAIR) } d = fetch(d, op == O_CDR); break;
        case O_SETCAR: case O_SETCDR: if (!ISPAIR(d)) OUT(R_PAIR) store(d, op == O_SETCDR, *s); d = *s++; break;
        case O_CONS: if (!g.free) OUT(R_CONS) w = g.free; g.free = CDR(w); store(w, 0, *s++); store(w, 1, d); d = w; break;
        case O_TCALL: case O_TCALL0:
            m = BYTE();
            w = getval(g.blk, g.base + CODE[g.pc]); n = op == O_TCALL ? CODE[g.pc + 1] : 0;
            if (g.stop || fetch(w, S_WHAT) != (T_CODE << 8 | n)) { op = op == O_TCALL ? O_CALL : O_CALL0; goto again; }
            if (n) *--s = d;
            g.nblk = fetch(w, S_BLOCK) >> 8; g.place = fetch(w, S_PLACE); g.more = NIL;
            goto tail;
        case O_TCALLF:
            m = BYTE(); n = CODE[g.pc]; w = n ? s[n - 1] : d;
            if (g.stop || !ISOBJ(w) || (fetch(w, O_WHAT) != (T_CODE << 8 | n) && fetch(w, O_WHAT) != (T_CLO << 8 | n))) { op = O_CALLF; goto again; }
            *--s = d;
            g.more = TYPE(w) == T_CLO ? CDR(fetch(w, O_MORE)) : NIL;
            g.nblk = fetch(w, O_BLOCK) >> 8; g.place = fetch(w, O_PLACE);
        tail:                           /* the arguments over ours, and all is as before we were called */
            g.blk = u[0] >> 8; g.base = u[1]; g.pc = u[2];
            { val *to = u + FRAME + m / 2; u = TOU(u[3]); while (n) *--to = s[--n]; s = to; }
            goto enter;
        case O_POP: d = *s++; break;
        case O_MARK:
            n = BYTE(); w = g.pc + getval(g.blk, g.pc) - g.base; SKIP();
            *--s = w; *--s = FROMU(u); *--s = d; *--s = n; *--s = FROMU(g.marks); g.marks = s;
            break;
        case O_UNMARK: if (g.marks != s) { fprintf(stderr, "model: a mark is lost\n"); abort(); } g.marks = TOU(*s); s += MARK; break;
        case O_BIND:
            w = CONSTANT();
            *--s = w; *--s = FROMU(u); *--s = fetch(w, S_VALUE); *--s = M_BIND; *--s = FROMU(g.marks); g.marks = s;
            store(w, S_VALUE, d);
            break;
        case O_UNBIND: if (g.marks != s) { fprintf(stderr, "model: a mark is lost\n"); abort(); } store(s[4], S_VALUE, s[2]); g.marks = TOU(*s); s += MARK; break;
        case O_EXIT: g.n = BYTE(); OUT(R_EXIT)
        case O_GOON: w = *s++; d = *s++; if (w) { g.place = w; OUT(R_GOON) } break;
        case O_CALL: *--s = d; case O_CALL0:
            d = CONSTANT(); n = op == O_CALL ? BYTE() : 0;
            w = fetch(d, S_WHAT); g.n = n;
            if (w == T_PRIM << 8) { g.place = fetch(d, S_PLACE); OUT(R_PRIM) }
            if (w != (T_CODE << 8 | n)) OUT(R_CALL)
            g.nblk = fetch(d, S_BLOCK) >> 8; g.place = fetch(d, S_PLACE); g.more = NIL;
            goto enter;
        case O_CALLF: *--s = d; n = BYTE(); d = s[n]; g.n = n;
            if (!ISOBJ(d)) OUT(R_CALL)
            w = fetch(d, O_WHAT);
            if (w == (T_CODE << 8 | n)) g.more = NIL;
            else if (w == (T_CLO << 8 | n)) g.more = CDR(fetch(d, O_MORE));
            else OUT(R_CALL)
            g.nblk = fetch(d, O_BLOCK) >> 8; g.place = fetch(d, O_PLACE);
        enter:
            if (s < g.limit) OUT(R_STACK)
            *--s = FROMU(u); *--s = g.pc; *--s = g.base; *--s = g.blk << 8; u = s;
            g.blk = g.nblk; g.base = g.place; g.pc = g.base + getval(g.blk, g.base);
            for (w = g.more; w != NIL; w = CDR(w)) *--s = CAR(w);
            break;
        case O_MKCLO: g.n = BYTE(); OUT(R_CLO)
        case O_RET: n = BYTE(); s = u;
            g.blk = s[0] >> 8; g.base = s[1]; g.pc = s[2]; u = TOU(s[3]); s += 4 + n / 2;
            if (!g.blk) OUT(R_STOP)
            break;
        default: fprintf(stderr, "model: code %d\n", op); abort();
        }
    }
}

digit big(int op, digit *r, digit *a, int n, digit d, digit c)
{
    unsigned long x;

    for (; n; n--) switch (op) {
    case 0: x = (unsigned long)*a++ * d + *r + c; *r++ = x; c = x >> 16; break;
    case 1: x = (unsigned long)*a++ * d + c; c = (x >> 16) + (*r < (x & 0xffff)); *r++ -= x; break;
    case 2: x = (unsigned long)*a++ * d + c; *r++ = x; c = x >> 16; break;
    case 3: x = (unsigned long)c << 16 | r[n - 1]; r[n - 1] = x / d; c = x % d; break;
    }
    return c;
}

#include <time.h>
#include <unistd.h>
#include <poll.h>
int ready(FILE *f) { struct pollfd p; p.fd = fileno(f); p.events = POLLIN; return !isatty(p.fd) || poll(&p, 1, 0) > 0; }
int terminal(void) { return isatty(0) && isatty(1); }
void clocks(byte *t)
{
    struct timespec s;
    struct tm *m;

    clock_gettime(CLOCK_REALTIME, &s);
    m = localtime(&s.tv_sec);
    t[0] = m->tm_year; t[1] = m->tm_mon + 1; t[2] = m->tm_mday; t[3] = m->tm_hour; t[4] = m->tm_min; t[5] = m->tm_sec;
    t[6] = s.tv_nsec / 16666667;
}
FILE *beside(char *name)
{
    char *p = getenv("ISLISP");

    return fopen(p ? p : name, "r");
}

/* what of C's pictures and sound ../../c/tools/gmodel.c does not have; there gkey writes the picture and ends the program: so does this one if GPICTURE is set */
extern int gwidth, gpicture(void);
void gclose(void) { gwidth = 0; }
int gkey(void) { return gwidth && getenv("GPICTURE") ? gpicture() : -1; }
void gmove(int column, int row) { (void)column; (void)row; }
void gcolor(int letters, int ground) { (void)letters; (void)ground; }
int _spare(void) { return 1; }

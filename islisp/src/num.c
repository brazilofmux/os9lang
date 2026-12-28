/* Numbers. An integer is NUM(n); or an object T_LONG with 31 bits and a sign; or T_BIG, digits of 16 bits, the lowest first, in a block
 * beside it, its small thing is 1 if it is below 0. Each value has one form only, the shortest. A float is two cells, a double */
#include "lisp.h"
#include <math.h>
#include <errno.h>
#include <ctype.h>

#define DIGITS 800                      /* no number is longer */
#define PART 32
typedef unsigned long two;              /* two digits */
#define LONGEST 0x7fffffffL
/* the room to work in is that for the compiler's codes: then none are made */
#define R ((digit *)code)
#define ROOM 1000

/* an integer to be read: its digits are in few, or in block blk */
struct big { int neg, n; int blk; unsigned place; digit few[2]; };

#ifdef OS9
typedef long num32;
#else
typedef int num32;
#endif

int numeric(val v) { return ISNUM(v) || (KIND(v) == K_OBJ ? integral(v) : KIND(v) == K_FLO); }
int integral(val v)
{
    int t;

    if (ISNUM(v)) return 1;
    if (KIND(v) != K_OBJ) return 0;
    t = TYPE(v);
    return t == T_LONG || t == T_BIG;
}

/* ------------------------------------------------------------------ in and out */
long longof(val v) { return (long)(num32)((two)fetch(v, O_PLACE) << 16 | fetch(v, O_MORE)); }

/* is v one that a long has? Then *x */
static int short1(val v, long *x)
{
    if (ISNUM(v)) { *x = INT(v); return 1; }
    if (TYPE(v) != T_LONG) return 0;
    *x = longof(v);
    return 1;
}

val integer(long x)
{
    val v;

    if (FITS(x)) return NUM((int)x);
    v = object(T_LONG, 0, NIL);
    store(v, O_PLACE, (val)((two)x >> 16 & 0xffff)); store(v, O_MORE, (val)(x & 0xffff));
    return v;
}

static void open1(struct big *b, val v)
{
    long x;

    if (short1(v, &x)) {
        b->neg = x < 0; if (x < 0) x = -x;
        b->few[0] = x & 0xffff; b->few[1] = x >> 16;
        b->n = b->few[1] ? 2 : b->few[0] ? 1 : 0; b->blk = 0;
        return;
    }
    b->neg = fetch(v, O_WHAT) & 1; b->n = fetch(v, O_MORE);
    b->blk = fetch(v, O_BLOCK) >> 8; b->place = fetch(v, O_PLACE);
}

static void read1(struct big *b, int from, int n, digit *to)
{
    if (!b->blk) for (; n; n--) *to++ = b->few[from++];
    else getbig(b->blk, b->place + 2 * from, to, 2 * n);
}

/* the n digits in R as a value */
val made(int neg, int n)
{
    val v;
    long x;

    while (n && !R[n - 1]) n--;
    if (n < 2 || (n == 2 && R[1] < 0x8000)) {
        x = n ? n > 1 ? (long)((two)R[1] << 16 | R[0]) : (long)R[0] : 0;
        return integer(neg ? -x : x);
    }
    if (n > DIGITS) error(E_HUGE, UNBOUND);
    v = bigobject(T_BIG, neg, n, 2 * n);
    putbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), R, 2 * n);
    return v;
}

/* R[at..] + or - b * d (op as big has it); the result: what is left for the digit after them */
static digit row(int op, int at, struct big *b, digit d)
{
    digit part[PART], c = 0;
    int k, n;

    for (k = 0; k < b->n; k += n) {
        n = b->n - k; if (n > PART) n = PART;
        read1(b, k, n, part);
        c = big(op, R + at + k, part, n, d, c);
    }
    return c;
}
static void carry(int at, digit c) { for (; c; at++) { R[at] += c; c = R[at] < c; } }
static void borrow(int at, digit c) { digit x; for (; c; at++) { x = R[at]; R[at] -= c; c = x < c; } }

static int larger(struct big *a, struct big *b)         /* without signs: 1, 0, -1 */
{
    digit p[PART], q[PART];
    int k, n, j;

    if (a->n != b->n) return a->n > b->n ? 1 : -1;
    for (k = a->n; k > 0; k -= n) {
        n = k > PART ? PART : k;
        read1(a, k - n, n, p); read1(b, k - n, n, q);
        for (j = n - 1; j >= 0; j--) if (p[j] != q[j]) return p[j] > q[j] ? 1 : -1;
    }
    return 0;
}
static int order(struct big *a, struct big *b)
{
    if (a->neg != b->neg) return a->neg ? -1 : 1;
    return a->neg ? larger(b, a) : larger(a, b);
}

/* ------------------------------------------------------------------ the four */
static val sum(struct big *a, struct big *b, int minus)
{
    struct big *t;
    int neg = a->neg, bneg = b->neg ^ minus, n;

    if (neg != bneg && larger(a, b) < 0) { t = a; a = b; b = t; neg = bneg; bneg = !neg; }
    else if (a->n < b->n) { t = a; a = b; b = t; }
    n = a->n;
    read1(a, 0, n, R); R[n] = 0;
    if (neg == bneg) carry(b->n, row(0, 0, b, 1)); else borrow(b->n, row(1, 0, b, 1));
    return made(neg, n + 1);
}

static val product(struct big *a, struct big *b)
{
    struct big *t;
    digit p[PART];
    int k, j, n;

    if (a->n < b->n) { t = a; a = b; b = t; }
    if (a->n + b->n > ROOM) error(E_HUGE, UNBOUND);
    memset(R, 0, 2 * (a->n + b->n));
    for (k = 0; k < b->n; k += n) {
        n = b->n - k; if (n > PART) n = PART;
        read1(b, k, n, p);
        for (j = 0; j < n; j++) if (p[j]) R[k + j + a->n] = row(0, k + j, a, p[j]);
    }
    return made(a->neg != b->neg, a->n + b->n);
}

/* R = |a| / |b|: the quotient's digits are from R[m] to R[n], what is left below them. n >= m = b->n > 0. By Knuth */
static void divided(struct big *a, struct big *b)
{
    int n = a->n, m = b->n, j, k, i, s = 0;
    digit top[3], v1, v2, u, part[PART], c, h;
    two q, r;

    read1(a, 0, n, R); R[n] = 0;
    if (m == 1) {
        read1(b, 0, 1, top);
        if (top[0] < 0x8000) {
            c = big(3, R, R, n, top[0], 0);
            for (k = n; k; k--) R[k] = R[k - 1];
            R[0] = c;
            return;
        }
    }
    /* both are moved to the left, so that b has its highest bit */
    top[0] = top[1] = 0;
    k = m > 2 ? 3 : m;
    read1(b, m - k, k, top + 3 - k);
    for (v1 = top[2]; !(v1 & 0x8000); v1 <<= 1) s++;
    v2 = top[1];
    if (s) { v1 |= v2 >> (16 - s); v2 = v2 << s | top[0] >> (16 - s); R[n] = big(2, R, R, n, 1 << s, 0); }
    for (j = n - m; j >= 0; j--) {
        u = R[j + m];
        q = (two)u << 16 | R[j + m - 1];
        if (u == v1) { q = 0xffff; r = (two)R[j + m - 1] + v1; }        /* (it is never more) */
        else { r = q % v1; q = q / v1; }
        if (m > 1) while (r < 0x10000L && q * v2 > (r << 16 | R[j + m - 2])) { q--; r += v1; }
        /* R[j..] - q * b */
        c = h = 0;
        for (k = 0; k < m; k += i) {
            i = m - k; if (i > PART) i = PART;
            read1(b, k, i, part);
            if (s) h = big(2, part, part, i, 1 << s, h);
            c = big(1, R + j + k, part, i, (digit)q, c);
        }
        if (R[j + m] < c) {             /* one too many: that is rare */
            q--; c = h = 0;
            for (k = 0; k < m; k += i) {
                i = m - k; if (i > PART) i = PART;
                read1(b, k, i, part);
                if (s) h = big(2, part, part, i, 1 << s, h);
                c = big(0, R + j + k, part, i, 1, c);
            }
        }
        R[j + m] = q;
    }
    if (s) {                            /* what is left goes back */
        for (k = 0; k < m; k++) R[k] = R[k] >> s | (k + 1 < m ? R[k + 1] << (16 - s) : 0);
    }
}

/* down, not to 0; what is left has the sign of b */
static val quotient1(val x, val y, int mod)
{
    struct big a, b;
    int k, some = 0;
    val v;

    open1(&a, x); open1(&b, y);
    if (larger(&a, &b) < 0) {
        if (!mod) return NUM(a.n && a.neg != b.neg ? -1 : 0);
        if (!a.n || a.neg == b.neg) return x;
        return sum(&a, &b, 0);
    }
    divided(&a, &b);
    for (k = 0; k < b.n; k++) if (R[k]) some = 1;
    if (mod) {
        v = made(b.neg, b.n);
        if (!some || a.neg == b.neg) return v;
        open1(&a, y); open1(&b, v);
        return sum(&a, &b, 1);
    }
    k = a.n - b.n + 1;
    memmove(R, R + b.n, 2 * k); R[k] = 0;
    if (some && a.neg != b.neg) carry(0, 1);
    return made(a.neg != b.neg, k + 1);
}

/* ------------------------------------------------------------------ floats */
double fl(val v)
{
    double x;

    getbig(numbers[v >> 12], v << 1 & 8191, &x, 8);
    return x;
}
val flonum(double x)
{
    val v = newflo(&x);

    if (v) return v;
    v = cell(K_FLO);
#ifndef OS9
    if (x == 0) x = 0;                  /* there is no -0 on the CoCo */
#endif
    putbig(numbers[v >> 12], v << 1 & 8191, &x, 8);
    return v;
}
/* x is m * 2 to this, 0.5 <= m < 1 */
static int expo(double x)
{
    int e;
#ifdef OS9
    e = *(unsigned *)&x >> 4 & 2047;
    if (e) return e - 1022;
#endif
    frexp(x, &e);
    return e;
}

/* an integer: 0.5 <= the result < 1, times 2 to *e. It is rounded once */
static double fraction(struct big *b, int *e)
{
    digit t[5], some = 0, p[PART];
    int k, n, m, s = 0;
    double x;

    if (!b->n) { *e = 0; return 0; }
    memset(t, 0, sizeof t);
    n = b->n > 5 ? 5 : b->n;
    read1(b, b->n - n, n, t + 5 - n);
    for (; !(t[4] << s & 0x8000); s++) ;
    if (s) big(2, t, t, 5, 1 << s, 0);
    for (k = b->n - 5; k > 0 && !some; k -= n) {
        n = k > PART ? PART : k;
        read1(b, k - n, n, p);
        for (m = 0; m < n; m++) some |= p[m];
    }
    if (some || t[0]) t[1] |= 1;
    *e = 16 * b->n - s;
    x = ((double)((two)t[4] << 16 | t[3]) * 4294967296.0 + (double)((two)t[2] << 16 | t[1])) / 18446744073709551616.0;
    if (x >= 1) { x /= 2; ++*e; }
    return b->neg ? -x : x;
}

/* a number as a float; 0: it is too large */
static int floated(val v, double *x)
{
    struct big b;
    long k;
    int e;

    if (ISNUM(v)) { *x = INT(v); return 1; }
    if (KIND(v) == K_FLO) { *x = fl(v); return 1; }
    if (short1(v, &k)) { *x = k; return 1; }
    open1(&b, v);
    *x = fraction(&b, &e);
    if (e > 1024) return 0;
    *x = ldexp(*x, e);
    return 1;
}
/* argument k of a primitive */
static double real(int n, int k)
{
    double x;

    if (!numeric(ARG(k))) error(E_NUMBER, ARG(k));
    if (!floated(ARG(k), &x)) wrongp(E_OVERFLOW, n);
    return x;
}

/* a float without anything behind the point */
static val fixed(double x)
{
    int neg = x < 0, e, at, k;
    two hi, lo;
    double y;

    if (neg) x = -x;
    if (x < 2147483648.0) return integer(neg ? -(long)x : (long)x);
    y = frexp(x, &e) * 4294967296.0;
    hi = (two)y; lo = (two)((y - (double)hi) * 4294967296.0);
    e -= 64;                            /* hi and lo times 2 to this */
    at = e >= 0 ? e / 16 : -((15 - e) / 16); e -= 16 * at;
    memset(R, 0, 2 * (at > 0 ? at : 0));
    {   digit t[5];
        t[0] = lo & 0xffff; t[1] = lo >> 16; t[2] = hi & 0xffff; t[3] = hi >> 16; t[4] = 0;
        if (e) t[4] = big(2, t, t, 4, 1 << e, 0);
        for (k = 0; k < 5; k++) if (at + k >= 0) R[at + k] = t[k];
    }
    return made(neg, at + 5);
}

#define TOP2 8.98846567431158e307       /* 2 to the 1023 */
#define TOO(x) ((x) >= TOP2 || (x) <= -TOP2)
#define x t[0]
#define y t[1]
static val floats(int op, val a, val b)
{
    double t[2], r = 0;
    int e;

    if (!ISNUM(a) && !ISNUM(b) && KIND(a) == K_FLO && KIND(b) == K_FLO) twoflos(a, b, t);
    else if (!floated(a, t) || !floated(b, t + 1)) wrong(E_OVERFLOW, op, a, b);
    /* C's arithmetic ends the program when a result is too large */
    switch (op) {
    case O_SUB: y = -y;
    case O_ADD:
        if (expo(x) < 1024 && expo(y) < 1024) r = x + y;
        else { r = x / 2 + y / 2; if (TOO(r)) wrong(E_OVERFLOW, op, a, b); r *= 2; }
        break;
    case O_MUL:
        if (x == 0 || y == 0) break;
        e = expo(x) + expo(y);
        if (e > 1025) wrong(E_OVERFLOW, op, a, b);
        if (e < 1025) r = x * y;
        else { r = expo(x) > expo(y) ? x / 2 * y : y / 2 * x; if (TOO(r)) wrong(E_OVERFLOW, op, a, b); r *= 2; }
        break;
    case O_JNLT: return x < y ? T : NIL;
    case O_JNGT: return x > y ? T : NIL;
    case O_JNLE: return x <= y ? T : NIL;
    case O_JNGE: return x >= y ? T : NIL;
    case O_JNNE: return x == y ? T : NIL;
    default: error(E_INTEGER, KIND(a) == K_FLO && !ISNUM(a) ? a : b);
    }
    return flonum(r);
}
#undef x
#undef y
static double ratio(double x, double y, int n)
{
    int e = expo(x) - expo(y);
    double r;

    if (x == 0) return 0;
    if (e > 1024) wrongp(E_OVERFLOW, n);
    if (e < 1024) return x / y;
    r = x / 2 / y;
    if (TOO(r)) wrongp(E_OVERFLOW, n);
    return r * 2;
}

/* a is an integer, b a float: -1, 0, 1 as a is less, the same, more. Nothing is rounded */
static int compare(val a, double y)
{
    struct big p, q;
    long k;
    double x;
    val b;

    if (short1(a, &k)) return (double)k < y ? -1 : (double)k > y;
    if (y < 9007199254740992.0 && y > -9007199254740992.0) {
        open1(&p, a);
        if (p.n > 4) return p.neg ? -1 : 1;
        floated(a, &x);
        return x < y ? -1 : x > y;
    }
    b = fixed(y);                       /* (that can move a) */
    open1(&p, a); open1(&q, b);
    return order(&p, &q);
}

/* ------------------------------------------------------------------ what the machine leaves to C */
val arith(int op, val a, val b)
{
    long x, y, r = 0;
    int o;
    struct big p, q;

    if (!ISNUM(a) && !ISNUM(b) && KIND(a) == K_FLO && KIND(b) == K_FLO) return floats(op, a, b);
    if (!numeric(a)) error(E_NUMBER, a);
    if (!numeric(b)) error(E_NUMBER, b);
    if ((!ISNUM(a) && KIND(a) == K_FLO) || (!ISNUM(b) && KIND(b) == K_FLO)) {
        if (op < O_JNLT || op > O_JNNE || (!integral(a) && !integral(b))) return floats(op, a, b);
        o = integral(a) ? compare(a, fl(b)) : -compare(b, fl(a));
        goto ordered;
    }
    if ((op == O_DIV || op == O_MOD) && b == NUM(0)) wrong(E_DIVISION, op, a, b);
    if (short1(a, &x) && short1(b, &y)) {
        switch (op) {
        case O_SUB: y = -y;
        case O_ADD: if (x < 0 ? y < -LONGEST - x : y > LONGEST - x) { if (op == O_SUB) y = -y; break; } return integer(x + y);
        case O_MUL: if (x > 46340L || x < -46340L || y > 46340L || y < -46340L) break; return integer(x * y);
        case O_DIV: case O_MOD:
            r = x / y; x = x % y;
            if (x && (x < 0) != (y < 0)) { r--; x += y; }       /* down, not to 0 */
            return integer(op == O_MOD ? x : r);
        default: o = x < y ? -1 : x > y; goto ordered;
        }
    }
    open1(&p, a); open1(&q, b);
    switch (op) {
    case O_ADD: case O_SUB: return sum(&p, &q, op == O_SUB);
    case O_MUL: return product(&p, &q);
    case O_DIV: case O_MOD: return quotient1(a, b, op == O_MOD);
    }
    o = order(&p, &q);
ordered:
    switch (op) {
    case O_JNLT: o = o < 0; break;
    case O_JNGT: o = o > 0; break;
    case O_JNLE: o = o <= 0; break;
    case O_JNGE: o = o >= 0; break;
    default: o = !o;
    }
    return TRUTH(o);
}

int eql(val a, val b)
{
    struct big p, q;

    if (a == b) return 1;
    if (ISNUM(a) || ISNUM(b) || KIND(a) != KIND(b)) return 0;
    if (KIND(a) == K_FLO) return fl(a) == fl(b);
    if (KIND(a) != K_OBJ || !integral(a) || !integral(b)) return 0;
    open1(&p, a); open1(&q, b);
    return !order(&p, &q);
}

/* ------------------------------------------------------------------ as text */
/* v at buf, 0 at the end; 0: it is too long, and is in R from the result on, four figures each */
static int figureout(val v, char *buf)
{
    char *p;
    int n, k, m;
    struct big b;
    double x;

    if (ISNUM(v)) {
        k = INT(v); m = 0;
        if (k < 0) { k = -k; *buf++ = '-'; }
        do { buf[m++] = k % 10 + '0'; k /= 10; } while (k);
        buf[m] = 0;
        for (p = buf + m - 1; buf < p; ) { m = *buf; *buf++ = *p; *p-- = m; }
        return 0;
    }
    if (KIND(v) == K_FLO) {
        x = fl(v);
        for (n = x < 1e-292 && x > -1e-292 ? 1 : 15; n < 18; n++) {
            sprintf(buf, "%.*g", n, x);
            errno = 0;
            if (strtod(buf, (char **)0) == x && (errno != ERANGE || (x < 1 && x > -1))) break;
        }
        for (p = buf; *p && *p != '.' && *p != 'e'; p++) ;
        k = *p == 'e' ? atoi(p + 1) : 0;
        if (*p != '.') { *p++ = '.'; *p++ = '0'; *p = 0; }
        else while (*p && *p != 'e') p++;
        if (*p == 'e' && !k) k = atoi(p + 1);
        if (k) sprintf(p, "e%d", k); else *p = 0;
        return 0;
    }
    if (TYPE(v) == T_LONG) { sprintf(buf, "%ld", longof(v)); return 0; }
    open1(&b, v);
    read1(&b, 0, n = b.n, R);
    for (k = ROOM; n; ) {               /* four figures at a time, from the last, to the other end of the room */
        m = big(3, R, R, n, 10000, 0);
        while (n && !R[n - 1]) n--;
        R[--k] = m;
    }
    sprintf(buf, "%s%d", b.neg ? "-" : "", R[k]);
    return k + 1;
}
void printnumber(val v)
{
    char buf[40];
    int k = figureout(v, buf);

    outs(buf);
    if (k) for (; k < ROOM; k++) { sprintf(buf, "%04d", R[k]); outs(buf); }
}

/* v in another radix: as many figures at a time as a digit has room for */
void printradix(val v, int radix)
{
    char buf[17];
    int n, k, j, m, each = 1;
    digit unit = radix;
    struct big b;

    if (radix == 10) { printnumber(v); return; }
    while (unit <= 32767 / radix) { unit *= radix; each++; }
    open1(&b, v);
    read1(&b, 0, n = b.n, R);
    if (b.neg) outc('-');
    if (!n) outc('0');
    for (k = ROOM; n; ) {
        if (k <= n) error(E_HUGE, UNBOUND);
        m = big(3, R, R, n, unit, 0);
        while (n && !R[n - 1]) n--;
        R[--k] = m;
    }
    for (m = 0; k < ROOM; k++, m = 1) {         /* m: zeros in front are written, too */
        for (unit = R[k], j = each; j; unit /= radix) { n = unit % radix; buf[--j] = n < 10 ? n + '0' : n - 10 + 'A'; }
        for (; j < each - 1 && !m && buf[j] == '0'; j++) ;
        for (; j < each; j++) outc(buf[j]);
    }
}
val numberstring(val v)
{
    char buf[40];
    int k = figureout(v, buf), n = strlen(buf), p;

    if (!k) return string(buf, n);
    v = bigobject(T_STR, 0, NUM(n + 4 * (ROOM - k)), n + 4 * (ROOM - k));
    putbig(fetch(v, O_BLOCK) >> 8, p = fetch(v, O_PLACE), buf, n);
    for (p += n; k < ROOM; k++, p += 4) { sprintf(buf, "%04d", R[k]); putbig(fetch(v, O_BLOCK) >> 8, p, buf, 4); }
    return v;
}

int digitof(int c) { return isdigit(c) ? c - '0' : isalpha(c) ? tolower(c) - 'a' + 10 : 99; }

/* a number is read in parts: its figures are put into R, of which `used` are in use */
static int used;
void figures(char *s, int n, int base)
{
    int k, m, c, d;

    for (; n; n -= k) {
        k = base == 16 ? 3 : 4; if (k > n) k = n;
        for (d = 0, m = 1, c = 0; c < k; c++, s++, m *= base) d = d * base + digitof(*s);
        d = used ? big(2, R, R, used, m, d) : d;
        if (d) { if (used == DIGITS) error(E_HUGE, UNBOUND); R[used++] = d; }
    }
}
void nofigures(void) { used = 0; }
val figured(int neg) { return made(neg, used); }

static int baseof(char *s) { return *s != '#' ? 10 : tolower(s[1]) == 'x' ? 16 : tolower(s[1]) == 'o' ? 8 : tolower(s[1]) == 'b' ? 2 : 0; }

int lexeme(char *s, int n)
{
    int base, k, j;

    base = n > 1 ? baseof(s) : 10;
    if (!base) return 0;
    k = base == 10 ? 0 : 2;
    if (k < n && (s[k] == '-' || s[k] == '+')) k++;
    j = k;
    while (k < n && digitof(s[k]) < base) k++;
    if (k == j) return 0;
    if (k == n) return 1;
    if (base != 10) return 0;
    if (s[k] == '.') {
        j = ++k;
        while (k < n && isdigit(s[k])) k++;
        if (k == j) return 0;
        if (k == n) return 2;
    }
    if (s[k] != 'e' && s[k] != 'E') return 0;
    k++;
    if (k < n && (s[k] == '-' || s[k] == '+')) k++;
    j = k;
    while (k < n && isdigit(s[k])) k++;
    return k == n && k > j ? 2 : 0;
}

val number(char *s, int n)              /* (there is a 0 after it) */
{
    int base = baseof(s), neg;
    double x;

    if (lexeme(s, n) == 1) {
        if (base != 10) { s += 2; n -= 2; }
        neg = *s == '-';
        if (neg || *s == '+') { s++; n--; }
        nofigures(); figures(s, n, base);
        return figured(neg);
    }
    errno = 0;
    x = strtod(s, (char **)0);
    if (errno == ERANGE && (x > 1 || x < -1)) error(E_HUGEFLOAT, UNBOUND);
    return flonum(x);
}

/* ------------------------------------------------------------------ the functions */
static val num1(val v) { if (!numeric(v)) error(E_NUMBER, v); return v; }
static val int1(val v) { if (!integral(v)) error(E_INTEGER, v); return v; }
static int below0(val v) { return arith(O_JNLT, v, NUM(0)) == T; }
static val negative(val v) { return arith(O_SUB, NUM(0), v); }

val p_differ(int n) { return TRUTH(arith(O_JNNE, ARG(0), ARG(1)) == NIL); }
val p_numberp(int n) { return TRUTH(numeric(ARG(0))); }
val p_integerp(int n) { return TRUTH(integral(ARG(0))); }
val p_floatp(int n) { return TRUTH(!ISNUM(ARG(0)) && KIND(ARG(0)) == K_FLO); }
val p_float(int n) { val v = num1(ARG(0)); return integral(v) ? flonum(real(n, 0)) : v; }
val tofloat(val v) { double x; if (!floated(v, &x)) error(E_CONVERT, v); return KIND(v) == K_FLO && !ISNUM(v) ? v : flonum(x); }
/* The number that string v is the text of, or UNBOUND. One with 128 characters or more can only be an integer: it is read in parts */
val textnumber(val v)
{
    char buf[128], *s;
    int k = INT(fetch(v, O_MORE)), at, m, base, neg = 0, c;

    m = k < 128 ? k : 120;
    getbig(fetch(v, O_BLOCK) >> 8, at = fetch(v, O_PLACE), buf, m); buf[m] = 0;
    if (k < 128) return lexeme(buf, k) ? number(buf, k) : UNBOUND;
    base = baseof(s = buf);
    if (!base) return UNBOUND;
    if (base != 10) s += 2;
    if (*s == '-' || *s == '+') neg = *s++ == '-';
    for (nofigures(); ; m = k > 120 ? 120 : k, getbig(fetch(v, O_BLOCK) >> 8, at, s = buf, m)) {
        for (c = s - buf; c < m; c++) if (digitof(buf[c]) >= base) return UNBOUND;
        figures(s, m - (s - buf), base);
        k -= m; at += m;
        if (!k) return figured(neg);
    }
}
val p_parsenumber(int n)
{
    val v = ARG(0);

    if (!ISTYPE(v, T_STR)) error(E_STRING, v);
    v = textnumber(v);
    if (v == UNBOUND) error(E_NONUMBER, ARG(0));
    return v;
}
val p_abs(int n) { val v = num1(ARG(0)); return below0(v) ? negative(v) : v; }
static val most(int n, int op)
{
    val v = num1(ARG(0));
    int k;

    for (k = 1; k < n; k++) if (arith(op, ARG(k), v) == T) v = ARG(k);
    return v;
}
val p_max(int n) { return most(n, O_JNGT); }
val p_min(int n) { return most(n, O_JNLT); }

static val power2(int k)
{
    memset(R, 0, 2 * (k / 16 + 1));
    R[k / 16] = 1 << (k % 16);
    return made(0, k / 16 + 1);
}
/* is it one that is a float, too, without rounding? */
static int exactly(val v, double *x) { return floated(v, x) && *x < 9007199254740992.0 && *x > -9007199254740992.0; }
/* 2 * v + 1, times 2 to e - 1, as a float: v has more than 53 bits, and the 1 stands for all that comes after them. So it is rounded once */
static val rounded(val v, int e, int n)
{
    struct big b;
    double x;
    int k;

    v = arith(O_ADD, arith(O_ADD, v, v), NUM(1));
    open1(&b, v);
    x = fraction(&b, &k);
    e += k - 1;
    if (e > 1024) wrongp(E_OVERFLOW, n);
    return flonum(ldexp(x, e));
}

static val quotients(val a, val b, int n)
{
    val r;
    struct big p, q;
    double x = 0, y = 0;
    int e, f;

    num1(a); num1(b);
    if (arith(O_JNNE, b, NUM(0)) == T) wrongp(E_DIVISION, n);
    if (!integral(a) || !integral(b)) {
        if (!floated(a, &x) || !floated(b, &y)) wrongp(E_OVERFLOW, n);
        return flonum(ratio(x, y, n));
    }
    r = arith(O_DIV, a, b);
    if (eql(arith(O_MUL, r, b), a)) return r;
    if (exactly(a, &x) && exactly(b, &y)) return flonum(x / y);
    open1(&p, a); open1(&q, b);
    fraction(&p, &e); fraction(&q, &f);
    e = f + 64 - e;                     /* a times 2 to this has 64 bits more than b */
    if (e < -1100) wrongp(E_OVERFLOW, n);
    if (e > 1200) return flonum(0.0);
    if (e > 0) a = arith(O_MUL, a, power2(e)); else b = arith(O_MUL, b, power2(-e));
    r = arith(O_DIV, a, b);             /* (down: the 1 is right for those below 0, too) */
    if (eql(arith(O_MUL, r, b), a)) {
        open1(&p, r);
        x = fraction(&p, &f);
        return flonum(ldexp(x, f - e));
    }
    return rounded(r, -e, n);
}
val p_quotient(int n)
{
    val v = ARG(0);
    int k;

    for (k = 1; k < n; k++) v = quotients(v, ARG(k), n);
    return v;
}
val p_reciprocal(int n) { return quotients(NUM(1), ARG(0), n); }

/* 0: down, 1: up, 2: to 0, 3: to the nearest */
static val whole(val v, int how)
{
    double x, y;

    if (integral(num1(v))) return v;
    x = fl(v); y = floor(x);
    if (how == 1 || (how == 2 && x < 0)) y = ceil(x);
    if (how == 3 && (x - y > 0.5 || (x - y == 0.5 && fmod(y, 2.0) != 0))) y += 1;
    return fixed(y);
}
val p_floor(int n) { return whole(ARG(0), 0); }
val p_ceiling(int n) { return whole(ARG(0), 1); }
val p_truncate(int n) { return whole(ARG(0), 2); }
val p_round(int n) { return whole(ARG(0), 3); }

static val gcd(val a, val b)
{
    val t;
    long x, y, z;

    int1(a); int1(b);
    while (b != NUM(0)) {
        if (short1(a, &x) && short1(b, &y)) {
            while (y) { z = x % y; x = y; y = z; }
            a = integer(x); break;
        }
        t = arith(O_MOD, a, b); a = b; b = t;
    }
    return below0(a) ? negative(a) : a;
}
val p_gcd(int n) { return gcd(ARG(0), ARG(1)); }
val p_lcm(int n)
{
    val d = gcd(ARG(0), ARG(1));

    if (d == NUM(0) || ARG(0) == NUM(0) || ARG(1) == NUM(0)) return NUM(0);
    d = arith(O_MUL, arith(O_DIV, ARG(0), d), ARG(1));
    return below0(d) ? negative(d) : d;
}

static val root(val v)                  /* by Newton, from above */
{
    struct big b;
    val x, y;
    int k, e;
    long l;

    if (short1(v, &l)) return integer((long)sqrt((double)l));
    open1(&b, v);
    fraction(&b, &e);
    e = (e + 1) / 2;                    /* 2 to this is not less */
    for (k = 0; k <= e / 16; k++) R[k] = 0;
    R[e / 16] = 1 << (e % 16);
    x = made(0, e / 16 + 1);
    for (;;) {
        y = arith(O_DIV, arith(O_ADD, x, arith(O_DIV, v, x)), NUM(2));
        if (arith(O_JNLT, y, x) == NIL) return x;
        x = y;
    }
}
static val notbelow(val v) { if (below0(v)) error(E_ARGUMENT, v); return v; }
val p_isqrt(int n) { return root(notbelow(int1(ARG(0)))); }
val p_sqrt(int n)
{
    val v = notbelow(num1(ARG(0))), r;
    struct big b;
    double x;
    int e;

    if (!integral(v)) return flonum(sqrt(fl(v)));
    r = root(v);
    if (eql(arith(O_MUL, r, r), v)) return r;
    if (exactly(v, &x)) return flonum(sqrt(x));
    open1(&b, v);
    fraction(&b, &e);
    if (e >= 110) return rounded(r, 0, n);
    return rounded(root(arith(O_MUL, v, power2(80))), -40, n);
}

/* the Mac's functions give infinity, and do not set errno */
static int toolarge(double x) { return x > 1.7976931348623157e308 || x < -1.7976931348623157e308 || (errno == ERANGE && (x > 1 || x < -1)); }

val p_expt(int n)
{
    val a = num1(ARG(0)), b = num1(ARG(1)), r;
    long k;
    double x, y, z;

    if (integral(b) && !below0(b) && integral(a)) {
        if (a == NUM(0)) return b == NUM(0) ? NUM(1) : a;
        if (a == NUM(1)) return a;
        if (a == NUM(-1)) return arith(O_MOD, b, NUM(2)) == NUM(0) ? NUM(1) : a;
        if (!short1(b, &k)) error(E_HUGE, UNBOUND);
        for (r = NUM(1); ; ) {
            if (k & 1) r = arith(O_MUL, r, a);
            k >>= 1;
            if (!k) return r;
            a = arith(O_MUL, a, a);
        }
    }
    if (b == NUM(0)) return flonum(1.0);
    x = real(n, 0); y = real(n, 1);
    if (x == 0) { if (y <= 0) error(E_ARGUMENT, b); return integral(a) && integral(b) ? NUM(0) : flonum(0.0); }
    if (x < 0 && !integral(b)) error(E_ARGUMENT, a);
    if (!short1(b, &k) && integral(b)) k = arith(O_MOD, b, NUM(2)) == NUM(0) ? 0 : 1;
    errno = 0;
    z = pow(x < 0 ? -x : x, y);
    if (toolarge(z)) wrongp(E_OVERFLOW, n);
    if (x < 0 && integral(b) && k & 1) z = -z;
    return flonum(z);
}

static val real1(int n, int k)
{
    double x = real(n, 0), r = 0, u;

    errno = 0;
    switch (k) {
    case 0: r = exp(x); break;
    case 1: if (x <= 0) error(E_ARGUMENT, ARG(0)); r = log(x); break;
    case 2: r = sin(x); break;
    case 3: r = cos(x); break;
    case 4: r = tan(x); break;
    case 5: r = atan(x); break;
    case 6: r = sinh(x); break;
    case 7: r = cosh(x); break;
    case 8: r = tanh(x); break;
    case 9:
        if (x <= -1 || x >= 1) error(E_ARGUMENT, ARG(0));
        u = x < 0 ? -x : x;
        u = 2 * u / (1 - u);
        r = 1 + u;                      /* what is lost here is lost below, too, and that goes away */
        r = r == 1 ? u : log(r) * u / (r - 1);
        r = x < 0 ? -r / 2 : r / 2;
    }
    if (toolarge(r)) wrongp(E_OVERFLOW, n);
    return flonum(r);
}
val p_exp(int n) { return real1(n, 0); }
val p_log(int n) { return real1(n, 1); }
val p_sin(int n) { return real1(n, 2); }
val p_cos(int n) { return real1(n, 3); }
val p_tan(int n) { return real1(n, 4); }
val p_atan(int n) { return real1(n, 5); }
val p_sinh(int n) { return real1(n, 6); }
val p_cosh(int n) { return real1(n, 7); }
val p_tanh(int n) { return real1(n, 8); }
val p_atanh(int n) { return real1(n, 9); }
val p_atan2(int n)
{
    double y = real(n, 0), x = real(n, 1);

    if (x == 0 && y == 0) error(E_ARGUMENT, ARG(1));
    return flonum(atan2(y, x));
}

void constantly(val s);
void initnumbers(int step)
{
    static char *names[] = { "*pi*", "*most-positive-float*", "*most-negative-float*" };
    static double are[] = { 3.141592653589793, 1.7976931348623157e308, -1.7976931348623157e308 };
    int k;
    val s;

    if (step == 1) for (k = 0; k < 3; k++) { s = intern(names[k], strlen(names[k])); store(s, S_VALUE, flonum(are[k])); constantly(s); }
}

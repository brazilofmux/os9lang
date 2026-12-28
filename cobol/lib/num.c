/* Arithmetic: a stack of numbers of up to 160 bits, exactly. ADD and SUBTRACT of digits are in add.c */
#include "cb.h"

#include "num.h"

static struct big st[DEPTH];
struct big *cb_top = st - 1;
#define top cb_top
int cb_size;

/* w times m, and a, for m to 10000 */
void cb_scaleup(struct big *b, int m, int a)
{
    word *w = b->w, c = a;
    unsigned long v;
    int k;

    for (k = b->n; k; k--) { v = (unsigned long)*w * m + c; *w++ = (word)v; c = (word)(v >> 16); }
    if (c && b->n < WORDS) { *w = c; b->n++; }
}

/* w divided by m, for m to 10000: the remainder */
int cb_down(struct big *b, int m)
{
    word *w = b->w + b->n, r = 0;
    unsigned long v;
    int k;

    for (k = b->n; k; k--) { v = (unsigned long)r << 16 | *--w; *w = (word)(v / m); r = (word)(v % m); }
    while (b->n && !b->w[b->n - 1]) b->n--;
    return r;
}

static int ten(int n) { return n == 0 ? 1 : n == 1 ? 10 : n == 2 ? 100 : 1000; }

/* k digits more behind the point, or less. (If there is no room for more: as many as there is room for) */
void cb_toscale(struct big *b, int s)
{
    int k = s - b->scale;

    if (k > 0) for (; k > 0; k -= 4) {
        if (b->n == WORDS) return;
        if (k < 4) { cb_scaleup(b, ten(k), 0); b->scale += k; } else { cb_scaleup(b, 10000, 0); b->scale += 4; }
    }
    else for (; k < 0; k += 4) if (k > -4) cb_down(b, ten(-k)); else cb_down(b, 10000);
    b->scale = s;
}

struct big *cb_push(void)
{
    if (top == st + DEPTH - 1) _fail(25);
    top++;
    top->neg = top->bad = 0; top->n = 0;
    return top;
}

void cb_load(char *p, struct field *f)
{
    struct big *b = cb_push();
    char d[MAXD];
    int n = f->digits, k, v;
    char *q = d;

    b->scale = f->scale;
    if (f->type == F_COMP || f->type == F_COMP5) {      /* they are words already */
        n = f->size / 2;
        for (k = 0; k < n; k++) b->w[k] = ((word *)p)[n - 1 - k];
        if (f->flags & SIGNED && b->w[n - 1] & 0x8000) {
            b->neg = 1;
            for (v = 1, k = 0; k < n; k++) { b->w[k] = ~b->w[k] + v; if (b->w[k]) v = 0; }
        }
        while (n && !b->w[n - 1]) n--;
        b->n = n;
        return;
    }
    if (!ISNUM(f)) {                                    /* text: a number of 18 digits */
        n = 18; b->scale = 0;
        b->neg = cb_text(d, 18, 0, p, f->size > 255 ? 255 : f->size);
    } else b->neg = cb_get(d, p, f);
    while (n && *q == '0') { q++; n--; }
    while (n) {
        k = n & 3 ? n & 3 : 4;
        n -= k;
        for (v = 0; k; k--) v = v * 10 + (*q++ - '0');
        cb_scaleup(b, 10000, v);
    }
}

static int compare(struct big *a, struct big *b)
{
    int k;

    if (a->n != b->n) return a->n > b->n ? 1 : -1;
    for (k = a->n - 1; k >= 0; k--) if (a->w[k] != b->w[k]) return a->w[k] > b->w[k] ? 1 : -1;
    return 0;
}

/* a + b without signs, or a - b, where a is not less */
static void plus(struct big *a, struct big *b)
{
    unsigned long v = 0;
    int k;

    while (a->n < b->n) a->w[a->n++] = 0;
    for (k = 0; k < a->n; k++) { v += a->w[k]; if (k < b->n) v += b->w[k]; a->w[k] = (word)v; v >>= 16; }
    if (v && a->n < WORDS) a->w[a->n++] = (word)v;
}

static void minus(struct big *a, struct big *b)
{
    word x, y, c = 0;
    int k;

    for (k = 0; k < a->n; k++) {
        x = a->w[k]; y = k < b->n ? b->w[k] : 0;
        a->w[k] = x - y - c;
        c = c ? x <= y : x < y;
    }
    while (a->n && !a->w[a->n - 1]) a->n--;
}

static void addto(struct big *a, struct big *b)
{
    struct big t;

    if (a->scale < b->scale) cb_toscale(a, b->scale);
    if (b->scale < a->scale) cb_toscale(b, a->scale);
    if (a->scale != b->scale) { if (a->scale > b->scale) cb_toscale(a, b->scale); else cb_toscale(b, a->scale); }
    if (a->neg == b->neg) plus(a, b);
    else if (compare(a, b) >= 0) minus(a, b);
    else { t = *a; *a = *b; minus(a, &t); }
}

void cb_times(struct big *a, struct big *b)
{
    word r[2 * WORDS], c;
    unsigned long v;
    int i, k, n;

    memset((char *)r, 0, sizeof r);
    for (i = 0; i < a->n; i++) {
        for (c = 0, k = 0; k < b->n; k++) { v = (unsigned long)a->w[i] * b->w[k] + r[i + k] + c; r[i + k] = (word)v; c = (word)(v >> 16); }
        r[i + k] = c;
    }
    n = a->n + b->n;
    while (n && !r[n - 1]) n--;
    a->scale += b->scale;
    a->neg ^= b->neg;
    while (n > WORDS) {                         /* too long: the last digits go */
        for (c = 0, k = n - 1; k >= 0; k--) { v = (unsigned long)c << 16 | r[k]; r[k] = (word)(v / 10000); c = (word)(v % 10000); }
        a->scale -= 4;
        while (n && !r[n - 1]) n--;
    }
    memcpy((char *)a->w, (char *)r, n * sizeof(word));
    a->n = n;
}

/* a / b, with some 20 digits more than b has */
void cb_over(struct big *a, struct big *b)
{
    word q[WORDS], r[WORDS + 1], t, c, h;
    unsigned long v, u;
    int k, j, n = b->n;

    a->neg ^= b->neg;
    if (!n) { a->bad = 1; return; }
    if (!a->n) { a->scale = 0; return; }
    while (a->n < n + 5 && a->n < WORDS) { cb_scaleup(a, 10000, 0); a->scale += 4; }
    a->scale -= b->scale;
    if (n == 1 && b->w[0] <= 10000) { cb_down(a, b->w[0]); return; }
    /* as by hand, a word at a time; for this the divisor's highest bit must be set */
    for (h = 1, t = b->w[n - 1]; !(t & 0x8000); t <<= 1) h <<= 1;
    if (h > 1) {
        for (c = 0, k = 0; k < n; k++) { v = (unsigned long)b->w[k] * h + c; b->w[k] = (word)v; c = (word)(v >> 16); }
    }
    for (c = 0, k = 0; k < a->n; k++) { v = (unsigned long)a->w[k] * h + c; a->w[k] = (word)v; c = (word)(v >> 16); }
    memset((char *)r, 0, sizeof r);
    memset((char *)q, 0, sizeof q);
    t = b->w[n - 1];
    /* r: the remainder so far, of n + 1 words; c is what went over a's end */
    r[0] = c;
    for (j = a->n - 1; j >= 0; j--) {
        for (k = n; k; k--) r[k] = r[k - 1];
        r[0] = a->w[j];
        v = (unsigned long)r[n] << 16 | r[n - 1];
        if (r[n] >= t) u = 65535L; else u = v / t;
        if (u) {
            for (;;) {                          /* u may be 1 or 2 too large */
                unsigned long m = 0;
                word bor = 0, x, y, s[WORDS + 1];

                for (k = 0; k <= n; k++) {
                    if (k < n) m += u * b->w[k];
                    y = (word)m; m >>= 16;
                    x = r[k];
                    s[k] = x - y - bor;
                    bor = bor ? x <= y : x < y;
                }
                if (!bor) { memcpy((char *)r, (char *)s, (n + 1) * sizeof(word)); break; }
                u--;
            }
        }
        q[j] = (word)u;
    }
    memcpy((char *)a->w, (char *)q, a->n * sizeof(word));
    while (a->n && !a->w[a->n - 1]) a->n--;
}

/* + - * / of the two on top; r: the second - the first. n: the sign of the one on top, d: it is there twice, s: the two change places */
void cb_op(int op)
{
    struct big *b = top, *a;

    if (op == 'n') { b->neg ^= 1; return; }
    if (op == 's') { struct big t; t = *b; *b = b[-1]; b[-1] = t; return; }
    if (op == 'd') { a = cb_push(); *a = *b; return; }
    a = --top;
    if (b->bad) a->bad = 1;
    if (a->bad) return;
    switch (op) {
    case 'r': a->neg ^= 1; addto(a, b); break;
    case '-': b->neg ^= 1; /* and */
    case '+': addto(a, b); break;
    case '*': cb_times(a, b); break;
    case '/': cb_over(a, b); break;
    }
}

static void round1(struct big *b, int s)
{
    int k = b->scale - s, r;

    if (k > 0) {
        cb_toscale(b, s + 1);
        r = cb_down(b, 10);
        b->scale = s;
        if (r >= 5) { if (b->n) { cb_scaleup(b, 1, 1); } else { b->n = 1; b->w[0] = 1; } }
    }
}

/* the number on top as a quotient that field f would have, not rounded: for REMAINDER */
void cb_cut(struct field *f)
{
    if (top->bad) return;
    if (top->scale > f->scale) cb_toscale(top, f->scale);
    if (!(f->flags & SIGNED) && ISNUM(f)) top->neg = 0;
}

/* the number on top into a field, and off */
void cb_store(char *p, struct field *f, int how)
{
    struct big b;
    char d[MAXD];
    int n = f->digits, r, k, neg;

    b = *top;
    if (!(how & KEEP)) top--;
    if (how & AFTER && cb_size) return;
    if (b.bad) { cb_size = 1; return; }
    if (how & ROUND) round1(&b, f->scale);
    cb_toscale(&b, f->scale);
    if (!b.n) b.neg = 0;
    if (f->type == F_COMP5) {                   /* only what the bytes can hold */
        k = f->size / 2;
        if (how & CHECK && (b.n > k || (b.n == k && f->flags & SIGNED && b.w[k - 1] & 0x8000))) { cb_size = 1; return; }
        while (b.n < k) b.w[b.n++] = 0;
        neg = b.neg && f->flags & SIGNED;
        for (r = 1, n = 0; n < k; n++) {
            if (neg) { b.w[n] = ~b.w[n] + r; if (b.w[n]) r = 0; }
            ((word *)p)[k - 1 - n] = b.w[n];
        }
        return;
    }
    for (k = n; k > 0 && b.n; ) {
        r = cb_down(&b, k >= 4 ? 10000 : ten(k));
        for (neg = k >= 4 ? 4 : k; neg; neg--) { d[--k] = '0' + r % 10; r /= 10; }
    }
    while (k > 0) d[--k] = '0';
    if (b.n && how & CHECK) { cb_size = 1; return; }
    if (f->type == F_NED) cb_edit(p, f, d, b.neg); else cb_put(p, f, d, b.neg);
}

/* the number on top as an int: for subscripts and counts; 0 if it does not fit */
int cb_toint(void)
{
    struct big *b = top--;

    if (b->bad) return 0;
    cb_toscale(b, 0);
    if (b->n > 1 || (b->n && b->w[0] > 32767)) return 0;
    return !b->n ? 0 : b->neg ? -(int)b->w[0] : (int)b->w[0];
}

/* the two on top compared, both off */
int cb_cmp(void)
{
    struct big *b = top--, *a = top--;

    b->neg ^= 1;
    addto(a, b);
    return !a->n ? 0 : a->neg ? -1 : 1;
}

/* to += from, or -= ; this is what most programs do */
void cb_add(char *p, struct field *f, char *q, struct field *g, int how, int sub)
{
    cb_load(p, f);
    cb_load(q, g);
    cb_op(sub ? '-' : '+');
    cb_store(p, f, how);
}

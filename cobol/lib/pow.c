/* Powers. By a whole number exactly, by others with double's 15 digits */
#include "cb.h"
#include <math.h>

int cb_ws[560];                         /* 160 for num.asm, and 20 numbers */

double cb_real(struct big *b)
{
    double d = 0;
    int k;

    for (k = b->n - 1; k >= 0; k--) d = d * 10000.0 + b->w[k];
    d = d * pow(10.0, -4.0 * b->scale);
    return b->neg ? -d : d;
}

void cb_fromreal(struct big *b, double d)
{
    int e, k;
    double p;

    b->neg = 0;
    if (d < 0) { b->neg = 0x40; d = -d; }
    if (d < 1e-70) { b->neg = b->n = b->scale = 0; return; }
    e = (int)floor(log10(d) / 4);
    p = pow(10.0, 4.0 * e);
    d = d / p + 5e-13;                          /* now below 10000: four words of it, of which the first may have one digit */
    b->n = 4; b->scale = 3;
    for (k = 3; k >= 0; k--) { b->w[k] = (word)d; d = (d - b->w[k]) * 10000.0; }
    for (; e > 0; e--) {
        if (b->scale) b->scale--;
        else { if (b->n >= 14) { b->bad = 1; return; } memmove((char *)(b->w + 1), (char *)b->w, 2 * b->n); b->w[0] = 0; b->n++; }
    }
    if (e < -20) { b->neg = b->n = b->scale = 0; return; }
    b->scale -= e;
}

/* a ** b of the two on top */
void cb_pow(void)
{
    struct big t, *b = TOP, *a = b - 1;
    int e = 0, k, whole = 1;

    if (b->bad || (!a->n && (!b->n || b->neg))) a->bad = 1;
    if (a->bad || !b->n) goto simple;
    for (k = 0; k < b->scale && k < b->n; k++) if (b->w[k]) whole = 0;
    if (!whole) {
        if (a->neg) { a->bad = 1; goto simple; }
        if (a->n) cb_fromreal(a, pow(cb_real(a), cb_real(b)));
        cb_ws[1] -= sizeof(struct big);
        return;
    }
    k = b->n - b->scale;
    if (k > 1) { a->bad = 1; goto simple; }
    e = b->w[b->n - 1];
    whole = b->neg;                             /* now: 1 divided by it */
    t = *a;
    a->neg = a->scale = 0; a->n = 1; a->w[0] = 1;
    *b = t;                                     /* a: the result so far, b: the base and its squares */
    while (e) {
        if (e & 1) { cb_n(32 + 7); cb_ws[1] -= sizeof(struct big); t = *b; cb_n(32 + 4); b[0] = t; cb_ws[1] += sizeof(struct big); }
        e >>= 1;
        if (e) { cb_n(32 + 7); cb_n(32 + 4); }
    }
    cb_ws[1] -= sizeof(struct big);
    if (whole) { *b = *a; b->neg = 0; whole = a->neg; a->neg = a->scale = 0; a->n = 1; a->w[0] = 1; cb_ws[1] += sizeof(struct big); cb_n(32 + 5); a->neg = whole; }
    return;
simple:
    cb_ws[1] -= sizeof(struct big);
    if (!a->bad) { a->neg = a->scale = 0; a->n = 1; a->w[0] = 1; }
}

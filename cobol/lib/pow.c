/* Powers. By a whole number exactly, by others with double's 15 digits */
#include "cb.h"
#include "num.h"
#include <math.h>

static double real(struct big *b)
{
    double d = 0;
    int k;

    for (k = b->n - 1; k >= 0; k--) d = d * 65536.0 + b->w[k];
    return d * pow(10.0, (double)-b->scale);
}

static void fromreal(struct big *b, double d)
{
    int e = (int)floor(log10(d)), k;
    double p = 1e12;
    int v;

    d = floor(d * pow(10.0, (double)(14 - e)) + 0.5);          /* 15 digits, or 16 */
    b->n = 0; b->neg = 0; b->scale = 14 - e;
    for (k = 0; k < 4; k++, p /= 10000.0) { v = (int)(d / p); d -= v * p; cb_scaleup(b, 10000, v); }
    if (b->scale < 0) cb_toscale(b, 0);
}

/* a ** b of the two on top */
void cb_pow(void)
{
    struct big t, *b = cb_top--, *a = cb_top;
    word e;
    int k, whole = 1;

    if (b->bad || (!a->n && (!b->n || b->neg))) a->bad = 1;
    if (a->bad) return;
    t = *b;
    for (k = b->scale; k > 0; k--) if (cb_down(&t, 10)) { whole = 0; break; }
    if (!whole) {
        if (a->neg) { a->bad = 1; return; }
        if (!a->n) return;
        t = *a;
        fromreal(a, pow(real(&t), b->neg ? -real(b) : real(b)));
        return;
    }
    cb_toscale(b, 0);
    if (b->n > 1) { if (a->n > 1 || a->w[0] > 1 || a->scale) a->bad = 1; else if (!(b->w[0] & 1)) a->neg = 0; return; }
    e = b->n ? b->w[0] : 0;
    t = *a;
    a->neg = 0; a->scale = 0; a->n = 1; a->w[0] = 1;
    while (e) {
        if (e & 1) cb_times(a, &t);
        e >>= 1;
        if (e) { struct big u; u = t; cb_times(&t, &u); }
    }
    if (b->neg) { t = *a; a->neg = 0; a->scale = 0; a->n = 1; a->w[0] = 1; cb_over(a, &t); a->neg = t.neg; }
}

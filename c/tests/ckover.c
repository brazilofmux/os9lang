/* -g: sums that fit are right, whatever the operands are; those that do not are left out here, by what longs say */
#include <stdio.h>
static int v[] = { 0, 1, -1, 2, -2, 3, 7, 100, -100, 127, 128, -128, -129, 181, 182, -181, -182, 255, 256, 257,
    16383, 16384, -16384, -16385, 32766, 32767, -32767, -32767 - 1 };
#define N (sizeof v / sizeof v[0])
static int g, h;
static long done, bad;
static int fits(long x) { return x >= -32768 && x <= 32767; }
static int id(int x) { return x; }
static void see(long is, long want) { done++; if (is != want) { bad++; printf("%ld, not %ld (%d %d)\n", is, want, g, h); } }
int main(void)
{
    int i, j, a, b, *p, *q, c[10], d[3][4], n;
    unsigned u;
    struct tail { int n; char s[1]; } *t;
    char room[20];

    for (i = 0; i < N; i++) {
        a = g = v[i]; p = &a;
        if (a != -32767 - 1) { see(-a, 0L - a); see(-id(a), 0L - a); }
        for (j = 0; j < N; j++) {
            b = h = v[j]; q = &b;
            if (fits((long)a + b)) { see(a + b, (long)a + b); see(g + h, (long)a + b); see(*p + *q, (long)a + b); see(id(a) + id(b), (long)a + b);
                n = a; n += b; see(n, (long)a + b); c[i % 10] = a; c[i % 10] += b; see(c[i % 10], (long)a + b); }
            if (fits((long)a - b)) { see(a - b, (long)a - b); see(g - h, (long)a - b); see(*p - *q, (long)a - b); see(id(a) - id(b), (long)a - b);
                n = a; n -= b; see(n, (long)a - b); c[i % 10] = a; c[i % 10] -= b; see(c[i % 10], (long)a - b); }
            if (fits((long)a * b)) { see(a * b, (long)a * b); see(g * h, (long)a * b); see(id(a) * id(b), (long)a * b); n = a; n *= b; see(n, (long)a * b); }
            u = a; u += b; see((long)u, ((long)a + b) & 65535L);
            u = a; u = u * b; see((long)u, ((long)a * b) & 65535L);
        }
        if (fits((long)a + 5)) see(a + 5, a + 5L);
        if (fits((long)a - 5)) see(a - 5, a - 5L);
        if (fits(5L - a)) see(5 - a, 5L - a);
        if (fits((long)a * 8)) see(a * 8, a * 8L);
        if (fits((long)a * -3)) see(a * -3, a * -3L);
        if (a < 32767) { n = a; see(n++, a); see(n, a + 1L); n = a; see(++n, a + 1L); c[3] = a; c[id(3)]++; see(c[3], a + 1L); }
        if (a > -32767 - 1) { n = a; see(n--, a); see(n, a - 1L); n = a; see(--n, a - 1L); c[3] = a; c[id(3)]--; see(c[3], a - 1L); }
    }
    /* what looks wrong and is not */
    n = 10;
    for (p = c; p < &c[n]; p++) *p = p - c;
    for (p = &c[10], i = 0; p > c; ) i += *--p;
    see(i, 45);
    for (i = 0; i < 3; i++) for (j = 0; j < 4; j++) d[i][j] = i * 4 + j;
    for (i = 0, p = &d[0][0]; p < &d[i][4]; p++) i += 0;
    see(p - &d[0][0], 4); see(&d[id(3)][0] - &d[0][0], 12); see(d[id(2)][id(3)], 11);
    t = (struct tail *)room; for (i = 0; i < 10; i++) t->s[i] = i;
    see(t->s[id(9)], 9); see("abc"[id(3)], 0); see((&c[id(5)])[-2], 3);
    n = 9; see(c[n--], 9); see(n, 8); see(sizeof c[20], 2);
    printf("%ld right, %ld wrong\n", done - bad, bad);
    return 0;
}

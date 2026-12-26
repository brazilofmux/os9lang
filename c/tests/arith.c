/* shifts, division and the like by constants, and by variables; comparisons of bytes */
#include <stdio.h>
#define S (short)               /* where an int has 32 bits, the same */
#define U (unsigned short)
short v[] = { 0, 1, -1, 2, 7, 255, 256, -256, 1000, -1000, 32767, -32767 - 1, 12345, -12345, 128, -128 };
#define N (sizeof v / sizeof v[0])
#define SH(k) printf("%d %d %u ", S(U a << k), S(a >> k), U(u >> k))
#define DI(k) printf("%u %u %d %d ", U(u / k), U(u % k), S(a / k), S(a % k))
struct s { char c; unsigned char d; short i; struct s *next; } x[3];
int two(int a, int b) { return a * 100 + b; }
int main(void)
{
    short i, a, n = 0, k; unsigned short u; char c; unsigned char d; long l; struct s *p; short *q; char *t;

    for (i = 0; i < N; i++) {
        a = v[i]; u = a; c = a; d = a;
        SH(0); SH(1); SH(4); SH(7); SH(8); SH(9); SH(15); printf("\n");
        DI(1); DI(2); DI(8); DI(10); DI(16384); printf("%u %u\n", u / 32768u, u % 32768u);
        k = i & 7; printf("%d %d %u %d %d %d %d ", S(U a << k), S(a >> k), U(u >> k), S(a * 3), S(a * 4), S(a * 16), S(a * -7));
        printf("%d %d %d %d %d %d ", a & 15, a & 255, S(a & 0xff00), a | 256, a ^ -1, ~a & 1);
        printf("%d%d%d%d%d%d ", c < 0, c >= 0, c == -1, c > 127 - 1, c != 0, c <= -128);
        printf("%d%d%d%d%d%d ", d < 128, d >= 200, d == 255, d > 0, d != 0, d <= 1);
        printf("%d%d%d%d%d%d ", a < 0, a >= 0, u < 3, u >= 40000u, a > 255, u <= 256);
        printf("%d%d%d%d%d%d\n", c < d, c == d, a < c, u > d, c == a, d >= a);
        l = a; l = l * 3 + u; printf("%ld %d %d ", l, l < 0, l == a); l -= 70000; l >>= 3; printf("%ld %d %d\n", l, (int)l, !l);
    }
    for (p = x, i = 0; i < 3; i++, p++) { p->c = i - 1; p->d = 254 + i; p->i = i * 300; p->next = x + (i + 1) % 3; }
    for (p = x, i = 0; i < 7; i++, p = p->next) { n += p->i++ + ++p->next->i - p->d--; p->c += 100; p->next->next->c--; }
    for (i = 0; i < 3; i++) printf("%d %d %d ", x[i].c, x[i].d, x[i].i);
    q = &x[1].i; *q += 5; *q <<= 2; *q /= 3; *q %= 100; *q ^= 77; k = (*q)++ - --*q; printf("%d %d %d\n", n, *q, k);
    a = 3; q = &a; *q = 9; a += *q; k = a; *q = 1; printf("%d %d %d\n", a, k, a + k);
    printf("%d %d\n", two(a ? 5 : 6, k > 3 && a < 3 || 0), two(two(1, 2), two(3, !a)));
    for (i = 0, k = 0; i < 300; i++) switch (i % 7) { case 0: k++; case 1: k += 2; break; case 5: continue; case 6: k -= i > 100; break; default: k ^= 1; }
    for (t = "a\377b"; *t; t++) printf("%d ", *t); do { k--; if (k & 1) continue; k -= 3; } while (k > 0); printf("%d\n", k);
    return 0;
}

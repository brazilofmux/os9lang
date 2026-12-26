#include <stdio.h>
#include <stdlib.h>
struct a { unsigned x : 3; unsigned y : 5; int z : 4; unsigned : 2; unsigned w : 2; int n; unsigned long l; unsigned p : 9, q : 9; unsigned : 0; int r : 1; char c; int s : 16; };
struct a g = { 5, 17, -3, 2, 1234, 70000, 300, 400, -1, 'c', -999 };
static struct a h[3] = { { 1, 2 }, { 7, 31, 7, 3, 1, 1, 511, 511, 0 }, { 0 } };
union u { unsigned a : 4; int b : 6; unsigned c; };
union u v = { 9 };
void show(struct a *p) { printf("%d %d %d %d %d %ld %d %d %d %c %d\n", p->x, p->y, p->z, p->w, p->n, p->l, p->p, p->q, p->r, p->c ? p->c : '-', p->s); }
int calls = 0;
struct a *next(void) { calls++; return &h[calls % 3]; }
int side(void) { g.y = 9; return 6; }
struct a give(int k) { struct a t; t = g; t.x = k; return t; }
int main(void)
{
    struct a l, *p = &l; int i; unsigned u;
    show(&g); for (i = 0; i < 3; i++) show(&h[i]);
    l = g; l.x = 12; l.z = 7; l.z++; show(&l);
    p->y += 20; p->q -= 1; p->w ^= 3; p->z *= 3; show(p);
    printf("%d ", p->x++); printf("%d ", p->x); printf("%d\n", ++p->x > 3);
    printf("%d ", p->z--); printf("%d ", --p->z); printf("%d ", p->y = 40); printf("%d\n", p->z = 9);
    g.x = side(); show(&g);
    g.x = g.y = g.z = 5; show(&g);
    next()->y += 3; next()->y++; i = next()->y--; printf("%d %d\n", calls, i); for (i = 0; i < 3; i++) show(&h[i]);
    v.b = -5; printf("%d %d ", v.a, v.b); v.c = 0; v.a = 21; printf("%u\n", v.c);
    if (g.x && !h[2].p) printf("ok "); u = g.p; printf("%u %d\n", u, give(3).x);
    printf("%d %d\n", (int)(g.z << 2), -g.y < 0);
    for (g.y = 0; g.y < 30; g.y += 7) printf("%d ", g.y); printf("\n");
    h[1].l = h[1].p = 700; show(&h[1]);
    g.z = 3.7; g.p = 2.5 * 100; g.p += 1.5; show(&g);
    switch (g.x) { case 5: printf("five\n"); }
    return 0;
}

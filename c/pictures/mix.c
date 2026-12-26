/* Many things at random, W wide with N colours: SEED says which. gmodel.c shows its picture when a key is asked for */
#include <graph.h>
#include <stdlib.h>
static unsigned long seed = SEED * 7919L + 1;
static int r(int n)
{
    seed = (seed * 1103515245L + 12345) & 0x7fffffffL;
    return (int)((seed >> 8) % n);
}
#ifdef FAR                              /* as far out as graph.h allows */
#define R 1001
static int x(void) { return r(3) ? r(16001) - 8000 : r(W); }
static int y(void) { return r(3) ? r(16001) - 8000 : r(200); }
#else
#define R 100
static int x(void) { return r(4) ? r(W) : r(3 * W) - W; }
static int y(void) { return r(4) ? r(200) : r(600) - 200; }
#endif
int main(void)
{
    int k, c, a, b, kind, x1, y1, x2, y2, u;
    void *image;

    if (gopen(W, N) < 0) return 1;
    a = 1 + r(60); b = 1 + r(40);
    image = malloc(gsize(a, b));
    for (k = 0; k < COUNT; k++) {
        c = r(N);                       /* (each by itself: the order of arguments is not fixed) */
        kind = KIND ? KIND : r(9) + 1;
        x1 = x(); y1 = y(); x2 = x(); y2 = y();
        switch (kind) {
        case 1: gline(x1, y1, x2, y2, c); break;
        case 2: gbox(x1, y1, x2, y2, c); break;
        case 3: gfill(x1, y1, W / 2 + r(50), 120, c); break;
        case 4: x2 = r(R); gellipse(x1, y1, x2, r(R) * 4 / 5, c); break;
        case 5: x2 = r(R) * 3 / 5; gdisk(x1, y1, x2, r(R) * 3 / 10, c); break;
        case 6: x1 = r(W); y1 = r(200); gpaint(x1, y1, c, r(N)); break;
        case 7:
            u = r(W - a); gget(u, r(200 - b), a, b, image);
            gput(x1, y1, image, r(5));
            gput(x2, y2, image, r(5));
            break;
        case 8: gcircle(x1, y1, r(R) * 9 / 10, c); break;
        case 9: u = r(W); gdot(x1, y1, gpoint(u, r(200)) + 1); break;
        }
    }
    while (gkey() < 0) gwait(10);
    return 0;
}

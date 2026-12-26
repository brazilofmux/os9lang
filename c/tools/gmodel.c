/* What gfx.asm and window.c do, dot by dot and as simply as can be, for tools/pictest.sh: lib/graph.c draws here on the Mac, and the
 * CoCo's screen must show the same. The picture goes to standard output, as a PPM file */
#include <graph.h>
#include <stdio.h>
#include <stdlib.h>
#include "gfx.h"

struct _gfx _g;
static int screen[200][640], colors[16];
static char start[] = { 0, 8, 16, 24, 32, 40, 34, 56, 7, 15, 23, 31, 39, 47, 55, 63 };

static int bitsat(unsigned char *p, long bit)           /* the dot that begins there */
{
    return p[bit >> 3] >> (8 - _g.bits - (bit & 7)) & ((1 << _g.bits) - 1);
}

static void setbits(unsigned char *p, long bit, int v)
{
    int s = 8 - _g.bits - (int)(bit & 7);

    p[bit >> 3] = (p[bit >> 3] & ~(((1 << _g.bits) - 1) << s)) | v << s;
}

static void must(int ok) { if (!ok) { fprintf(stderr, "gmodel: outside the screen, operation %d\n", _g.op); exit(1); } }
static int in(int x, int y) { return x >= 0 && y >= 0 && x < gwidth && y < 200; }

int _gfx(struct _gfx *g)
{
    int last = (1 << g->bits) - 1, c = g->c & last, x, y, k, e, s, d;
    long bit;

    switch (g->op) {
    case G_DOT: if (in(g->x, g->y)) screen[g->y][g->x] = c; break;
    case G_POINT: return in(g->x, g->y) ? screen[g->y][g->x] : -1;
    case G_FOUR:
        for (k = 0; k < 4; k++) {
            x = g->x + (k & 1 ? g->x2 : -g->x2); y = g->y + (k & 2 ? g->y2 : -g->y2);
            if (in(x, y)) screen[y][x] = c;
        }
        break;
    case G_RECT:
        must(in(g->x, g->y) && in(g->x2, g->y2) && g->x <= g->x2 && g->y <= g->y2);
        for (y = g->y; y <= g->y2; y++) for (x = g->x; x <= g->x2; x++) screen[y][x] = c;
        break;
    case G_LINE:
        for (x = g->x, y = g->y, e = g->e, k = 0; k < g->n; k++) {
            must(in(x, y));
            screen[y][x] = c;
            s = (e += g->n2) >= g->m2;
            if (s) e -= g->m2;
            if (g->how ? s : 1) x++;
            if (g->how ? 1 : s) y += g->x2 < 0 ? -1 : 1;
        }
        break;
    case G_SCAN:
        d = g->how ? 1 : -1;
        for (x = g->x; x != g->x2 + d; x += d) {
            k = bitsat(g->row + 1, (long)x * g->bits);
            if ((k == c || k == (g->c2 & last)) == g->n) break;
        }
        return x;
    case G_GET:
        for (y = g->y; y <= g->y2; y++) {
            must(in(g->x, y) && in(g->x2, y));
            if (!g->buf) { for (x = 0; x < gwidth; x++) setbits(g->row + 1, (long)x * g->bits, screen[y][x]); break; }
            for (k = 0; k < g->n; k++) g->buf[k] = 0;
            for (x = g->x; x <= g->x2; x++) setbits((unsigned char *)g->buf, (long)(x - g->x) * g->bits, screen[y][x]);
            g->buf += g->n;
        }
        break;
    case G_PUT:
        for (y = g->y; y <= g->y2; y++, g->buf += g->e) for (x = g->x; x <= g->x2; x++) {
            must(in(x, y));
            bit = 8L * ((x >> g->sh) - (g->x >> g->sh)) + (x & g->pm) * g->bits + g->n2;
            k = bitsat((unsigned char *)g->buf, bit);
            s = screen[y][x];
            screen[y][x] = g->how == GSET ? k : g->how == GXOR ? s ^ k : g->how == GAND ? s & k : g->how == GOR ? s | k : k ? k : s;
        }
        break;
    }
    return 0;
}

int gopen(int w, int n)
{
    int k;

    gwidth = w; gheight = 200; gcolors = n;
    _g.bits = n == 16 ? 4 : n == 4 ? 2 : 1;
    _g.sh = n == 16 ? 1 : n == 4 ? 2 : 3;
    _g.pm = (1 << _g.sh) - 1; _g.all = n == 16 ? 0x11 : n == 4 ? 0x55 : 0xff;
    _g.w = w; _g.h = 200; _g.bpr = w / (1 << _g.sh);
    for (k = 0; k < n; k++) colors[k] = start[n == 16 ? k : n == 2 ? 15 * k : k ? 9 + 2 * k : 0];
    return 0;
}

void gpalette(int n, int c) { colors[n] = c & 63; }

int gkey(void)                          /* the end */
{
    int x, y, c;

    printf("P6\n%d 200\n255\n", gwidth);
    for (y = 0; y < 200; y++) for (x = 0; x < gwidth; x++) {
        c = colors[screen[y][x]];
        putchar(((c >> 4 & 2) | (c >> 2 & 1)) * 85); putchar(((c >> 3 & 2) | (c >> 1 & 1)) * 85); putchar(((c >> 2 & 2) | (c & 1)) * 85);
    }
    fflush(stdout);
    exit(0);
}
void gwait(int t) { (void)t; }

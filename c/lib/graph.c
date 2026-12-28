/* Drawing: see graph.h. What is slow is in gfx.asm. Nothing here is the system's: window.c opens the screen */
#include <graph.h>
#include <stdlib.h>
#include <string.h>
#include "gfx.h"

int gwidth = 0, gheight = 0, gcolors = 0;

static int go(int op)
{
    if (!gwidth) return -1;
    _g.op = op;
    return _gfx(&_g);
}

static void color(int c)
{
    _g.c = (c & gcolors - 1) * _g.all;
}

void gdot(int x, int y, int c)
{
    color(c);
    _g.x = x; _g.y = y;
    go(G_DOT);
}

int gpoint(int x, int y)
{
    _g.x = x; _g.y = y;
    return go(G_POINT);
}

/* x1, y1 is not right of or below x2, y2 */
static void rect(int x1, int y1, int x2, int y2)
{
    if (x1 < 0) x1 = 0;
    if (y1 < 0) y1 = 0;
    if (x2 >= gwidth) x2 = gwidth - 1;
    if (y2 >= gheight) y2 = gheight - 1;
    if (x1 > x2 || y1 > y2) return;
    _g.x = x1; _g.y = y1; _g.x2 = x2; _g.y2 = y2;
    go(G_RECT);
}

void gclear(int c)
{
    color(c);
    rect(0, 0, gwidth - 1, gheight - 1);
}

#define SWAP(a, b) { int t = a; a = b; b = t; }

void gfill(int x1, int y1, int x2, int y2, int c)
{
    if (x1 > x2) SWAP(x1, x2)
    if (y1 > y2) SWAP(y1, y2)
    color(c);
    rect(x1, y1, x2, y2);
}

void gbox(int x1, int y1, int x2, int y2, int c)
{
    if (x1 > x2) SWAP(x1, x2)
    if (y1 > y2) SWAP(y1, y2)
    color(c);
    rect(x1, y1, x2, y1);
    rect(x1, y2, x2, y2);
    rect(x1, y1, x1, y2);
    rect(x2, y1, x2, y2);
}

/* the first step after which the line, that began m2 / 2 behind, is n to the side */
static int step(int n, int m2, int n2)
{
    long k = (long)n * m2 - m2 / 2;

    if (k <= 0) return 0;
    if (!n2) return 32767;
    k = (k + n2 - 1) / n2;
    return k > 32767 ? 32767 : (int)k;
}

/* The dots are those of the whole line, also when only a part of it is on the screen */
void gline(int x1, int y1, int x2, int y2, int c)
{
    int dx, dy, down = 1, from, to, k, first, last;
    long e;

    if (x1 > x2) { SWAP(x1, x2) SWAP(y1, y2) }          /* always from left to right */
    if (x2 < 0 || x1 >= gwidth || x1 < -8000 || x2 > 8000 || y1 < -8000 || y1 > 8000 || y2 < -8000 || y2 > 8000) return;
    color(c);
    dx = x2 - x1; dy = y2 - y1;
    if (!dx || !dy) {
        if (dy < 0) SWAP(y1, y2)
        rect(x1, y1, x2, y2);
        return;
    }
    if (dy < 0) { dy = -dy; down = 0; }
    first = down ? -y1 : y1 - (gheight - 1);            /* the rows that are on the screen, from y1 on */
    last = down ? gheight - 1 - y1 : y1;
    if (last < 0 || first > dy) return;
    _g.x2 = down ? _g.bpr : -_g.bpr;
    if (dx >= dy) {
        _g.how = 0; _g.n2 = 2 * dy; _g.m2 = 2 * dx;
        from = x1 < 0 ? -x1 : 0;
        to = x2 >= gwidth ? gwidth - 1 - x1 : dx;
        if (first > 0) { k = step(first, _g.m2, _g.n2); if (k > from) from = k; }
        if (last < dy) { k = step(last + 1, _g.m2, _g.n2) - 1; if (k < to) to = k; }
    } else {
        _g.how = 1; _g.n2 = 2 * dx; _g.m2 = 2 * dy;
        from = first > 0 ? first : 0;
        to = last < dy ? last : dy;
        if (x1 < 0) { k = step(-x1, _g.m2, _g.n2); if (k > from) from = k; }
        if (x2 >= gwidth) { k = step(gwidth - x1, _g.m2, _g.n2) - 1; if (k < to) to = k; }
    }
    if (from > to) return;
    k = 0;
    _g.e = _g.m2 / 2;
    if (from) {                                         /* where it is then */
        e = (long)from * _g.n2 + _g.e;
        k = (int)(e / _g.m2);
        _g.e = (int)(e % _g.m2);
    }
    if (_g.how) { dx = k; dy = from; } else { dx = from; dy = k; }
    _g.x = x1 + dx;
    _g.y = down ? y1 + dy : y1 - dy;
    _g.n = to - from + 1;
    go(G_LINE);
}

/* n * a / b, rounded */
static int scale(int n, int a, int b)
{
    return a == b ? n : (int)(((long)n * a + b / 2) / b);
}

/* An eighth of a circle with the larger radius, whose points give the others; one side is squeezed. With wide, how far
 * each row reaches goes there instead */
static void ring(int x, int y, int rx, int ry, int *wide)
{
    int r = rx > ry ? rx : ry, a = r, b = 0, e = 1 - r, k, u, v;

    _g.x = x; _g.y = y;
    while (b <= a) {
        for (k = 0; k < 2; k++) {
            u = k ? b : a; v = k ? a : b;
            u = scale(u, rx, r); v = scale(v, ry, r);
            if (wide) { if (wide[v] < u) wide[v] = u; }
            else { _g.x2 = u; _g.y2 = v; go(G_FOUR); }
        }
        b++;
        if (e < 0) e += 2 * b + 1;
        else { a--; e += 2 * (b - a) + 1; }
    }
}

static int badradii(int rx, int ry)
{
    return rx < 0 || ry < 0 || rx > 1000 || ry > 1000;
}

void gellipse(int x, int y, int rx, int ry, int c)
{
    if (badradii(rx, ry)) return;
    color(c);
    if (rx && ry) ring(x, y, rx, ry, 0);
    else rect(x - rx, y - ry, x + rx, y + ry);
}

void gdisk(int x, int y, int rx, int ry, int c)
{
    int *wide, k;

    if (badradii(rx, ry)) return;
    color(c);
    if (!rx || !ry) { rect(x - rx, y - ry, x + rx, y + ry); return; }
    wide = (int *)calloc(ry + 1, sizeof(int));
    if (!wide) return;
    ring(x, y, rx, ry, wide);
    for (k = ry; k >= 0; k--) {
        rect(x - wide[k], y - k, x + wide[k], y - k);
        if (k) rect(x - wide[k], y + k, x + wide[k], y + k);
    }
    free(wide);
}

/* the screen shows 320 or 640 dots in the width that is 4/3 of the height */
void gcircle(int x, int y, int r, int c)
{
    gellipse(x, y, r, scale(r, 5, gwidth == 640 ? 12 : 6), c);
}

/* ------------------------------------------------------------------- filling */
#define SPANS 200

/* in the row that was read: from x to limit the first dot that is a wall (or is not) */
static int scan(int x, int limit, int wall)
{
    if (limit >= x) _g.how = 1; else _g.how = 0;
    _g.x = x; _g.x2 = limit; _g.n = wall;
    return go(G_SCAN);
}

static void readrow(int y)
{
    _g.x = 0; _g.x2 = gwidth - 1; _g.y = _g.y2 = y;
    _g.buf = 0;
    go(G_GET);
}

/* where dot x of the row that was read is open, from *x1 to *x2: drawn */
static void span(int x, int y, int *x1, int *x2)
{
    *x1 = x ? scan(x, 0, 1) + 1 : 0;            /* (scan(0, 0) would go forward) */
    *x2 = scan(x, gwidth - 1, 1) - 1;
    rect(*x1, y, *x2, y);
}

struct span { int x1, x2, y, by; };             /* below or above (by) one that was drawn from x1 to x2, in row y */
static struct span *list;
static int nlist, full;

static void later(int x1, int x2, int y, int by)
{
    struct span *s = list + nlist;

    if (x1 > x2 || y < 0 || y >= gheight) return;
    if (nlist == SPANS) { full = -1; return; }
    nlist++;
    s->x1 = x1; s->x2 = x2; s->y = y; s->by = by;
}

/* What is found is drawn at once, so it is a wall from then on; what is next to it waits in the list. In the row that
 * it was found from only what lies further out is new */
int gpaint(int x, int y, int c, int border)
{
    struct span s;
    int x1, x2;

    if (x < 0 || y < 0 || x >= gwidth || y >= gheight) return 0;
    list = (struct span *)malloc(SPANS * sizeof(struct span));
    if (!list) return -1;
    nlist = full = 0;
    color(border); _g.c2 = _g.c;
    color(c);
    readrow(y);
    if (scan(x, x, 0) == x) {
        span(x, y, &x1, &x2);
        later(x1, x2, y - 1, -1);
        later(x1, x2, y + 1, 1);
    }
    while (nlist) {
        s = list[--nlist];
        readrow(s.y);
        for (x = s.x1; x <= s.x2 && (x = scan(x, s.x2, 0)) <= s.x2; x = x2 + 2) {
            span(x, s.y, &x1, &x2);
            later(x1, s.x1 - 2, s.y - s.by, -s.by);
            later(s.x2 + 2, x2, s.y - s.by, -s.by);
            later(x1, x2, s.y + s.by, s.by);
        }
    }
    free(list);
    return full;
}

/* ------------------------------------------------------------------- images */
/* width, height, bytes in a row; the rows */
struct image { int w, h, n; char bytes[1]; };

static int rowsize(int w) { return (w + _g.pm) >> _g.sh; }

unsigned gsize(int width, int height)
{
    if (!gwidth || width < 1 || height < 1 || width > gwidth || height > gheight) return 0;
    return sizeof(struct image) + (unsigned)rowsize(width) * height;
}

void gget(int x, int y, int width, int height, void *image)
{
    struct image *i = (struct image *)image;

    if (x < 0 || y < 0 || !gsize(width, height) || x + width > gwidth || y + height > gheight) return;
    i->w = width; i->h = height; i->n = rowsize(width);
    _g.x = x; _g.y = y; _g.x2 = x + width - 1; _g.y2 = y + height - 1;
    _g.buf = i->bytes;
    _g.n = i->n;
    _g.n2 = (x & _g.pm) * _g.bits;
    _g.c2 = (1 << (-width & _g.pm) * _g.bits) - 1;
    go(G_GET);
}

void gput(int x, int y, const void *image, int how)
{
    const struct image *i = (const struct image *)image;
    int x2, y2, skip, sx = 0, sy = 0;

    if (x < -8000 || x > 8000 || y < -8000 || y > 8000) return;
    x2 = x + i->w - 1; y2 = y + i->h - 1;
    if (x < 0) { sx = -x; x = 0; }
    if (y < 0) { sy = -y; y = 0; }
    if (x2 >= gwidth) x2 = gwidth - 1;
    if (y2 >= gheight) y2 = gheight - 1;
    if (x > x2 || y > y2) return;
    skip = sx - (x & _g.pm);                    /* the image's dot that is first in the first byte; below 0: there is none */
    _g.buf = (char *)i->bytes + sy * i->n + (skip >> _g.sh);
    _g.n2 = (skip & _g.pm) * _g.bits;
    _g.e = i->n;
    _g.n = (x2 >> _g.sh) - (x >> _g.sh) + 1;
    _g.x = x; _g.y = y; _g.x2 = x2; _g.y2 = y2;
    _g.how = how;
    go(G_PUT);
}

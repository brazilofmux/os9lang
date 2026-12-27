/* Pictures and sound: C's graph.h and sound.h, with the same names */
#include "lisp.h"
#include <graph.h>
#include <sound.h>

enum { D_OPEN, D_CLOSE, D_CLEAR, D_DOT, D_POINT, D_LINE, D_BOX, D_FILL, D_ELLIPSE, D_DISK, D_CIRCLE, D_PAINT, D_GET, D_PUT, D_PALETTE,
    D_MOVE, D_COLOR, D_KEY, D_WAIT, D_SOUND, D_PLAY };
/* what the arguments of each are: x a coordinate, r a radius, c a colour, s anything that is looked at here */
static char *kinds[] = { "ss", "", "c", "xxc", "xx", "xxxxc", "xxxxc", "xxxxc", "xxrrc", "xxrrc", "xxrc", "xxcc", "xxss", "xxss", "csss",
    "ss", "cc", "", "s", "ss", "s" };
#define IMAGE (CODES - 1)                      /* the largest: what the room for codes has, and it is free while a program runs */

static int between(val v, int least, int most)
{
    int k;

    if (!integral(v)) error(E_INTEGER, v);
    k = ISNUM(v) ? INT(v) : -32767;
    if (!ISNUM(v) && TYPE(v) == T_LONG && longof(v) > 0 && longof(v) <= 10000) k = (int)longof(v);
    if (k < least || k > most) error(E_DOTS, v);
    return k;
}

static int text1of(val v)               /* a string, into the room for codes, with a 0 */
{
    int n;

    if (!ISTYPE(v, T_STR)) error(E_STRING, v);
    n = INT(fetch(v, O_MORE));
    if (n > IMAGE) error(E_DOTS, v);
    getbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), code, n);
    code[n] = 0;
    return n;
}

/* are the k bytes in code a piece of a picture, with as many colours as this one? It begins with its width, its height, and the bytes of a row */
static int isimage(unsigned k)
{
    int *i = (int *)code;
    unsigned one;

    if (k < 3 * sizeof(int) || !(one = gsize(i[0], 1)) || gsize(i[0], i[1]) != k) return 0;
    return i[2] == gsize(i[0], 2) - one;
}

val p_draw(int n)
{
    static int first = -1;
    int a[5], k, op;
    char *s;
    val v;

    if (first < 0) for (first = 0; prims[first].f != p_draw; first++) ;
    op = g.place - first;
    s = kinds[op];
    if (op > D_CLOSE && op < D_KEY && !gwidth) error(E_DRAW, UNBOUND);
    for (k = 0; k < n; k++) switch (s[k]) {
        case 'x': a[k] = between(ARG(k), -8000, 8000); break;
        case 'r': a[k] = between(ARG(k), 0, 1000); break;
        case 'c': a[k] = between(ARG(k), 0, gcolors - 1); break;
    }
    if (op < D_CLEAR || op >= D_MOVE) shown();          /* what was written before comes first */
    switch (op) {
    case D_OPEN:
        a[0] = between(ARG(0), 320, 640); a[1] = between(ARG(1), 2, 16);
        if (a[0] == 320 ? a[1] != 16 && a[1] != 4 : a[0] != 640 || (a[1] != 4 && a[1] != 2)) error(E_DOTS, ARG(1));
        return TRUTH(gopen(a[0], a[1]) >= 0);
    case D_CLOSE: gclose(); break;
    case D_CLEAR: gclear(a[0]); break;
    case D_DOT: gdot(a[0], a[1], a[2]); break;
    case D_POINT: k = gpoint(a[0], a[1]); return k < 0 ? NIL : NUM(k);
    case D_LINE: gline(a[0], a[1], a[2], a[3], a[4]); break;
    case D_BOX: gbox(a[0], a[1], a[2], a[3], a[4]); break;
    case D_FILL: gfill(a[0], a[1], a[2], a[3], a[4]); break;
    case D_ELLIPSE: gellipse(a[0], a[1], a[2], a[3], a[4]); break;
    case D_DISK: gdisk(a[0], a[1], a[2], a[3], a[4]); break;
    case D_CIRCLE: gcircle(a[0], a[1], a[2], a[3]); break;
    case D_PAINT:                       /* it wants 1,600 bytes from malloc: the room for codes, or C's stack would be smaller from then on */
        free(code);
        k = gpaint(a[0], a[1], a[2], a[3]);
        code = room(CODES);
        return TRUTH(k >= 0);
    case D_GET:                         /* x y width height: a string with that piece of the picture */
        a[2] = between(ARG(2), 1, gwidth - between(ARG(0), 0, gwidth - 1));
        a[3] = between(ARG(3), 1, gheight - between(ARG(1), 0, gheight - 1));
        if ((long)a[2] * a[3] > 8L * IMAGE || (k = gsize(a[2], a[3])) > IMAGE) error(E_TOOLARGE, ARG(3));
        gget(a[0], a[1], a[2], a[3], code);
        v = bigobject(T_STR, 0, NUM(k), k);
        putbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), code, k);
        return v;
    case D_PUT:                         /* x y piece [how] */
        k = text1of(ARG(2));
        a[3] = n > 3 ? between(ARG(3), GSET, GOVER) : GSET;
        if (!isimage(k)) error(E_IMAGE, ARG(2));
        gput(a[0], a[1], code, a[3]);
        break;
    case D_PALETTE: gpalette(a[0], GRGB(between(ARG(1), 0, 3), between(ARG(2), 0, 3), between(ARG(3), 0, 3))); break;
    case D_MOVE: gmove(between(ARG(0), 0, gwidth / 8 - 1), between(ARG(1), 0, 24)); break;
    case D_COLOR: gcolor(a[0], a[1]); break;
    case D_KEY: k = gkey(); return k < 0 ? NIL : CHARACTER(k);
    case D_WAIT: gwait(between(ARG(0), 0, 8000)); break;
    case D_SOUND:
        k = between(ARG(0), 0, 10000);
        if (k && k < 20) error(E_DOTS, ARG(0));
        sound(k, between(ARG(1), 0, 10000));
        break;
    case D_PLAY: text1of(ARG(0)); return TRUTH(play((char *)code) >= 0);
    }
    return NIL;
}

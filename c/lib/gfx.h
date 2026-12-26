/* what graph.c, window.c and sound.c tell gfx.asm, which has these places, too. ints of 16 bits */
struct _gfx {
    int op;
    int x, y, x2, y2;
    int c, c2;
    int e, m2, n2, n;
    char *buf;
    int how;
    int w, h, bpr, sh, pm;              /* the screen */
    int soff, sblk;
    int spare;
    unsigned long ln, lh;
    unsigned char row[164];
    /* the rest is only for C */
    int bits;                           /* of a dot */
    int all;                            /* a colour in all dots of a byte is it times this */
    int path;
};
enum { G_DOT, G_POINT, G_RECT, G_LINE, G_SCAN, G_GET, G_PUT, G_CALIB, G_FOUR, G_TONE };
extern struct _gfx _g;
int _gfx(struct _gfx *g);

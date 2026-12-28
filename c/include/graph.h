/* Graphics on a window of NitrOS-9's: c89 prog.c. The upper left dot is 0, 0. What is outside the screen is not drawn;
 * coordinates may be from -8000 to 8000. A colour is a number from 0 to gcolors - 1 */
#ifndef _GRAPH_H
#define _GRAPH_H

/* The screen: 320 wide with 16 or 4 colours, 640 with 4 or 2; always 200 high. -1 if it cannot be had. What printf writes
 * and scanf reads is there, too, in letters of 8 by 8 dots. The end of the program closes it */
int gopen(int width, int colors);
void gclose(void);
extern int gwidth, gheight, gcolors;

void gclear(int c);
void gdot(int x, int y, int c);
int gpoint(int x, int y);                       /* the colour there, or -1 */
void gline(int x1, int y1, int x2, int y2, int c);
void gbox(int x1, int y1, int x2, int y2, int c);
void gfill(int x1, int y1, int x2, int y2, int c);              /* a filled box */
void gellipse(int x, int y, int rx, int ry, int c);             /* radii: at most 1000 */
void gdisk(int x, int y, int rx, int ry, int c);                /* a filled ellipse */
void gcircle(int x, int y, int r, int c);       /* one that looks round: r as rx */
int gpaint(int x, int y, int c, int border);    /* fills up to the border's colour; -1: too complicated */

/* Images: gget takes one from the screen (all of it must be there), into gsize bytes; gput puts it, its upper left
 * corner at x, y */
unsigned gsize(int width, int height);
void gget(int x, int y, int width, int height, void *image);
void gput(int x, int y, const void *image, int how);
#define GSET 0
#define GXOR 1
#define GAND 2
#define GOR 3
#define GOVER 4                                 /* but for dots of colour 0 */

/* colour n becomes red, green and blue, 0 to 3 each */
void gpalette(int n, int color);
#define GRGB(r, g, b) (((r) & 2) << 4 | ((g) & 2) << 3 | ((b) & 2) << 2 | ((r) & 1) << 2 | ((g) & 1) << 1 | ((b) & 1))

/* where the next letter goes: column, row, from 0; and the letters' colours */
void gmove(int column, int row);
void gcolor(int letters, int ground);

int gkey(void);                                 /* a key that was hit, or -1; it does not wait */
void gwait(int ticks);                          /* sleep, in sixtieths of a second */
#endif

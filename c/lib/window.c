/* The screen that graph.c draws on: a window of NitrOS-9's, and what is typed and written there */
#include <graph.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <os9.h>
#include "gfx.h"

int _spare(void);

static struct mode { int w; char colors, type, sh, bits; unsigned char all, bpr, chars; } modes[] = {
    { 320, 16, 8, 1, 4, 0x11, 160, 40 }, { 320, 4, 6, 2, 2, 0x55, 80, 40 },
    { 640, 4, 7, 2, 2, 0x55, 160, 80 }, { 640, 2, 5, 3, 1, 0xff, 80, 80 }
};
/* the colours that it begins with: those of a PC. With 4: 0, 11, 13, 15; with 2: 0, 15 */
static char palette[] = { 0, 8, 16, 24, 32, 40, 34, 56, 7, 15, 23, 31, 39, 47, 55, 63 };
static char saved[2];                           /* what our standard paths were, + 1 */
static char registered = 0;
/* for crun: a picture covers the terminal that errors go to, so show that first. (../engine/defs.asm says where) */
#define PICT (*(char *)0xca)

static int terminal(int path)
{
    struct registers r;
    char s[32];

    r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (unsigned)s;
    return _os9(I_GETSTT, &r) >= 0 && !s[0];
}

static void put(int path, char *s, int n)
{
    struct registers r;

    r.rg_a = path; r.rg_x = (unsigned)s; r.rg_y = n;
    _os9(I_WRITE, &r);
}

/* 1B and up to 4 more */
static void escape(int n, int a, int b, int c, int d)
{
    char s[5];

    s[0] = 0x1b; s[1] = a; s[2] = b; s[3] = c; s[4] = d;
    put(_g.path, s, n);
}

static int dup1(int path)
{
    struct registers r;

    r.rg_a = path;
    return _os9(I_DUP, &r) < 0 ? -1 : r.rg_a;
}

static void close1(int path)
{
    struct registers r;

    r.rg_a = path;
    _os9(I_CLOSE, &r);
}

/* the letters of 8 by 8 dots; if they are not in memory yet, the system's file loads them */
static void font(void)
{
    struct registers r;
    char s[5], *buf;
    FILE *f;
    int n;

    s[0] = 0x1b; s[1] = 0x3a; s[2] = (char)200; s[3] = 1;
    r.rg_a = _g.path; r.rg_x = (unsigned)s; r.rg_y = 4;
    if (_os9(I_WRITE, &r) >= 0) return;
    f = fopen("/dd/sys/stdfonts", "r");
    if (!f) return;
    buf = malloc(256);
    if (buf) while ((n = fread(buf, 1, 256, f)) > 0) put(_g.path, buf, n);
    free(buf);
    fclose(f);
    put(_g.path, s, 4);
}

int gopen(int width, int colors)
{
    struct registers r;
    struct mode *m;
    char s[32];
    int k;

    gclose();
    for (m = modes; m < modes + 4 && (m->w != width || m->colors != colors); m++) ;
    if (m == modes + 4 || !_spare()) return -1;
    r.rg_a = 3; r.rg_x = (unsigned)"/w\n";
    if (_os9(I_OPEN, &r) < 0) return -1;
    _g.path = r.rg_a;
    s[0] = 0x1b; s[1] = 0x20; s[2] = m->type; s[3] = s[4] = 0; s[5] = m->chars; s[6] = 25;
    s[7] = colors - 1; s[8] = s[9] = 0;
    r.rg_a = _g.path; r.rg_x = (unsigned)s; r.rg_y = 10;
    k = _os9(I_WRITE, &r);
    r.rg_a = _g.path; r.rg_b = 0x8f;            /* SS.ScInf: where is it? */
    if (k < 0 || _os9(I_GETSTT, &r) < 0) { close1(_g.path); return -1; }
    _g.sblk = r.rg_b; _g.soff = r.rg_x;
    _g.w = width; _g.h = 200; _g.bpr = m->bpr; _g.sh = m->sh; _g.pm = (1 << m->sh) - 1;
    _g.bits = m->bits; _g.all = m->all;
    escape(2, 0x21, 0, 0, 0);                   /* shown */
    put(_g.path, "\005\040", 2);                /* no cursor */
    font();
    for (k = 0; k < colors; k++)
        gpalette(k, palette[colors == 16 ? k : colors == 2 ? k * 15 : k ? 9 + 2 * k : 0]);
    fflush(stdout);
    for (k = 0; k < 2; k++) {
        saved[k] = 0;
        if (!terminal(k)) continue;
        saved[k] = dup1(k) + 1;
        if (!saved[k]) continue;
        close1(k);
        dup1(_g.path);                          /* (the lowest that is free) */
    }
    PICT = terminal(2);
    gwidth = width; gheight = 200; gcolors = colors;
    if (!registered) { registered = 1; atexit(gclose); }
    return 0;
}

void gclose(void)
{
    int k;

    if (!gwidth) return;
    fflush(stdout);
    k = PICT ? 3 : saved[1] ? saved[1] : saved[0];
    if (k) put(k - 1, "\033\041", 2);          /* that window is shown */
    PICT = 0;
    for (k = 0; k < 2; k++) if (saved[k]) {
        close1(k);
        dup1(saved[k] - 1);
        close1(saved[k] - 1);
    }
    escape(2, 0x24, 0, 0, 0);
    close1(_g.path);
    gwidth = gheight = gcolors = 0;
}

void gpalette(int n, int color)
{
    escape(4, 0x31, n, color & 63, 0);
}

void gmove(int column, int row)
{
    char s[3];

    fflush(stdout);
    s[0] = 2; s[1] = column + 32; s[2] = row + 32;
    put(_g.path, s, 3);
}

void gcolor(int letters, int ground)
{
    fflush(stdout);
    escape(3, 0x32, letters, 0, 0);
    escape(3, 0x33, ground, 0, 0);
}

int gkey(void)
{
    struct registers r;
    char opt[32], c, echo;
    int path = gwidth ? _g.path : 0, k;

    fflush(stdout);
    r.rg_a = path; r.rg_b = SS_READY;
    if (_os9(I_GETSTT, &r) < 0) return -1;
    r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (unsigned)opt;
    _os9(I_GETSTT, &r);
    echo = opt[4]; opt[4] = 0;                  /* it is not shown */
    r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (unsigned)opt;
    _os9(I_SETSTT, &r);
    r.rg_a = path; r.rg_x = (unsigned)&c; r.rg_y = 1;
    k = _os9(I_READ, &r);
    opt[4] = echo;
    r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (unsigned)opt;
    _os9(I_SETSTT, &r);
    return k < 0 ? -1 : c & 255;
}

void gwait(int ticks)
{
    struct registers r;

    if (ticks < 1) return;
    r.rg_x = ticks;
    _os9(F_SLEEP, &r);
}

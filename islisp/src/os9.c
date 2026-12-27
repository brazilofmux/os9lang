/* What NitrOS-9 has to do: blocks of memory, Break */
#include "lisp.h"
#include <os9.h>
#define F_ALLRAM 0x39
#define F_DELRAM 0x51

static byte ours[130];
static int n = 0;

int newblock(void)
{
    struct registers r;

    if (n == 130) return 0;
    r.rg_b = 1;
    if (_os9(F_ALLRAM, &r) < 0 || r.rg_a) return 0;
    return ours[n++] = r.rg_b;
}

void freeblocks(void)
{
    struct registers r;

    while (n) { r.rg_b = 1; r.rg_x = ours[--n]; _os9(F_DELRAM, &r); }
}

/* a signal: inc g.stop; rti */
static byte signal[4] = { 0x7c, 0, 0, 0x3b };

void initmachine(void)
{
    struct registers r;
    char *p = room(512);

    memset((char *)&g, 0, sizeof g);
    if (!lm(L_INIT)) { fprintf(stderr, "islisp: this NitrOS-9 is not known to us\n"); exit(1); }
    atexit(freeblocks);
    p = (char *)(((unsigned)p + 255) & 0xff00u);
    memset(p, 0, 256);
    g.tpg = (unsigned)p >> 8;
    signal[2] = (unsigned)&g.stop & 255;
    r.rg_x = (unsigned)signal; r.rg_u = 0;
    _os9(F_ICPT, &r);
}

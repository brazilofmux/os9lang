/* Blocks of memory outside of the program's 64K. far.asm does the copying */
#include <far.h>
#include <stdlib.h>
#include <os9.h>
#include "gfx.h"
#define BLOCKS 200
#define F_ALLRAM 0x39
#define F_DELRAM 0x51

int _spare(void);
int _far(int put, int block, unsigned at, char *p, int n, int spare);

static unsigned char ours[BLOCKS];
static int n = 0;

static void give(int block)
{
    struct registers r;

    r.rg_b = 1; r.rg_x = block;
    _os9(F_DELRAM, &r);
}

static void all(void) { while (n) give(ours[--n]); }

int faralloc(void)
{
    static char begun = 0;
    struct registers r;

    if (n == BLOCKS || !_spare()) return 0;
    if (!begun) { if (atexit(all)) return 0; begun = 1; }
    r.rg_b = 1;
    if (_os9(F_ALLRAM, &r) < 0 || r.rg_a) return 0;
    return ours[n++] = r.rg_b;
}

void farfree(int block)
{
    int k;

    for (k = 0; k < n; k++) if (ours[k] == block) { ours[k] = ours[--n]; give(block); return; }
}

void farget(int block, unsigned at, void *to, int n) { if (_far(0, block, at, to, n, _g.spare)) abort(); }
void farput(int block, unsigned at, const void *from, int n) { if (_far(1, block, at, (char *)from, n, _g.spare)) abort(); }

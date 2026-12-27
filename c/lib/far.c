/* Blocks of memory outside of the program's 64K. far.asm does the copying */
#include <far.h>
#include <stdlib.h>
#include <os9.h>
#include "gfx.h"

int _spare(void);
int _far(int put, int block, unsigned at, char *p, int n, int spare);

int faralloc(void) { return _spare() ? _block() : 0; }
void farfree(int block) { _giveback(block); }
void farget(int block, unsigned at, void *to, int n) { if (_far(0, block, at, to, n, _g.spare)) abort(); }
void farput(int block, unsigned at, const void *from, int n) { if (_far(1, block, at, (char *)from, n, _g.spare)) abort(); }

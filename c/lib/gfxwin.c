/* what gfx.asm works with */
#include <os9.h>
#include "gfx.h"

struct _gfx _g;

/* gfx.asm needs a window with a page of the program that it is not in itself. If there is only one, we map the first
 * page again. 0: that is not possible. (The addresses are those of ../../engine/defs.asm) */
int _spare(void)
{
    struct registers r;

    if (*(char *)0x16 > 1 || _g.spare) return 1;
    r.rg_x = *(unsigned *)0x13; r.rg_b = 1;
    if (_os9(0x4f, &r) < 0) return 0;           /* F$MapBlk */
    _g.spare = r.rg_u >> 8;
    return r.rg_u < 0xe000u;
}

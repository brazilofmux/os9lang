/* Blocks of 8K outside of the program's 64K. Their numbers go to 255, with 2M of memory */
#include <os9.h>
#include <stdlib.h>
#define F_ALLRAM 0x39
#define F_DELRAM 0x51

static unsigned char ours[32];          /* a bit for each */

void _giveback(int block)
{
    struct registers r;
    int bit = 1 << (block & 7);

    if (block & 0xff00 || !(ours[block >> 3] & bit)) return;
    ours[block >> 3] &= ~bit;
    r.rg_b = 1; r.rg_x = block;
    _os9(F_DELRAM, &r);
}

static void all(void) { int k; for (k = 0; k < 256; k++) _giveback(k); }

int _block(void)
{
    static char begun = 0;
    struct registers r;

    if (!begun) { if (atexit(all)) return 0; begun = 1; }
    r.rg_b = 1;
    if (_os9(F_ALLRAM, &r) < 0) return 0;
    if (r.rg_a) { r.rg_x = r.rg_a << 8 | r.rg_b; r.rg_b = 1; _os9(F_DELRAM, &r); return 0; }
    ours[r.rg_b >> 3] |= 1 << (r.rg_b & 7);
    return r.rg_b;
}

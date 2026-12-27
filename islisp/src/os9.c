/* What NitrOS-9 has to do */
#include "lisp.h"
#include <os9.h>

int textof(int n, char *to) { return n < TX_PRIM ? text1(n, to) : text2(n - TX_PRIM, to); }

FILE *beside(char *name)
{
    static FILE f;
    struct registers r;

    r.rg_a = 5; r.rg_x = (unsigned)name;
    if (_os9(I_OPEN, &r) < 0) return fopen(name, "r");
    f._path = r.rg_a; f._flag = _READ; f._n = 0;
    f._buf = (char *)code; f._size = 1793;      /* (the room for codes: nothing is compiled now; whole sectors) */
    return &f;
}

int ready(FILE *f) { return f->_flag & _IN && f->_n || _ready(f->_path); }
int terminal(void) { return (stdin->_flag & stdout->_flag & _LINE) != 0; }

/* the time is in the first block of memory, at $28; with a clock that counts down */
void clocks(byte *t)
{
    byte b[8];

    do { getbig(0, 0x28, t, 8); getbig(0, 0x28, b, 8); } while (b[5] != t[5]);
    t[6] = t[7] && t[6] <= t[7] ? (t[7] - t[6]) * 60 / t[7] : 0;
}

void initmachine(void)
{
    char *p = room(512);

    memset((char *)&g, 0, sizeof g);
    if (!lm(L_INIT)) { fprintf(stderr, "islisp: this NitrOS-9 is not known to us\n"); exit(1); }
    p = (char *)(((unsigned)p + 255) & 0xff00u);
    memset(p, 0, 256);
    g.tpg = (unsigned)p >> 8;
    _catch((char *)&g.stop);
}

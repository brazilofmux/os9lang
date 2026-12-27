/* os9.h, far.h and clock() */
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <far.h>
#include <os9.h>
char broken = 0;
static void raise1(int n)               /* a signal to ourselves */
{
    struct registers r;

    _os9(F_ID, &r); r.rg_b = n; _os9(F_SEND, &r);
}
int main(void)
{
    clock_t a, b;
    int k, bl[4], bad = 0, good = 0;
    unsigned char t[6];

    _catch(&broken);
    raise1(3); raise1(2);
    printf("%d\n", broken);
    a = clock();                        /* (the clock may be put right once: then a step is wrong) */
    for (k = 0; k < 20; k++) { _sleep(10); b = clock(); if (b - a >= 9 && b - a <= 25) good++; if (b < a) good = 0; a = b; }
    printf("%d\n", good >= 18);
    _now(t); printf("%d\n", t[1] >= 1 && t[1] <= 12 && t[2] >= 1 && t[2] <= 31 && t[3] < 24 && t[4] < 60 && t[5] < 60);
    for (k = 0; k < 4; k++) if (!(bl[k] = _block())) bad++;
    for (k = 0; k < 4; k++) farput(bl[k], 8190, &bl[k], 2);
    for (k = 0; k < 4; k++) { int v; farget(bl[k], 8190, &v, 2); if (v != bl[k]) bad++; _giveback(v); }
    printf("%d %d\n", bad, _terminal(1));
    return 0;
}

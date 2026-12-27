/* Sets: 32 bytes, element k is bit k mod 8 of byte k div 8; the rest is in setops.asm. And strings, compared; and pack */
#include "rt.h"

static const uchar bit[] = { 1, 2, 4, 8, 16, 32, 64, 128 };

void p7_seterr(void) { _fail(E_SET); }

/* a..b into s */
void p7_srng(uchar *s, int b, int a)
{
    if (a > b) return;
    if (a < 0 || b > 255) _fail(E_SET);
    while (a <= b)
        if ((a & 7) == 0 && b - a >= 7) { s[a >> 3] = 255; a += 8; }
        else { s[a >> 3] |= bit[a & 7]; a++; }
}

int p7_seq(int *y, int *x) { int k = 16; do if (*x++ != *y++) return 0; while (--k); return 1; }
/* is x in y? */
int p7_sle(int *y, int *x) { int k = 16; do if (*x++ & ~*y++) return 0; while (--k); return 1; }

int p7_scmp(int n, char *b, char *a)
{
    n = memcmp(a, b, n);
    return n < 0 ? -1 : n > 0;
}

void p7_movv(int n, char *from, char *to) { memcpy(to, from, n); }

/* n elements, of size a there and b here: words to bytes, or the other way, or the same */
void p7_pack(int b, int a, int n, char *to, char *from)
{
    if (a == b) { for (; n; n--) { memcpy(to, from, a); to += a; from += a; } }
    else if (a == 1) for (; n; n--) { *(int *)to = *(uchar *)from++; to += 2; }
    else for (; n; n--) { *to++ = *(int *)from; from += 2; }
}

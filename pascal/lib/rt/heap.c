/* new and dispose */
#include "rt.h"

void *p7_new(int n)
{
    void *p = malloc(n ? n : 1);

    if (!p) _fail(E_MEMORY);
    return p;
}

/* the same for a type with files in it: they begin as 0 */
void *p7_newz(int n) { return memset(p7_new(n), 0, n); }

void p7_disp(void *p)
{
    if (!p) _fail(E_NODISPOSE);
    free(p);
}

void p7_dspf(int n, char *p)
{
    if (!p) _fail(E_NODISPOSE);
    p7_closerng(p, p + n);
    free(p);
}

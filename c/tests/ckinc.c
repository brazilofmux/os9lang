static int before(int k) { return k + 1; }
#include "ckinc.h"
int main(void)
{
    char *p = 0;

    if (before(1) != 2) return 1;
    return fetch(p);
}

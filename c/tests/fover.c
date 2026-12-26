#include <stdio.h>
float f = 1e30f;
int main(void)
{
    double d = 1e200;
    printf("%g %g\n", f * 10, d * 1e100);
    fflush(stdout);
    f = d;
    return 0;
}

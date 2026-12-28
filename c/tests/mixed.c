/* division of longs between floating-point routines, so that whatever each of them keeps is not in the other's way */
#include <stdio.h>
#include <math.h>
long a = 1000000L, b = 7;
unsigned long u = 4000000000ul;
double d = 2.0; float f = 0.5;
int main(void)
{
    int i;
    printf("%ld %ld\n", a / b, a % b);
    d = d + f;
    printf("%ld %lu\n", -a / b, u / 10);
    printf("%.3f\n", d);
    for (i = 0; i < 3; i++) {
        d = d * 1.5 + (double)(a / (i + 3));
        a = a - (long)d % 1000;
        printf("%ld %.2f %.6f\n", a, d, sqrt(d));
    }
    printf("%ld %ld\n", a / b, a % b);
    return 0;
}

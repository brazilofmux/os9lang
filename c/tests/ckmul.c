#include <stdio.h>
int id(int x) { return x; }
int main(void)
{
    int a = 32767, c[10], r = 0;

    c[3] = 32767;
    puts("before");
    r = id(256) * id(128);
    printf("not reached %d\n", r);
    return 0;
}

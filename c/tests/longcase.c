/* switch with a long */
#include <stdio.h>
static int f(long v)
{
    switch (v) {
    case 0: return 1;
    case -1: return 2;
    case 65536: return 3;
    case 65537: return 4;
    case 0x7fffffff: return 5;
    case -2147483647L - 1: return 6;
    case 100000: case 100001: return 7;
    case 34464: return 8;                       /* the low half of 100000 */
    default: return 9;
    }
}
static int u(unsigned long v)
{
    int r = 0;

    switch (v) {
    case 4000000000UL: r += 1;                  /* goes on */
    case 3: r += 2; break;
    case 0xffff0000: r += 4; break;
    case 0xffff: r += 8;
    }
    return r;
}
static int inner(long a, int b, long c)
{
    switch (a) {
    case 70000:
        switch (b) {
        case 1: switch (c) { case 70000: return 11; case 1: return 12; } return 13;
        case 4464: return 14;
        default: break;
        }
        return 15;
    case 4464: return 16;
    }
    switch (b) { case 70000: return 17; }       /* an int: this is 4464 */
    return 18;
}
static int only(long v) { switch (v) default: return 5; return 6; }
static int none(long v) { switch (v + 1) { } return v == 7; }
static long mixed(char c, long *p)
{
    long n = 0;
    int k;

    for (k = 0; k < 6; k++) switch (*p++ * c) {
    case 200000: n += 1; continue;
    case -200000: n += 10; break;
    case 2: { int z = k; n += z * 100; }
    }
    return n;
}
int main(void)
{
    static long t[] = { 0, -1, 65536, 65537, 0x7fffffff, -2147483647L - 1, 100000, 100001, 34464, 1, 65535, -65536, 131072, 100002 };
    static long w[] = { 100000, -100000, 1, 1, 65536, 100000 };
    int k;

    for (k = 0; k < 14; k++) printf("%d ", f(t[k]));
    printf("\n%d %d %d %d %d %d\n", u(4000000000UL), u(3), u(0xffff0000), u(0xffff), u(0), u(0xffffffff));
    printf("%d %d %d %d %d %d %d %d\n", inner(70000, 1, 70000), inner(70000, 1, 1), inner(70000, 1, 65537), inner(70000, 4464, 0), inner(70000, 2, 0),
        inner(4464, 0, 0), inner(1, 4464, 0), inner(1, 1, 0));
    printf("%d %d %d %ld\n", only(3), only(300000), none(7), mixed(2, w));
    return 0;
}

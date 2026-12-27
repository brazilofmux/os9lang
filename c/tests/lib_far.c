/* memory outside of the 64K */
#include <stdio.h>
#include <string.h>
#include <far.h>
#define N 12
char a[700], b[700];
int main(void)
{
    int bl[N], k, i, bad = 0;
    unsigned at;

    for (k = 0; k < N; k++) if (!(bl[k] = faralloc())) { printf("no block %d\n", k); return 1; }
    for (k = 0; k < N; k++) for (at = 0; at < 8192; at += 512) {
        for (i = 0; i < 512; i++) a[i] = k * 7 + (at >> 9) * 3 + i;
        farput(bl[k], at, a, 512);
    }
    for (k = N - 1; k >= 0; k--) for (at = 0; at < 8192; at += 512) {
        for (i = 0; i < 512; i++) a[i] = k * 7 + (at >> 9) * 3 + i;
        farget(bl[k], at, b, 512);
        if (memcmp(a, b, 512)) bad++;
    }
    printf("%d wrong\n", bad);
    memset(b, '.', 700);
    farput(bl[3], 1000, "Hello, far away", 16);
    farget(bl[3], 1007, b + 1, 1); farget(bl[3], 1000, b + 3, 6); farget(bl[3], 8191, b + 20, 1); farget(bl[3], 0, b + 30, 0);
    b[12] = 0;
    printf("%s %d\n", b, b[20] == (char)(3 * 7 + 15 * 3 + 511));
    farfree(bl[5]);
    k = bl[5]; bl[5] = faralloc();
    printf("%d\n", bl[5] != 0);
    farput(bl[5], 8000, b, 192); farget(bl[5], 8000, a, 192);
    printf("%d\n", memcmp(a, b, 192));
    return 0;
}

/* an array with more than 32767 bytes; 257 cases; %Lf; setvbuf with an odd size */
#include <stdio.h>
#include <string.h>
#define F(x) case x: case x + 1: case x + 2: case x + 3:
#define G(x) F(x) F(x + 4) F(x + 8) F(x + 12)
#define H(x) G(x) G(x + 16) G(x + 32) G(x + 48)
char big[33000];

static int sort(int n)
{
    switch (n) {
    H(0) H(64) H(128) H(192) return 1;
    case 256: return 2;
    }
    return 3;
}

int main(void)
{
    unsigned k;
    long sum = 0;
    char *p = big, line[20];
    long double d = 0;
    FILE *f;
    static char buf[257];

    for (k = 0; k < sizeof big; k++) big[k] = k & 1;
    big[32999] = 7;
    for (k = 0; k < sizeof big; k++) sum += *p++;
    printf("%u %ld %u\n", (unsigned)sizeof big, sum, (unsigned)(&big[32999] - big));
    printf("%d %d %d %d\n", sort(0), sort(255), sort(256), sort(-1));
    k = sscanf("2.5", "%Lf", &d);
    printf("%u %Lg\n", k, d);
    f = fopen("sizes.tmp", "w+");
    printf("%d\n", setvbuf(f, buf, _IOFBF, sizeof buf));
    for (k = 0; k < 300; k++) fprintf(f, "%u\n", k);
    rewind(f);
    for (k = 0; fgets(line, 20, f); k++) ;
    printf("%u %s", k, line);
    fclose(f);
    return remove("sizes.tmp");
}

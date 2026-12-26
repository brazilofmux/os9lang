#include <stdio.h>
#include <string.h>
static FILE *f;
int main(void)
{
    f = fopen("/d1/nothere", "r");
    if (strlen("abc") != 3) return 1;
    return fgetc(f);
}

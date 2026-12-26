#include <stdio.h>
#include <string.h>
#include <ctype.h>
#include <stdlib.h>
#include <errno.h>
#define SGN(x) ((x) < 0 ? -1 : (x) > 0)
int cmp(const void *a, const void *b) { return strcmp(*(char **)a, *(char **)b); }
int icmp(const void *a, const void *b) { return *(int *)a - *(int *)b; }
int main(void)
{
    char a[40], b[40], *p, *e;
    static char *w[] = { "pear", "apple", "fig", "kiwi", "date", "lime", "cherry" };
    static int v[50];
    int i, n;
    int (*f)(const char *, const char *) = strcmp;

    strcpy(a, "hello"); strcat(a, ", world"); puts(a); printf("%d %d\n", (int)strlen(a), (int)strlen(""));
    printf("%d %d %d %d\n", SGN(strcmp("a", "b")), SGN(strcmp("ab", "a")), SGN(strcmp("x", "x")), SGN(f("\200", "a")));
    printf("%d %d %d %d\n", SGN(strncmp("abc", "abd", 2)), SGN(strncmp("abc", "abd", 3)), SGN(strncmp("a", "b", 0)), SGN(strncmp("ab", "abc", 5)));
    memset(b, '-', 10); b[10] = 0; strncpy(b, "abc", 5); printf("%s|%s\n", b, b + 5); strncat(a, "!!!", 2); puts(a);
    puts(strchr(a, 'w')); puts(strrchr(a, 'o')); printf("%d %d\n", strchr(a, 'z') == 0, *strchr(a, 0)); puts(strstr(a, "lo,")); printf("%d\n", strstr(a, "lox") == 0);
    printf("%d %d %s\n", (int)strspn("aabbc", "ab"), (int)strcspn("aabbc", "c"), strpbrk("find it", " t"));
    strcpy(b, " a, bc,,d "); for (p = strtok(b, " ,"); p; p = strtok((char *)0, " ,")) printf("<%s>", p); puts("");
    strcpy(a, "0123456789"); memmove(a + 2, a, 5); puts(a); strcpy(a, "0123456789"); memmove(a, a + 2, 5); puts(a); memcpy(a, "xy", 0); memcpy(a, "xy", 2); puts(a);
    printf("%d %d %d\n", SGN(memcmp("ab\0c", "ab\0d", 4)), memcmp("ab\0c", "ab\0d", 3), memchr(a, '6', 3) == 0); puts(memchr(a, '6', 10));
    for (i = -1, n = 0; i < 128; i++) n = (n * 3 + !!isalpha(i) + 2 * !!isdigit(i) + 4 * !!isspace(i) + 8 * !!ispunct(i) + 16 * !!isupper(i) + 32 * !!isxdigit(i) + 64 * !!iscntrl(i) + 128 * !!isprint(i) + 256 * !!isgraph(i) + 512 * !!islower(i) + !!isalnum(i)) % 9973;
    printf("%d %c%c%c%c\n", n, toupper('a'), tolower('Z'), toupper('1'), (isdigit)('5') ? 'y' : 'n');
    printf("%d %d %d\n", atoi(" -123x"), atoi("+7"), atoi("abc")); printf("%ld %ld %ld %ld\n", strtol("0x1fz", &e, 0), strtol("-0777", (char **)0, 0), strtol("zz", (char **)0, 36), strtol("  99 b", &p, 10)); printf("%s%s|\n", e, p);
    printf("%ld ", strtol("0xg", &e, 16)); puts(e); printf("%ld ", strtol("  +", &e, 10)); puts(e); errno = 0; printf("%lu %d\n", strtoul("4294967295", (char **)0, 10), errno);
    printf("%d %ld %d %d\n", abs(-5), labs(-70000L), div(17, 5).quot, div(-17, 5).rem); printf("%ld %ld\n", ldiv(1000000L, 7L).quot, ldiv(1000000L, 7L).rem);
    qsort(w, 7, sizeof w[0], cmp); for (i = 0; i < 7; i++) printf("%s ", w[i]); p = "kiwi"; printf("%d ", (int)((char **)bsearch(&p, w, 7, sizeof w[0], cmp) - w)); p = "nut"; printf("%d\n", bsearch(&p, w, 7, sizeof w[0], cmp) == 0);
    for (i = 0; i < 50; i++) v[i] = i * 619 % 101; qsort(v, 50, sizeof v[0], icmp); for (i = 0; i < 50; i++) printf("%d%c", v[i], i % 17 == 16 ? '\n' : ' '); puts("");
    return 0;
}

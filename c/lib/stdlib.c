#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <ctype.h>
#include <limits.h>
#include <errno.h>
#include <os9.h>

void abort(void)
{
    fputs("abort\n", stderr);
    exit(1);
}

void _assert(char *text, char *file, int line)
{
    fprintf(stderr, "%s, line %d: assertion failed: %s\n", file, line, text);
    exit(1);
}

char *getenv(const char *name)
{
    return 0;
}

/* the shell runs it: what it ends with */
int system(const char *command)
{
    struct registers r;
    char *line;
    unsigned n;
    int id;

    if (!command) return 1;
    n = strlen(command);
    line = malloc(n + 2);
    if (!line) return -1;
    strcpy(line, command);
    line[n++] = '\n';
    fflush((FILE *)0);
    r.rg_a = 0; r.rg_b = 0; r.rg_x = (unsigned)"shell\n"; r.rg_y = n; r.rg_u = (unsigned)line;
    id = _os9(F_FORK, &r) < 0 ? -1 : r.rg_a;
    free(line);
    if (id < 0) return -1;
    do if (_os9(F_WAIT, &r) < 0) return -1; while (r.rg_a != id);
    return r.rg_b;
}

/* a number: 0 to 35 for a digit, more for what is none */
static int value(int c)
{
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'z') return c - 'a' + 10;
    if (c >= 'A' && c <= 'Z') return c - 'A' + 10;
    return 99;
}

/* *sign: 1 if there is a -; *much: 1 if it is too large */
static unsigned long number(const char *s, char **end, int base, int *sign, int *much)
{
    const char *p = s;
    unsigned long n = 0, most;
    int d;

    *sign = *much = 0;
    while (isspace(*p & 255)) p++;
    if (*p == '-') { *sign = 1; p++; }
    else if (*p == '+') p++;
    if ((base == 0 || base == 16) && *p == '0' && (p[1] == 'x' || p[1] == 'X') && value(p[2]) < 16) { base = 16; p += 2; }
    if (base == 0) base = *p == '0' ? 8 : 10;
    if (value(*p) >= base) p = s;
    else {
        most = ULONG_MAX / base;
        for (; (d = value(*p)) < base; p++) {
            if (n > most || n * base > ULONG_MAX - d) *much = 1;
            n = n * base + d;
        }
    }
    if (end) *end = (char *)p;
    return n;
}

long strtol(const char *s, char **end, int base)
{
    int sign, much;
    unsigned long n = number(s, end, base, &sign, &much);

    if (much || n > (unsigned long)LONG_MAX + sign) {
        errno = ERANGE;
        return sign ? LONG_MIN : LONG_MAX;
    }
    return sign ? -(long)n : (long)n;
}

unsigned long strtoul(const char *s, char **end, int base)
{
    int sign, much;
    unsigned long n = number(s, end, base, &sign, &much);

    if (much) { errno = ERANGE; return ULONG_MAX; }
    return sign ? 0 - n : n;
}

int atoi(const char *s)
{
    int n = 0, sign = 0;

    while (isspace(*s & 255)) s++;
    if (*s == '-') { sign = 1; s++; }
    else if (*s == '+') s++;
    while (*s >= '0' && *s <= '9') n = n * 10 + *s++ - '0';
    return sign ? -n : n;
}

long atol(const char *s) { return strtol(s, (char **)0, 10); }
int abs(int n) { return n < 0 ? -n : n; }
long labs(long n) { return n < 0 ? -n : n; }

div_t div(int a, int b)
{
    div_t d;

    d.quot = a / b; d.rem = a % b;
    return d;
}

ldiv_t ldiv(long a, long b)
{
    ldiv_t d;

    d.quot = a / b; d.rem = a % b;
    return d;
}

static unsigned long seed = 1;

int rand(void)
{
    seed = seed * 1103515245 + 12345;
    return (unsigned)(seed >> 16) & 32767;
}

void srand(unsigned n)
{
    seed = n;
}

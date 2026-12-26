/* what the engine does not have of string.h */
#include <string.h>

char *strncpy(char *to, const char *from, size_t n)
{
    char *p = to;

    while (n && *from) { *p++ = *from++; n--; }
    while (n) { *p++ = 0; n--; }
    return to;
}

char *strncat(char *to, const char *from, size_t n)
{
    char *p = to + strlen(to);

    while (n && *from) { *p++ = *from++; n--; }
    *p = 0;
    return to;
}

int strcoll(const char *a, const char *b)
{
    return strcmp(a, b);
}

size_t strxfrm(char *to, const char *from, size_t n)
{
    size_t k = strlen(from);

    if (k < n) strcpy(to, from);
    return k;
}

char *strrchr(const char *s, int c)
{
    const char *p = 0;

    do if (*s == (char)c) p = s; while (*s++);
    return (char *)p;
}

size_t strspn(const char *s, const char *set)
{
    const char *p = s;

    while (*p && strchr(set, *p)) p++;
    return p - s;
}

size_t strcspn(const char *s, const char *set)
{
    const char *p = s;

    while (*p && !strchr(set, *p)) p++;
    return p - s;
}

char *strpbrk(const char *s, const char *set)
{
    s += strcspn(s, set);
    return *s ? (char *)s : 0;
}

char *strstr(const char *s, const char *what)
{
    size_t n = strlen(what);

    if (!n) return (char *)s;
    for (; (s = strchr(s, *what)) != 0; s++) if (strncmp(s, what, n) == 0) return (char *)s;
    return 0;
}

char *strtok(char *s, const char *set)
{
    static char *next;

    if (!s) s = next;
    if (!s) return 0;
    s += strspn(s, set);
    if (!*s) { next = 0; return 0; }
    next = strpbrk(s, set);
    if (next) *next++ = 0;
    return s;
}

char *strerror(int n)
{
    static char text[16];
    char *p = text + 15;

    switch (n) {
    case 0: return "no error";
    case 1: return "argument out of range";
    case 2: return "result too large";
    case 207: return "out of memory";
    case 211: return "end of file";
    case 214: return "no permission";
    case 215: return "bad path name";
    case 216: return "file not found";
    case 218: return "file exists already";
    case 242: return "write protected";
    case 244: return "read error";
    case 245: return "write error";
    case 246: return "device not ready";
    case 248: return "disk full";
    case 250: return "file in use";
    }
    if (n < 0) n = 0;
    *p = 0;
    do *--p = n % 10 + '0'; while (n /= 10);
    p -= 7;
    return memcpy(p, "error #", 7);
}

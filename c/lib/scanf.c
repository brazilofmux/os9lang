#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include <ctype.h>

int _fltin(char *s, char *p, int size);         /* real.c */

static int count;               /* the characters read */

static int next(FILE *f)
{
    count++;
    return fgetc(f);
}

static int blanks(FILE *f)
{
    int c;

    do c = next(f); while (c != EOF && isspace(c));
    return c;
}

static int inset(const char *set, const char *end, int c)
{
    int not = *set == '^', in = 0;
    const char *p = set + not;

    do {
        if (p[1] == '-' && p + 2 < end) {
            if (c >= (*p & 255) && c <= (p[2] & 255)) in = 1;
            p += 3;
        } else if ((*p++ & 255) == c) in = 1;
    } while (p < end);
    return in != not;
}

static int scan(FILE *f, const char *p, char *ap)
{
    int done = 0, c, width, skip, size, k, n, base;
    char buf[128], *s;
    const char *set, *end;
    long l;

    count = 0;
    for (; *p; p++) {
        if (isspace(*p & 255)) {
            c = blanks(f);
            ungetc(c, f); count--;
            continue;
        }
        if (*p != '%' || *++p == '%') {
            c = *p == '%' && p[-1] == '%' ? blanks(f) : next(f);
            if (c == (*p & 255)) continue;
            ungetc(c, f);
            return c == EOF && !done ? EOF : done;
        }
        skip = *p == '*';
        if (skip) p++;
        width = 0;
        while (isdigit(*p & 255)) width = width * 10 + *p++ - '0';
        size = 0;
        if (*p == 'l' || *p == 'h' || *p == 'L') size = *p++;
        switch (*p) {
        case 'n':
            if (size == 'l') *va_arg(ap, long *) = count;
            else *va_arg(ap, int *) = count;
            continue;
        case 'd': base = 10; break;
        case 'u': base = 10; break;
        case 'i': base = 0; break;
        case 'o': base = 8; break;
        case 'x': case 'X': case 'p': base = 16; break;
        case 'e': case 'E': case 'f': case 'g': case 'G': base = -1; break;
        case 'c':
            if (!width) width = 1;
            s = skip ? 0 : va_arg(ap, char *);
            for (k = 0; k < width; k++) {
                c = next(f);
                if (c == EOF) return done || k ? done : EOF;
                if (s) *s++ = c;
            }
            done += !skip;
            continue;
        case 's': case '[':
            set = end = 0;
            if (*p == '[') {
                set = ++p;
                if (*p == '^') p++;
                if (*p) p++;
                while (*p && *p != ']') p++;
                end = p;
                if (!*p) return done;
                c = next(f);
            } else c = blanks(f);
            if (c == EOF) return done ? done : EOF;
            s = skip ? 0 : va_arg(ap, char *);
            n = 0;
            while (c != EOF && (set ? inset(set, end, c) : !isspace(c))) {
                if (s) *s++ = c;
                n++;
                if (n == width) break;
                c = next(f);
            }
            if (n != width || !n) { ungetc(c, f); count--; }
            if (!n) return done;
            if (s) { *s = 0; done++; }
            continue;
        default:
            return done;
        }
        /* a number */
        c = blanks(f);
        if (c == EOF) return done ? done : EOF;
        if (!width || width > 127) width = 127;
        n = 0;
        if (c == '-' || c == '+') { buf[n++] = c; c = n < width ? next(f) : 0; }
        if (base < 0) {
            for (k = 0; n < width; c = n < width ? next(f) : 0) {       /* k: 1 after the point, 2 after e */
                if (isdigit(c)) ;
                else if (c == '.' && k < 1) k = 1;
                else if ((c == 'e' || c == 'E') && k < 2) k = 2;
                else if (!(k == 2 && (c == '-' || c == '+') && (buf[n - 1] == 'e' || buf[n - 1] == 'E'))) break;
                buf[n++] = c;
            }
            if (n < width) { ungetc(c, f); count--; }
            buf[n] = 0;
            s = skip ? (char *)&l : va_arg(ap, char *);
            if (!_fltin(buf, s, (size == 'l' || size == 'L') && !skip)) return done;
            done += !skip;
            continue;
        }
        if (c == '0' && (base == 0 || base == 16) && n < width) {
            buf[n++] = c;
            c = n < width ? next(f) : 0;
            if (c == 'x' || c == 'X') { base = 16; buf[n++] = c; c = n < width ? next(f) : 0; }
            else if (base == 0) base = 8;
        }
        if (base == 0) base = 10;
        while (n < width && (base == 16 ? isxdigit(c) : c >= '0' && c < '0' + base)) {
            buf[n++] = c;
            c = n < width ? next(f) : 0;
        }
        if (n < width) { ungetc(c, f); count--; }
        buf[n] = 0;
        if (!n || !isxdigit(buf[n - 1] & 255)) return done;
        if (skip) continue;
        l = *p == 'd' || *p == 'i' ? strtol(buf, (char **)0, base) : (long)strtoul(buf, (char **)0, base);
        if (size == 'l') *va_arg(ap, long *) = l;
        else *va_arg(ap, int *) = l;
        done++;
    }
    return done;
}

int fscanf(FILE *f, const char *form, ...)
{
    va_list ap;

    va_start(ap, form);
    return scan(f, form, ap);
}

int scanf(const char *form, ...)
{
    va_list ap;

    va_start(ap, form);
    return scan(stdin, form, ap);
}

int sscanf(const char *s, const char *form, ...)
{
    FILE f;
    va_list ap;

    f._flag = _READ | _IN | _STR;
    f._p = f._buf = (char *)s;
    f._n = strlen(s);
    va_start(ap, form);
    return scan(&f, form, ap);
}

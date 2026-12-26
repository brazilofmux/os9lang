#include <stdio.h>
#include <stdarg.h>
#include <string.h>

int _put(const char *s, int n, FILE *f);
int _fltout(FILE *f, char *ap, int c, int width, int prec, int flags);        /* real.c */

static void fill(int c, int n, FILE *f)
{
    while (n-- > 0) fputc(c, f);
}

int vfprintf(FILE *f, const char *form, char *ap)
{
    char buf[16], *s, sign;
    const char *p;
    int total = 0, left, zero, plus, blank, alt, width, prec, lng, n, zeros, base, c;
    unsigned u;
    unsigned long l;

    for (;;) {
        p = form;
        while (*p && *p != '%') p++;
        n = p - form;
        if (n) { _put(form, n, f); total += n; }
        if (!*p) break;
        left = zero = plus = blank = alt = 0;
        for (;; ) {
            c = *++p;
            if (c == '-') left = 1;
            else if (c == '0') zero = 1;
            else if (c == '+') plus = '+';
            else if (c == ' ') blank = ' ';
            else if (c == '#') alt = 1;
            else break;
        }
        width = 0; prec = -1;
        if (c == '*') {
            width = va_arg(ap, int);
            if (width < 0) { left = 1; width = -width; }
            c = *++p;
        } else while (c >= '0' && c <= '9') { width = width * 10 + c - '0'; c = *++p; }
        if (c == '.') {
            c = *++p;
            prec = 0;
            if (c == '*') { prec = va_arg(ap, int); c = *++p; }
            else while (c >= '0' && c <= '9') { prec = prec * 10 + c - '0'; c = *++p; }
        }
        lng = c == 'l';
        if (lng || c == 'h' || c == 'L') c = *++p;
        form = p + 1;
        sign = 0; zeros = 0; base = 10;
        switch (c) {
        case 'd': case 'i':
            if (lng) {
                l = va_arg(ap, long);
                if ((long)l < 0) { sign = '-'; l = -l; }
            } else {
                n = va_arg(ap, int);
                if (n < 0) { sign = '-'; n = -n; }
                u = n;
            }
            if (!sign) sign = plus ? plus : blank;
            break;
        case 'p': prec = 4; c = 'x'; base = 16; u = va_arg(ap, unsigned); break;
        case 'x': case 'X': base = 16; goto uns;
        case 'o': base = 8; goto uns;
        case 'u':
        uns:
            if (lng) l = va_arg(ap, unsigned long);
            else u = va_arg(ap, unsigned);
            break;
        case 'c':
            buf[0] = va_arg(ap, int);
            s = buf; n = 1; zero = 0;
            goto out;
        case 's':
            s = va_arg(ap, char *);
            if (!s) s = "(null)";
            if (prec < 0) n = strlen(s);
            else for (n = 0; n < prec && s[n]; n++) ;
            zero = 0;
            goto out;
        case 'e': case 'E': case 'f': case 'g': case 'G':
            total += _fltout(f, ap, c, width, prec, left | zero << 1 | (plus ? 4 : 0) | (blank ? 8 : 0) | alt << 4);
            ap += 8;
            continue;
        case 'n': *va_arg(ap, int *) = total; continue;
        case 0: return total;
        default:
            buf[0] = c;
            s = buf; n = 1; zero = 0;
            goto out;
        }
        s = buf + 16;
        if (lng) while (l > 65535u) { n = l % base; l /= base; *--s = n < 10 ? n + '0' : c == 'X' ? n + 'A' - 10 : n + 'a' - 10; }
        if (lng) u = l;
        while (u) { n = u % base; u /= base; *--s = n < 10 ? n + '0' : c == 'X' ? n + 'A' - 10 : n + 'a' - 10; }
        n = buf + 16 - s;
        alt = alt && (n || base == 8);
        if (prec < 0) {
            zeros = n ? 0 : 1;
            if (zero && !left) {
                zeros = width - n - (sign != 0) - (alt && base == 16 ? 2 : 0);
                if (zeros < 0) zeros = 0;
                if (!n && !zeros) zeros = 1;
            }
        } else if (prec > n) zeros = prec - n;
        if (alt && base == 8 && !zeros) zeros = 1;
        alt = alt && base == 16;
        width -= n + zeros + (sign != 0) + 2 * alt;
        total += n + zeros + (sign != 0) + 2 * alt;
        if (width > 0) total += width;
        if (!left) fill(' ', width, f);
        if (sign) fputc(sign, f);
        if (alt) { fputc('0', f); fputc(c, f); }
        fill('0', zeros, f);
        if (n) _put(s, n, f);
        if (left) fill(' ', width, f);
        continue;
out:
        width -= n;
        total += n;
        if (width > 0) total += width;
        if (!left) fill(' ', width, f);
        if (n) _put(s, n, f);
        if (left) fill(' ', width, f);
    }
    return ferror(f) ? -1 : total;
}

int vprintf(const char *form, char *ap)
{
    return vfprintf(stdout, form, ap);
}

int printf(const char *form, ...)
{
    va_list ap;

    va_start(ap, form);
    return vfprintf(stdout, form, ap);
}

int fprintf(FILE *f, const char *form, ...)
{
    va_list ap;

    va_start(ap, form);
    return vfprintf(f, form, ap);
}

int vsprintf(char *s, const char *form, char *ap)
{
    FILE f;
    int n;

    f._flag = _WRITE | _OUT | _STR;
    f._buf = s;
    f._size = 32767;
    f._n = 0;
    n = vfprintf(&f, form, ap);
    s[f._n] = 0;
    return n;
}

int sprintf(char *s, const char *form, ...)
{
    va_list ap;

    va_start(ap, form);
    return vsprintf(s, form, ap);
}

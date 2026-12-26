/* Doubles as text. printf and scanf call _fltout and _fltin, which the linker puts into a program only if
 * something else in it uses floats: if not, _noflt is there in their place */
#include <stdio.h>
#include <stdlib.h>
#include <ctype.h>
#include <errno.h>
#include "num.h"

int _put(const char *s, int n, FILE *f);

int _noflt(void)
{
    return 0;
}

static void fill(int c, int n, FILE *f)
{
    while (n-- > 0) fputc(c, f);
}

/* n digits from number at on; before number 0 there are zeros */
static void digits(int at, int n, FILE *f)
{
    char buf[16];
    int k;

    for (; at < 0 && n > 0; at++, n--) fputc('0', f);
    for (; n > 0; n -= k, at += k) {
        k = n < 16 ? n : 16;
        _num(N_COPY, buf, buf, at, k);
        _put(buf, k, f);
    }
}

/* the double at ap, as %c. flags: 1 to the left, 2 zeros, 4 a plus, 8 a blank, 16 "#". The result: how many characters */
int _fltout(FILE *f, char *ap, int c, int width, int prec, int flags)
{
    double x = *(double *)ap;
    int sign = flags & 4 ? '+' : flags & 8 ? ' ' : 0, letter = isupper(c) ? 'E' : 'e', style = tolower(c);
    int point, n, e, size;

    if (x < 0) { sign = '-'; x = -x; }
    if (prec < 0) prec = 6;
    if (style == 'g' && !prec) prec = 1;
    /* the number is 0.DIGITS times 10 to the point */
    point = _num(N_DIGITS, &x, &x, style == 'e' ? prec + 1 : prec, style == 'f');
    if (style == 'g') {
        n = _num(N_COPY, &x, &x, 0, 0);
        style = point < -3 || point > prec ? 'e' : 'f';
        if (!(flags & 16) && n < prec) prec = n ? n : 1;
        prec -= style == 'e' ? 1 : point;
        if (prec < 0) prec = 0;
    }
    e = point - 1;
    size = prec + (prec || flags & 16) + (sign != 0);
    size += style == 'e' ? (e > 99 || e < -99 ? 6 : 5) : point > 0 ? point : 1;
    n = width - size;
    if (n > 0) size = width;
    if (!(flags & 3)) fill(' ', n, f);
    if (sign) fputc(sign, f);
    if ((flags & 3) == 2) fill('0', n, f);
    if (style == 'e') { digits(0, 1, f); point = 1; }
    else if (point > 0) digits(0, point, f);
    else fputc('0', f);
    if (prec || flags & 16) fputc('.', f);
    digits(point, prec, f);
    if (style == 'e') {
        fputc(letter, f);
        fputc(e < 0 ? '-' : '+', f);
        if (e < 0) e = -e;
        if (e > 99) { fputc('0' + e / 100, f); e %= 100; }
        fputc('0' + e / 10, f);
        fputc('0' + e % 10, f);
    }
    if (flags & 1) fill(' ', n, f);
    return size;
}

double strtod(const char *s, char **end)
{
    const char *p = s, *from, *last;
    int neg, any = 0, sign, k;
    long e = 0;
    double x = 0;

    while (isspace(*p & 255)) p++;
    neg = *p == '-';
    if (*p == '-' || *p == '+') p++;
    from = p;
    while (isdigit(*p & 255)) { p++; any = 1; }
    if (*p == '.') { p++; while (isdigit(*p & 255)) { p++; any = 1; } }
    if (!any) { if (end) *end = (char *)s; return x; }
    last = p;
    k = p - from;
    if (*p == 'e' || *p == 'E') {
        p++;
        sign = *p == '-';
        if (*p == '-' || *p == '+') p++;
        if (isdigit(*p & 255)) {
            for (; isdigit(*p & 255); p++) if (e < 10000) e = e * 10 + *p - '0';
            last = p;
            if (e > 10000) e = 10000;
            if (sign) e = -e;
        }
    }
    if (end) *end = (char *)last;
    if (_num(N_REAL, &x, (char *)from, k, (int)e)) errno = ERANGE;
    return neg ? -x : x;
}

double atof(const char *s)
{
    return strtod(s, (char **)0);
}

/* the number s to p, a double or (size 0) a float: 0 if there is none */
int _fltin(char *s, char *p, int size)
{
    char *end;
    double x = strtod(s, &end);

    if (end == s || *end) return 0;
    if (size) *(double *)p = x;
    else *(float *)p = x;
    return 1;
}

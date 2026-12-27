/* Numbers: whole ones with a count of decimals as long as they fit into 32 bits, else double */
#include "xb.h"
#include <math.h>

static i32 ten[10] = { 1L, 10L, 100L, 1000L, 10000L, 100000L, 1000000L, 10000000L, 100000000L, 1000000000L };
static double tens[16] = { 1.0, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11, 1e12, 1e13, 1e14, 1e15 };
#define MOST 15                         /* decimals */

void whole(struct value *v, i32 l) { v->t = 'N'; v->dec = v->len = 0; v->u.l = l; }

double real(struct value *v)
{
    if (v->t == 'F') return v->u.d;
    return v->dec ? (double)v->u.l / tens[v->dec] : (double)v->u.l;
}

/* d, to be shown with dec decimals. If it is exactly a number with that many, it becomes one of our own.
 * A product of two numbers up to 1e100 is no overflow yet */
void number(struct value *v, double d, int dec)
{
    double x;
    i32 l;

    if (dec > MOST) dec = MOST;
    if (d > 1e100 || d < -1e100) error(E_OVERFLOW);
    if (d < 1e-100 && d > -1e-100) d = 0.0;
    v->len = 0; v->dec = dec;
    x = d * tens[dec];
    if (x < 2147483646.0 && x > -2147483646.0) {
        l = (i32)(x < 0.0 ? x - 0.5 : x + 0.5);
        if ((dec ? (double)l / tens[dec] : (double)l) == d) { v->t = 'N'; v->u.l = l; return; }
    }
    v->t = 'F'; v->u.d = d;
}

int integer(struct value *v)
{
    double d;

    if (v->t == 'N' && !v->dec) {
        if (v->u.l > 32000L) return 32000;
        if (v->u.l < -32000L) return -32000;
        return (int)v->u.l;
    }
    d = real(v);
    return d > 32000.0 ? 32000 : d < -32000.0 ? -32000 : (int)d;
}

static const i32 most[] = { 2147483647, 214748364, 21474836, 2147483, 214748, 21474, 2147, 214, 21, 2 };       /* BIGGEST / ten[k] */

/* *l with k more decimals, if there is room */
static int more(i32 *l, int k)
{
    if (!k || !*l) return 1;
    if (k > 9 || *l > most[k] || *l < -most[k]) return 0;
    *l *= ten[k];
    return 1;
}

/* both with the same decimals */
static int align(struct value *a, struct value *b, i32 *x, i32 *y)
{
    if (a->t != 'N' || b->t != 'N') return 0;
    *x = a->u.l; *y = b->u.l;
    if (a->dec < b->dec) return more(x, b->dec - a->dec);
    return more(y, a->dec - b->dec);
}

void negate(struct value *a)
{
    if (a->t == 'N') a->u.l = -a->u.l; else a->u.d = -a->u.d;
    a->len = 0;
}

void add(struct value *a, struct value *b, int minus)
{
    i32 x, y;
    int dec = a->dec > b->dec ? a->dec : b->dec;

    if (align(a, b, &x, &y)) {
        if (minus) y = -y;
        if (y < 0 ? x >= -BIGGEST - y : x <= BIGGEST - y) { a->u.l = x + y; a->dec = dec; a->len = 0; return; }
    }
    number(a, minus ? real(a) - real(b) : real(a) + real(b), dec);
}

void multiply(struct value *a, struct value *b)
{
    int dec = a->dec + b->dec;
    double d;

    if (a->t == 'N' && b->t == 'N' && dec <= MOST) {
        if (a->u.l < 32768L && a->u.l > -32768L && b->u.l < 32768L && b->u.l > -32768L) a->u.l *= b->u.l;
        else {
            d = (double)a->u.l * (double)b->u.l;
            if (d > 2147483647.0 || d < -2147483647.0) { number(a, d / tens[dec], dec); return; }
            a->u.l = (i32)d;
        }
        a->dec = dec; a->len = 0;
        return;
    }
    number(a, real(a) * real(b), dec);
}

/* the same value with dec decimals */
void rescale(struct value *v, int dec)
{
    int k = dec - v->dec;

    v->len = 0;
    if (v->t == 'N') {
        if (k >= 0 && more(&v->u.l, k)) { v->dec = dec; return; }
        if (k < 0 && k > -10 && v->u.l % ten[-k] == 0) { v->u.l /= ten[-k]; v->dec = dec; return; }
    }
    v->u.d = real(v); v->t = 'F'; v->dec = dec;
}

void divide(struct value *a, struct value *b)
{
    i32 x, y;
    int k;
    double d = real(b);

    if (d == 0.0) error(E_ZERO);
    if (a->t == 'N' && b->t == 'N') {           /* does it come out even? */
        x = a->u.l; y = b->u.l;
        k = set.decimals + b->dec - a->dec;
        if ((k >= 0 ? more(&x, k) : more(&y, -k)) && x % y == 0) { a->u.l = x / y; a->dec = set.decimals; a->len = 0; return; }
    }
    if (d < 1e-100 && d > -1e-100) error(E_OVERFLOW);
    number(a, real(a) / d, set.decimals);
}

/* what is left, with the sign of a */
void remainder1(struct value *a, struct value *b)
{
    i32 x, y;
    int dec = a->dec > b->dec ? a->dec : b->dec;

    if (real(b) == 0.0) error(E_ZERO);
    if (align(a, b, &x, &y)) { a->u.l = x % y; a->dec = dec; }
    else number(a, fmod(real(a), real(b)), dec);
    rescale(a, set.decimals);
}

/* the function: with the sign of b. MOD(x, 0) is x */
void modulo(struct value *a, struct value *b)
{
    double r, d = real(b);

    if (d == 0.0) { a->len = 0; return; }
    remainder1(a, b);
    r = real(a);
    if (r != 0.0 && (r < 0.0) != (d < 0.0)) { add(a, b, 0); rescale(a, set.decimals); }
}

void power(struct value *a, struct value *b)
{
    double x = real(a), y = real(b), r = 1.0;
    int k, n;

    if (y == floor(y) && y >= -64.0 && y <= 64.0) {     /* step by step, so that it is exact if it can be */
        n = k = (int)y;
        if (k < 0) k = -k;
        if (n < 0 && x == 0.0) error(E_ZERO);
        for (;;) {
            if (k & 1) { r *= x; if (r > 1e100 || r < -1e100) error(E_OVERFLOW); }
            k >>= 1;
            if (!k) break;
            if (x > 1e100 || x < -1e100) error(E_OVERFLOW);
            x *= x;
        }
        if (n < 0) { if (r < 1e-100 && r > -1e-100) error(E_OVERFLOW); r = 1.0 / r; }
    } else {
        if (x < 0.0) error(E_ARGUMENT);
        if (x == 0.0) { if (y < 0.0) error(E_ZERO); r = 0.0; }
        else {
            r = y * log(x);
            if (r > 230.0) error(E_OVERFLOW);
            r = r < -230.0 ? 0.0 : pow(x, y);
        }
    }
    number(a, r, set.decimals);
}

/* 1: EXP, 2: LOG, 3: SQRT */
void function1(struct value *a, int what)
{
    double x = real(a);

    if (what == 1) { if (x > 230.0) error(E_OVERFLOW); x = x < -230.0 ? 0.0 : exp(x); }
    else if (what == 2) { if (x <= 0.0) error(E_ARGUMENT); x = log(x); }
    else { if (x < 0.0) error(E_ARGUMENT); x = sqrt(x); }
    number(a, x, set.decimals);
}

int compare(struct value *a, struct value *b)
{
    i32 x, y;
    double d, e;

    if (align(a, b, &x, &y)) return x < y ? -1 : x > y;
    d = real(a); e = real(b);
    return d < e ? -1 : d > e;
}

/* ---------------------------------------------------------------- text */
/* the n characters at s: 0 if that is no number (blanks around it are allowed). *v is 0 then, with the decimals that there
 * would be. Four digits at a time, as long is slow */
int readnumber(char *s, int n, struct value *v)
{
    char big[32];
    char *from;
    int w = 0, k = 0, dec = -1, digits = 0, neg = 0, any = 0;
    i32 l = 0;

    while (n && *s == ' ') { s++; n--; }
    if (n && (*s == '-' || *s == '+')) { neg = *s == '-'; s++; n--; }
    from = s;
    for (; n; s++, n--) {
        if (*s >= '0' && *s <= '9') {
            any = 1;
            if (dec >= 0) dec++;
            if (digits || *s != '0') digits++;
            if (digits > 9) continue;
            w = w * 10 + (*s - '0');
            if (++k == 4) { l = l * 10000 + w; w = k = 0; }
        } else if (*s == '.' && dec < 0) dec = 0;
        else break;
    }
    if (k) l = l * ten[k] + w;
    if (dec < 0) dec = 0;
    v->t = 'N'; v->len = 0;
    if (digits > 9 || dec > MOST) {
        k = s - from; if (k > 31) k = 31;
        memcpy(big, from, k); big[k] = 0;
        number(v, neg ? -atof(big) : atof(big), dec);
    } else { v->dec = dec; v->u.l = neg ? -l : l; }
    while (n && *s == ' ') { s++; n--; }
    return any && !n;
}

/* the digits of v without its sign, up to 16: how many; *point: how many of them are before the point */
static int digits(struct value *v, char *to, int *point)
{
    char buf[32];
    i32 l;
    int n = 0, k;
    unsigned w;

    if (v->t == 'N') {
        l = v->u.l < 0 ? -v->u.l : v->u.l;
        while (l > 9999) {
            w = (unsigned)(l % 10000); l /= 10000;
            for (k = 0; k < 4; k++) { buf[n++] = w % 10 + '0'; w /= 10; }
        }
        for (w = (unsigned)l; w; w /= 10) buf[n++] = w % 10 + '0';
        for (k = 0; k < n; k++) to[k] = buf[n - 1 - k];
        *point = n - v->dec;
        return n;
    }
    sprintf(buf, "%.15e", v->u.d < 0.0 ? -v->u.d : v->u.d);     /* d.ddddddddddddddde+dd */
    *to = *buf;
    memcpy(to + 1, buf + 2, 15);
    *point = atoi(buf + 18) + 1;
    return 16;
}

/* the digits after digit k go away */
static void up(char *d, int k)
{
    if (d[k + 1] < '5') return;
    for (; d[k] == '9'; k--) d[k] = '0';
    d[k]++;
}

/* with dec decimals, rounded as one does it on paper. to has room for 130 characters. The result: how many */
static int decimal(struct value *v, int dec, char *to)
{
    char d[20], *q = to;
    int point, n = digits(v, d + 1, &point), cut = point + dec, k, some = 0;

    d[0] = '0';
    if (cut < 0) n = 0;
    else if (cut < n) {
        if (n == 16 && cut < 15) up(d, 15);     /* the last digit of a double is not sure: 18022.87 / 2 is 9011.434999999999 */
        up(d, cut);
        n = cut;
    }
    for (k = 0; k <= n; k++) if (d[k] != '0') some = 1;
    if (some && (v->t == 'N' ? v->u.l < 0 : v->u.d < 0.0)) *q++ = '-';
    if (point < 0) *q++ = '0';          /* digit k is worth 10 to the point - k */
    else if (d[0] != '0' || !point) *q++ = d[0];
    for (k = 1; k <= point; k++) *q++ = k <= n ? d[k] : '0';
    if (dec) {
        *q++ = '.';
        for (k = point + 1; k <= point + dec; k++) *q++ = k > 0 && k <= n ? d[k] : k == 0 ? d[0] : '0';
    }
    *q = 0;
    return q - to;
}

/* how wide it is when nobody says */
int width(struct value *v)
{
    int n = 10;

    if (v->t == 'F' ? v->u.d > 9999999999.0 || v->u.d < -999999999.0 : v->u.l < 0 && v->u.l / ten[v->dec > 9 ? 9 : v->dec] < -999999999L) n = 20;
    return v->dec ? n + 1 + v->dec : n;
}

/* as dBASE has it in its fields and on the screen: if one place is missing, the 0 before the point is */
void fieldnumber(struct value *v, int width, int dec, char *to)
{
    char buf[130];
    int n = decimal(v, dec, buf), k = *buf == '-';

    if (n == width + 1 && dec && buf[k] == '0') { memmove(buf + k, buf + k + 1, n - k); strcpy(to, buf); }
    else writenumber(v, width, dec, to);
}

void writenumber(struct value *v, int width, int dec, char *to)
{
    char buf[130];
    int n;

    if (width == 1) dec = 0;
    n = decimal(v, dec, buf);
    if (n > width) { memset(to, '*', width); to[width] = 0; return; }
    memset(to, ' ', width - n);
    strcpy(to + width - n, buf);
}

void truncate1(struct value *a)
{
    int w = a->len ? a->len - (a->dec ? a->dec + 1 : 0) : 0;
    double d;

    if (a->t == 'N') {
        a->u.l = a->dec > 9 ? 0 : a->u.l / ten[a->dec];
        a->dec = 0;
    } else {
        d = a->u.d;
        number(a, d < 0.0 ? ceil(d) : floor(d), 0);
    }
    a->len = w > 0 ? w : 0;
}

void round1(struct value *a, int dec)
{
    char buf[130];
    i32 h;
    int k;

    a->len = 0;
    if (dec > MOST) dec = MOST;
    if (dec < 0) {
        k = -dec;
        if (k > MOST) { whole(a, 0L); return; }
        if (a->t == 'N' && a->dec + k <= MOST) a->dec += k;
        else { a->u.d = real(a) / tens[k]; a->t = 'F'; }
        round1(a, 0);
        if (a->t != 'N' || !more(&a->u.l, k)) number(a, real(a) * tens[k], 0);
        return;
    }
    if (a->t == 'N') {
        k = a->dec - dec;
        if (k <= 0) { if (more(&a->u.l, -k)) { a->dec = dec; return; } }
        else {
            if (k > 9) a->u.l = 0;
            else {
                h = a->u.l % ten[k];
                a->u.l /= ten[k];
                if (h >= ten[k] / 2) a->u.l++;
                if (h <= -(ten[k] / 2)) a->u.l--;
            }
            a->dec = dec;
            return;
        }
    }
    k = decimal(a, dec, buf);
    readnumber(buf, k, a);
}

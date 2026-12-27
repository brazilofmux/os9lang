/* Reals: C's doubles, by the engine and crunlib */
#include "rt.h"
#include "../../../c/lib/num.h"

/* The digits of a number, as it is written: 0.DIGITS times 10 to the point. crunlib would round one that is just half to even; Pascal
 * takes it away from 0. So crunlib is asked for all of them, and cut() rounds */
static char some[16];                           /* those from number from on */
static int from, count, point;
static int up;                                  /* that digit is 1 more; -1: none */
static uchar one;                               /* they have become a single 1 */

static int digit(int k)
{
    if (k < 0 || k >= count) return '0';
    if (one) return '1';
    if (k < from || k >= from + 16) {
        from = k & ~15;
        _num(N_COPY, some, some, from, count - from < 16 ? count - from : 16);
    }
    return some[k - from] + (k == up);
}

/* only the first n digits */
static void cut(int n)
{
    if (n >= count) return;
    if (n < 0 || digit(n) < '5') { count = n < 0 ? 0 : n; return; }
    while (--n >= 0 && digit(n) == '9') ;
    if (n < 0) { one = 1; count = 1; point++; }
    else { count = n + 1; up = n; }
}

static void digits(struct file *f, int at, int n) { for (; n > 0; n--) p7_out(f, digit(at++)); }

/* x in w characters, d of them after the point; d = -32767: with an exponent */
void p7_wrr(struct file *f, int d, int w, double x)
{
    int neg = x < 0, k, e;

    p7_width(w);
    if (d != -32767 && d < 1) _fail(E_FRACTION);
    if (d > 300) d = 300;
    p7_wfile(f);
    if (neg) x = -x;
    count = one = 0; from = -16; up = -1; point = 1;
    if (x != 0) {
        point = _num(N_DIGITS, &x, &x, 32767, 0);
        count = _num(N_COPY, some, some, 0, 0);
    }
    if (d > 0) {
        cut(point + d);
        if (!count) neg = 0;                    /* a minus only before a number that is not 0 */
        p7_pad(f, w - neg - (point > 0 ? point : 1) - 1 - d);
        if (neg) p7_out(f, '-');
        if (point > 0) digits(f, 0, point); else p7_out(f, '0');
        p7_out(f, '.');
        digits(f, point, d);
        return;
    }
    d = w > 307 ? 300 : w < 8 ? 1 : w - 7;
    e = point - 1;
    if (d > 1 && (e > 99 || e < -99)) {         /* a third digit of the exponent takes one of the fraction's; */
        k = 0;                                  /* but not 1e-100 if it is rounded to 1e-99 */
        if (e == -100) while (k <= d && digit(k) == '9') k++;
        if (k <= d || digit(k) < '5') d--;
    }
    cut(d + 1);
    e = point - 1;
    k = e < 0 ? -e : e;
    p7_pad(f, w - d - 7 - (k > 99));
    p7_out(f, neg ? '-' : ' ');
    digits(f, 0, 1);
    p7_out(f, '.');
    digits(f, 1, d);
    p7_out(f, 'e');
    p7_out(f, e < 0 ? '-' : '+');
    if (k < 10) p7_out(f, '0');
    p7_wri(f, 1, k);
}

/* the next character of f if it is a digit, as a number; else something larger */
static unsigned isdig(struct file *f) { return p7_peek(f) - '0'; }
static unsigned needdig(struct file *f)
{
    unsigned c = isdig(f);

    if (c > 9) _fail(E_DIGIT);
    return c;
}

#define MOST 300                                /* digits; of those after them only whether there are any but 0 */

double p7_rdr(struct file *f)
{
    char b[MOST + 1];
    int n = 0, e = 0, x = 0, more = 0, after = 0, neg, eneg;    /* the number is b's digits times 10 to the e */
    unsigned c;
    double v = 0;

    p7_blanks(f);
    neg = f->elt.w == '-';
    if (neg || f->elt.w == '+') f->state = 0;
    for (;; after = 1) {
        for (c = needdig(f); c < 10; c = isdig(f)) {
            f->state = 0;
            if (n < MOST) { if (n || c) b[n++] = c + '0'; e -= after; }
            else { more |= c; e += 1 - after; }
        }
        if (after || p7_peek(f) != '.') break;
        f->state = 0;
    }
    if (more) { b[n++] = '1'; e--; }
    if ((p7_peek(f) & 0xdf) == 'E') {
        f->state = 0;
        c = p7_peek(f);
        eneg = c == '-';
        if (eneg || c == '+') f->state = 0;
        for (c = needdig(f); c < 10; c = isdig(f)) { f->state = 0; if (x < 1000) x = x * 10 + c; }
        e += eneg ? -x : x;
    }
    if (!n) return v;
    if (e + n > 310) _fail(E_BIGREAL);
    if (e + n < -330) return v;
    if (_num(N_REAL, &v, b, n, e) && e > -n) _fail(E_BIGREAL);
    return neg ? -v : v;
}

/* the functions, whose arguments may be wrong */
double p7_rabs(double x) { return x < 0 ? -x : x; }
double p7_rsqr(double x) { return x * x; }

double p7_sqrt(double x)
{
    if (x < 0) _fail(E_SQRT);
    _num(N_SQRT, &x, &x, 0, 0);
    return x;
}

double p7_ln(double x)
{
    if (x <= 0) _fail(E_LN);
    _num(N_LOG, &x, &x, 0, 0);
    return x;
}

double p7_exp(double x)
{
    if (_num(N_EXP, &x, &x, 0, 0) && x != 0) _fail(E_OVERFLOW);
    return x;
}

double p7_sin(double x) { _num(N_SIN, &x, &x, 0, 0); return x; }
double p7_cos(double x) { _num(N_COS, &x, &x, 0, 0); return x; }
double p7_atan(double x) { _num(N_ATAN, &x, &x, 0, 0); return x; }

/* to an integer; what is just half goes away from 0 */
static int whole(double x, int half, int error)
{
    double y = x;
    int k;

    if (x < 0) y = -y;
    if (y >= 32769.0) _fail(error);
    k = (int)(unsigned)y;
    y = y - (double)(unsigned)k;
    if (half && y >= 0.5) k++;
    if (k < 0 && !(k == -32767 - 1 && x < 0)) _fail(error);
    return x < 0 ? (int)(0u - k) : k;
}

int p7_trunc(double x) { return whole(x, 0, E_TRUNC); }
int p7_round(double x) { return whole(x, 1, E_ROUND); }

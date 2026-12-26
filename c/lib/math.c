#include <math.h>
#include <errno.h>
#include "num.h"

static void failed(int status)
{
    if (status) errno = status == 1 ? ERANGE : EDOM;
}

double sqrt(double x) { failed(_num(N_SQRT, &x, &x, 0, 0)); return x; }
double sin(double x) { _num(N_SIN, &x, &x, 0, 0); return x; }
double cos(double x) { _num(N_COS, &x, &x, 0, 0); return x; }
double tan(double x) { _num(N_TAN, &x, &x, 0, 0); return x; }
double atan(double x) { _num(N_ATAN, &x, &x, 0, 0); return x; }
double exp(double x) { failed(_num(N_EXP, &x, &x, 0, 0)); return x; }
double floor(double x) { _num(N_FLOOR, &x, &x, 0, 0); return x; }
double ceil(double x) { x = -x; _num(N_FLOOR, &x, &x, 0, 0); return -x; }
double fabs(double x) { return x < 0 ? -x : x; }
double pow(double x, double y) { failed(_num(N_POW, &x, &y, 0, 0)); return x; }
double fmod(double x, double y) { failed(_num(N_FMOD, &x, &y, 0, 0)); return x; }
double ldexp(double x, int exponent) { failed(_num(N_SCALE, &x, &x, exponent, 0)); return x; }

double log(double x)
{
    if (x == 0) { errno = ERANGE; return -HUGE_VAL; }
    failed(_num(N_LOG, &x, &x, 0, 0));
    return x;
}

double log10(double x)
{
    if (x == 0) { errno = ERANGE; return -HUGE_VAL; }
    failed(_num(N_LOG10, &x, &x, 0, 0));
    return x;
}

double frexp(double x, int *exponent)
{
    *exponent = _num(N_SPLIT, &x, &x, 0, 0);
    return x;
}

double modf(double x, double *whole)
{
    *whole = x;
    _num(N_FIX, whole, whole, 0, 0);
    return x - *whole;
}

#define PI 3.14159265358979323846

double atan2(double y, double x)
{
    if (y == 0) return x < 0 ? PI : 0;
    if (x == 0) return y < 0 ? -PI / 2 : PI / 2;
    _num(N_ATAN2, &y, &x, 0, 0);
    return y;
}

double asin(double x)
{
    if (x > 1 || x < -1) { errno = EDOM; return 0; }
    return atan2(x, sqrt((1 - x) * (1 + x)));
}

double acos(double x)
{
    if (x > 1 || x < -1) { errno = EDOM; return 0; }
    return atan2(sqrt((1 - x) * (1 + x)), x);
}

/* sinh near 0, where the difference of e^x and e^-x would lose digits */
static double series(double x)
{
    double y = x * x, s = 1;
    int k;

    for (k = 16; k; k -= 2) s = 1 + s * y / (k * (k + 1));
    return x * s;
}

#define MOST 710.4758600739439  /* the largest whose cosh a double can have */

double cosh(double x)
{
    x = fabs(x);
    if (x > MOST) { errno = ERANGE; return HUGE_VAL; }
    x = exp(x / 2);
    return x / 2 * x + 0.5 / x / x;
}

double sinh(double x)
{
    double y = fabs(x);

    if (y < 1) return series(x);
    if (y > MOST) { errno = ERANGE; return x < 0 ? -HUGE_VAL : HUGE_VAL; }
    y = exp(y / 2);
    y = y / 2 * y - 0.5 / y / y;
    return x < 0 ? -y : y;
}

double tanh(double x)
{
    if (x > 20) return 1;
    if (x < -20) return -1;
    return sinh(x) / cosh(x);
}

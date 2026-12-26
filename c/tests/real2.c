/* floats and doubles where the compiler has to do something of its own; and math.h's errors */
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <float.h>
#include <errno.h>
#include <stdarg.h>
#include <string.h>
#define N(a) (sizeof(a) / sizeof(a)[0])
double sum(int n, ...) { va_list ap; double s = 0; va_start(ap, n); while (n--) s += va_arg(ap, double); va_end(ap); return s; }
double apply(double (*f)(double), double x) { return (*f)(x); }
float neg(float x) { return -x; }
double nothing(double x) { if (x > 1) return x; return 0; }
struct p { double x, y; } origin, corner = { 3, -4.5 };
struct p add(struct p a, struct p b) { struct p r; r.x = a.x + b.x; r.y = a.y + b.y; return r; }
static double (*table[])(double) = { sqrt, floor, fabs };
double m[2][3] = { { 1, 2, 3 }, { .5, 1.e1, 1E-2 } };
int calls;
double *where(void) { static double a[4] = { 1, 2, 3, 4 }; return &a[calls++]; }
double fact(int n) { return n < 2 ? 1 : n * fact(n - 1); }
long double wide = 1.25L;
union { float f; unsigned char b[4]; } u;
int main(void)
{
    int i, j; double d, s, *p; float f, *q; char buf[60]; unsigned long l; const double c = 1 / 3.0;
    long k = 3; unsigned w = 65535u; char ch = 'A'; unsigned char uc = 200;

    printf("%g %g\n", sum(3, 1.5, 2.5f, (double)4), apply(neg == 0 ? floor : ceil, 1.2));
    for (i = 0; i < N(table); i++) printf("%g ", table[i](6.25));
    corner = add(corner, add(corner, origin)); printf("%g %g %g\n", corner.x, corner.y, add(corner, corner).x);
    for (s = 0, i = 0; i < 2; i++) for (j = 0; j < 3; j++) s += m[i][j]; printf("%g %g\n", s, *(m[1] + 2));
    *where() += 10; (*where())++; --*where(); d = (*where())++ * 2; calls = 0; printf("%g ", d);
    for (i = 0; i < 4; i++) printf("%g ", *where()); printf("\n");
    printf("%.0f %.0f\n", fact(20), fact(30));
    d = k; d += w; d -= ch; d *= uc; printf("%.1f %.1f %.1f %.1f\n", d, k + 0.5, w * 2.0, ch / 2.f);
    i = 3; i *= 2.5; printf("%d ", i); k = 7; k /= 2.0; printf("%ld ", k); ch += 1.7; uc -= 0.5; printf("%c %d ", ch, uc); w = 1000; w *= 60.5; printf("%u\n", w);
    i = 5; printf("%g %g %g %d\n", i / 2 + 0.5, i / 2.0, (float)i / 3, (int)-2.9);
    printf("%d %d %d %d %d\n", 1.0 < 2, 0.1 + 0.2 == 0.3, 0.1f == 0.1, !0.0, 2.5 && 0.0);
    printf("%d %d\n", 1e10 > 1e9 ? 1 : 0, (int)(1 ? 2.5 : 3));
    d = i > 2 ? i : 0.5; printf("%g ", d); d = i > 7 ? i : 0.5; printf("%g\n", d);
    for (d = 0; d < 1; d += 0.25) printf("%g ", d); while (d) { d -= .5; printf("%g ", d); } do d++; while (d < 3); printf("%g\n", d);
    if (d = 0) printf("no"); else if (!d || c > 1) printf("zero %.3f\n", c);
    p = &m[0][0]; q = &f; *q = *p++ + *p; printf("%g %d %d\n", f, (int)(p - m[0]), (int)sizeof(m) / (int)sizeof(double));
    d = f = 0.1; printf("%.10f %.10f\n", d, f); d = (float)0.1 + (double)0.1f; printf("%.12g %.12g\n", d, (double)(float)(1 / 3.0));
    printf("%g %g %g\n", (double)wide, nothing(5), nothing(-5));
    printf("%d %d %g %g\n", FLT_DIG, DBL_MAX_10_EXP, FLT_EPSILON, DBL_EPSILON);
    printf("%.9g %.9g %.17g %.17g\n", FLT_MAX, FLT_MIN, DBL_MAX, DBL_MIN);
    errno = 0; d = sqrt(-1); printf("%d ", errno == EDOM); errno = 0; d = exp(1000); printf("%d %d ", errno == ERANGE, d >= DBL_MAX);
    errno = 0; d = log(0); printf("%d %d ", errno == ERANGE, d <= -DBL_MAX); errno = 0; d = pow(-8, 1.0 / 3); printf("%d ", errno == EDOM);
    errno = 0; d = acos(2); printf("%d ", errno == EDOM); errno = 0; d = pow(-10, 309); printf("%d %d ", errno == ERANGE, d <= -DBL_MAX);
    errno = 0; d = strtod("-1e400", 0); printf("%d %d ", errno == ERANGE, d <= -DBL_MAX); errno = 0; d = ldexp(1, 1024); printf("%d\n", errno == ERANGE);
    printf("%g %g %g %g\n", pow(0, 0), pow(-2, 3), pow(-2, -2), pow(0, 5));
    printf("%.10g %.10g %.10g %.10g\n", atan2(1, -1), atan2(-1, -1), atan2(0, 1), atan2(1, 0));
    printf("%s ", (sprintf(buf, "%5.1f|%-8.3e|%+.2g", 2.25, 12345.678, 0.00012345), buf)); printf("%d\n", (int)strlen(buf));
    printf("%d ", sscanf("3.5 -2e3 7", "%f %lf %d", &f, &d, &i)); printf("%g %g %d\n", f, d, i);
    l = 3000000000u; d = l; printf("%.0f %lu %lu\n", d, (unsigned long)d, (unsigned long)(d + 1.75));
    k = -70000; f = k; d = k; printf("%g %g %ld %ld\n", f, d, (long)f, (long)(d / 3));
    printf("%.3f %.3f %5s|%-7.2f|%07.2f\n", 1e-10, 999.9996, "x", -1.005, -1.5);
    f = 16777216; f += 1; printf("%.1f\n", f); s = 0; for (i = 1; i <= 100; i++) s += 1.0 / i; printf("%.15f\n", s);
    return 0;
}

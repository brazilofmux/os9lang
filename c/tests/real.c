#include <stdio.h>
#include <stdlib.h>
#include <math.h>
double half(double x) { return x / 2; }
float third(float x) { return x / 3; }
float tab[3] = { 1.5, -2, 3e10f };
double dt[] = { 1.0 / 3, 1e-300, -5 };
struct s { char c; float f; double d; } s = { 'a', 2.5f, 1e10 };
int old(f, d, i) float f; double d; int i; { return f + d + i; }
int main(void)
{
    float f = 1.5f, g;
    double d = 2.25, e, *p = dt;
    int i = 7; long l = -100000; unsigned u = 60000u; unsigned long ul = 4000000000u;
    char c = 'x';

    printf("%f %g %e\n", f, d, d);
    g = f * 3 + 1; e = d * f - 0.1;
    printf("%.10f %.17g\n", g, e);
    printf("%d %ld %u\n", (int)(d * 100), (long)(e * -1000), (unsigned)(f * 30000));
    f = i; e = l; printf("%g %g ", f, e); f = u; e = ul; printf("%g %.0f\n", f, e);
    printf("%lu\n", (unsigned long)(ul + 0.5));
    printf("%g %g\n", half(5), third(1));
    printf("%g %g %g %g %.17g %g\n", tab[0], tab[1], tab[2], dt[0], dt[1], dt[2]);
    printf("%c %g %g\n", s.c, s.f, s.d);
    printf("%d%d%d%d%d%d\n", d < e, d > 2, d == 2.25, d != 2.25, f >= g, f <= g);
    if (d) printf("yes "); if (!(d - d)) printf("zero "); printf("%d %d\n", d && f, !f);
    d += 1; d *= 2; d -= .5; d /= 3; printf("%.15g\n", d);
    f += 1; i += 1.9; i *= 1.5; c += .5; printf("%g %d %c\n", f, i, c);
    printf("%g ", d++); printf("%g ", ++d); printf("%g ", *p++); printf("%g ", (*p--)++); printf("%g ", --*p); printf("%g\n", (*p)--); printf("%g %g\n", *p, p[1]); { float *q = tab; printf("%g ", *q++); (*q++) += 2; printf("%g ", *q); --*q; printf("%g %g\n", tab[1], tab[2]); }
    printf("%g %g %g\n", -d, d > 3 ? 1 : 2.5, -f);
    printf("%d\n", old(1.5, 2.5, 3));
    printf("%.17g %.17g\n%.17g %.17g\n", sqrt(2), sin(1), exp(1), log(10));
    printf("%.17g %.17g %.17g\n", pow(2, 0.5), atan2(-1, -2), fmod(10, 3.3));
    printf("%g %g %g\n", floor(-2.5), ceil(-2.5), fabs(-2.5));
    printf("[%10.3f][%-10.2e][%010.1f][%+g][% g][%#g][%G]\n", 3.14159, 31415.9, -2.55, 1.0, 1.0, 1.0, 1e-10);
    printf("%.0f %.0f %.0f %g %g %g\n", 0.5, 1.5, 2.5, 100000.0, 1000000.0, 0.0001);
    printf("%.20f %.3f %f\n", 0.1, 1e20, 1e300);
    printf("%g %g %d\n", atof(" -12.5e-3x"), strtod("1e-320", 0), (int)sizeof(double));
    return 0;
}

#!/usr/bin/env python3
"""randomreal.py SEED [bits | text | math]: a C program that works with random floats and doubles and prints what
comes out: clang's program must print the same (run it with -ffp-contract=off).
  bits: each operation and conversion, and the results' bits
  text: printf, strtod and scanf       math: math.h, to 13 digits"""
import math, random, struct, sys
seed = int(sys.argv[1]); kind = sys.argv[2] if len(sys.argv) > 2 else "bits"; R = random.Random(seed * 31 + len(kind))
d2b = lambda x: struct.unpack(">Q", struct.pack(">d", x))[0]
b2d = lambda b: struct.unpack(">d", struct.pack(">Q", b))[0]
b2f = lambda b: struct.unpack(">f", struct.pack(">I", b))[0]
def f(x):
    try: return struct.unpack(">f", struct.pack(">f", x))[0]
    except OverflowError: return math.inf
def double():
    k = R.randrange(12)
    if k == 0: return float(R.randrange(-20, 20))
    if k == 1: return b2d(R.getrandbits(R.randrange(1, 53)) | R.getrandbits(1) << 63)         # subnormal
    if k == 2: return b2d(R.randrange(1, 2046) << 52 | (0xFFFFFFFFFFFFF >> R.randrange(53) << R.randrange(3) & 0xFFFFFFFFFFFFF))
    if k == 3: return R.uniform(-1e9, 1e9)
    if k == 4: return b2d(R.getrandbits(1) << 63 | R.randrange(1, 2047) << 52 | R.getrandbits(52))
    return b2d(R.getrandbits(1) << 63 | R.randrange(1023 - 60, 1023 + 60) << 52 | (R.getrandbits(52) if k < 9 else R.getrandbits(6) << R.randrange(46)))
def single():
    k = R.randrange(10)
    if k == 0: return float(R.randrange(-20, 20))
    if k == 1: return b2f(R.getrandbits(R.randrange(1, 24)) | R.getrandbits(1) << 31)
    if k == 2: return b2f(R.getrandbits(1) << 31 | R.randrange(1, 255) << 23 | R.getrandbits(23))
    return b2f(R.getrandbits(1) << 31 | R.randrange(127 - 26, 127 + 26) << 23 | (R.getrandbits(23) if k < 7 else R.getrandbits(5) << R.randrange(18)))
near = lambda x, g, m: x if R.random() > .25 else m(x * (1 + R.randrange(-3, 4) * 2.0 ** -R.randrange(20, 53)) * R.choice((1, 1, 1, -1, -1, 2, .5)))
out = print
out('''#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
static void bits(void *p, int n)
{
    unsigned char b[8];
    int k;
    memcpy(b, p, n);
#ifdef OS9
    for (k = 0; k < n; k++) printf("%02x", b[k]);
#else
    for (k = n; k--; ) printf("%02x", b[k]);
#endif
    printf(" ");
}
static void pd(double x) { if (x == 0) x = 0 * 0.0; bits(&x, 8); }
static double z(double x) { return x == 0 ? 0 * 0.0 : x; }    /* (we have no -0) */
static void pf(float x) { if (x == 0) x = 0 * 0.0f; bits(&x, 4); }''')
nparts = 0
def part(what):
    """another function: one may not be larger than a page"""
    global nparts
    if nparts: out("}")
    nparts += 1; out(f"static void part{nparts}(void)\n{{\n    {what}")
def end(): out("}\nint main(void)\n{\n" + "".join(f"    part{k + 1}();\n" for k in range(nparts)) + "    return 0;\n}")
num = lambda x, s="": repr(x or 0.0) + s
if kind == "bits":
    N = 90; D, F, L = [], [], []
    ok = lambda x, m: abs(x) <= m
    while len(D) < N:
        a = double(); b = near(a, double, float) if R.random() < .3 else double()
        if R.random() < .2:             # the product or the quotient is a subnormal number
            a = b2d(R.randrange(200, 1000) << 52 | R.getrandbits(52)); b = b2d((1023 - (d2b(a) >> 52) + R.randrange(-52, 4) if R.random() < .5 else (d2b(a) >> 52) + 1023 + R.randrange(-3, 52)) % 2047 << 52 | R.getrandbits(52))
        if ok(a, 1.7e308) and ok(b, 1.7e308): D.append((a, b))
    while len(F) < N:
        a = single(); b = near(a, single, f) if R.random() < .3 else single()
        if R.random() < .2:
            a = b2f(R.randrange(20, 126) << 23 | R.getrandbits(23)); b = f(R.uniform(1, 2) * 2.0 ** -R.randrange(125, 151) / a) if R.random() < .5 else f(a * R.uniform(1, 2) * 2.0 ** R.randrange(125, 150))
        if ok(a, 3.4e38) and ok(b, 3.4e38): F.append((a, b))
    def mask(a, b, top, g):
        m = 0
        for k, r in enumerate((lambda: a + b, lambda: a - b, lambda: a * b, lambda: a / b)):
            try: v = g(r())
            except (ZeroDivisionError, OverflowError): continue
            if abs(v) < math.inf: m |= 1 << k
        if abs(f(a)) < math.inf: m |= 16
        if abs(a) < 2147483000: m |= 32
        if 0 <= a < 4294967000: m |= 64
        return m
    out("static struct { double a, b; int m; } d[] = {\n" + ",\n".join(f"{{ {num(a)}, {num(b)}, {mask(a, b, 0, float)} }}" for a, b in D) + " };")
    out("static struct { float a, b; int m; } f[] = {\n" + ",\n".join(f"{{ {num(a, 'f')}, {num(b, 'f')}, {mask(a, b, 0, f)} }}" for a, b in F) + " };")
    L = [R.getrandbits(32) >> R.randrange(32) for _ in range(60)] + [0, 0xFFFFFFFF, 0x80000000, 0x7FFFFFFF]
    out("static unsigned long l[] = { " + ", ".join(f"{x}u" for x in L) + " };")
    out('''#ifdef OS9
#define LONG long
#else
#define LONG int
#endif
int main(void)
{
    int k, m;
    double x, y;
    float u, v;
    for (k = 0; k < sizeof d / sizeof d[0]; k++) {
        x = d[k].a; y = d[k].b; m = d[k].m;
        pd(x); pd(y);
        if (m & 1) pd(x + y);
        if (m & 2) pd(x - y);
        if (m & 4) pd(x * y);
        if (m & 8) pd(x / y);
        if (m & 16) pf(x);
        if (m & 32) printf("%ld ", (long)x);
        if (m & 64) printf("%lu ", (unsigned long)x);
        pd(-x);
        printf("%d%d%d%d%d%d%d\\n", x < y, x <= y, x > y, x >= y, x == y, x != y, !x);
    }
    for (k = 0; k < sizeof f / sizeof f[0]; k++) {
        u = f[k].a; v = f[k].b; m = f[k].m;
        pf(u); pf(v);
        if (m & 1) pf(u + v);
        if (m & 2) pf(u - v);
        if (m & 4) pf(u * v);
        if (m & 8) pf(u / v);
        pd(u);
        if (m & 32) printf("%ld ", (long)u);
        if (m & 64) printf("%lu ", (unsigned long)u);
        pf(-u);
        printf("%d%d%d%d%d%d%d\\n", u < v, u <= v, u > v, u >= v, u == v, u != v, !u);
    }
    for (k = 0; k < sizeof l / sizeof l[0]; k++) {
        pd((unsigned LONG)l[k]); pd((LONG)l[k]); pf((unsigned LONG)l[k]); pf((LONG)l[k]); printf("\\n");
    }
    return 0;
}''')
elif kind == "text":
    for i in range(110):
        if i % 20 == 0: part("double x; char *e;")
        x = double(); k = R.randrange(7)
        if k == 0: x = round(R.uniform(-100, 100), R.randrange(5))
        if k == 1: x = R.randrange(-40, 40) / 8
        x = x or 0.0; w = R.choice(("", "", str(R.randrange(1, 30)))); p = R.choice(("", f".{R.randrange(18)}", f".{R.randrange(4)}", f".{R.randrange(60)}"))
        fl = "".join(c for c in "-+ #0" if R.random() < .15); c = R.choice("eEfgGfg")
        if c == "f" and abs(x) > 1e60 and R.random() < .8: c = "e"
        t = R.choice((repr(x), f"{x:.{R.randrange(1, 30)}e}", str(R.getrandbits(R.randrange(4, 120))), f"{R.getrandbits(70)}.{R.getrandbits(R.randrange(1, 90))}e{R.randrange(-340, 280)}",
                      f".{R.getrandbits(40)}", f"{R.randrange(100)}.", f" +{x:.3f}abc", "1e", "e5", f"0.000{R.getrandbits(20)}E-{R.randrange(12)}+"))
        out(f'    printf("[%{fl}{w}{p}{c}]", {num(x)}); x = strtod("{t}", &e); pd(x); printf("%s\\n", e);')
    part("double x; float g; int n;")
    for _ in range(14):
        a, b, c = double(), f(R.uniform(-1000, 1000)), R.randrange(1000)
        s = f"{a!r} {b!r},{c} {R.choice(('-', '+', ''))}{R.randrange(10000)}.{R.randrange(100)}x"; w = R.randrange(1, 9)
        out(f'    n = sscanf("{s}", "%lf%f,%d%{w}lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\\n");')
        out(f'    n = sscanf("{s}", "%lf", &x); printf("%d ", n); pd(x); printf("\\n");')
    end()
else:
    def show(e): out(f'    printf("%.13g ", z({e}));')
    for i in range(26):
        if i % 6 == 0: part("double x, y; int k;")
        x = R.choice((R.uniform(-1, 1), R.uniform(-10, 10), R.uniform(-1000, 1000), R.randrange(-10, 11) / 2, R.uniform(-1, 1) * 10.0 ** R.randrange(-20, 1))); a = abs(x)
        out(f"    x = {num(x)};")
        for g in ("sin", "cos", "tan", "atan", "floor", "ceil", "fabs") + (("asin", "acos") if a <= 1 else ()) + (("exp", "sinh", "cosh", "tanh") if a < 700 else ()):
            if g in ("sin", "cos", "tan") and a > 1 and abs(math.remainder(x, math.pi / 2)) < 1e-3: continue
            show(f"{g}(x)")
        out(f'    printf("%.13g ", z(modf(x, &y))); printf("%g ", z(y)); printf("%.13g ", z(frexp(x, &k))); printf("%d ", k); printf("%.13g\\n", z(ldexp(x, {R.randrange(-40, 40)})));')
        if a:
            y = R.choice((R.uniform(-20, 20), R.randrange(-30, 30), R.uniform(-1, 1)))
            for g in ("sqrt", "log", "log10") if abs(a - 1) > 1e-3 else ("sqrt",): show(f"{g}({num(a)})")
            if abs(y * math.log(a)) < 600: show(f"pow({num(a)}, {num(float(y))})")
            z = R.uniform(-5, 5) * 10.0 ** R.randrange(-3, 6)
            show(f"atan2({num(z)}, x)"); show(f"fmod({num(z)}, x)"); show(f"fmod({num(z * 1e30)}, {num(a)})")
            out('    printf("\\n");')
    end()

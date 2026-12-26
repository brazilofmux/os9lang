#!/usr/bin/env python3
"""coef.py: the tables of engine/funcs.asm, on standard output. Each polynomial goes
through its function at the Chebyshev points of the interval, which is close to the
best there is; the largest error found is printed beside it."""
from decimal import Decimal as D, getcontext
import math
getcontext().prec = 60
def series(z, term):
    s = D(0); n = 0
    while True:
        t = term(n) * z ** n; s += t; n += 1
        if abs(t) < D(10) ** -50 and n > 3: return s
fact = lambda n: D(math.factorial(n))
sinz = lambda z: series(z, lambda n: (-1) ** n / fact(2 * n + 1))       # sin r / r, z = r^2
cosz = lambda z: series(z, lambda n: (-1) ** n / fact(2 * n))
atnz = lambda z: series(z, lambda n: D((-1) ** n) / (2 * n + 1))        # atn t / t
logz = lambda z: series(z, lambda n: D(1) / (2 * n + 1))                # ln m / 2f, f = (m-1)/(m+1)
two = lambda r: (r * D(2).ln()).exp()
def cheb(k, n):                           # cos((2k+1) pi / 2(n+1)), good enough from a float
    return D(math.cos((2 * k + 1) * math.pi / (2 * n + 2)))
def fit(f, top, n, low=0):
    x = [low + (top - low) * (1 + cheb(k, n)) / 2 for k in range(n + 1)]
    a = [[v ** j for j in range(n + 1)] + [f(v)] for v in x]
    for i in range(n + 1):
        p = max(range(i, n + 1), key=lambda r: abs(a[r][i])); a[i], a[p] = a[p], a[i]
        for r in range(n + 1):
            if r != i: m = a[r][i] / a[i][i]; a[r] = [u - m * v for u, v in zip(a[r], a[i])]
    c = [a[i][-1] / a[i][i] for i in range(n + 1)]
    e = max(abs(sum(c[j] * v ** j for j in range(n + 1)) - f(v)) for v in (low + (top - low) * k / 401 for k in range(1, 402)))
    return c, e
def table(name, f, top, n, one, note, low=0):
    """the coefficients' sizes, highest first, times one"""
    c, e = fit(f, D(top), n, D(low))
    print(f"* {note}: error 2^{math.log2(float(e)):.1f}\n{name:8}fcb     {n}")
    for v in reversed(c): print("        fqb     $%08X" % min(int(abs(v) * one + D('.5')), 2 ** 32 - 1))
    signs = "".join("-+"[v > 0] for v in c); print("* signs, the lowest first: " + signs)
Q31, Q32 = 2 ** 31, 2 ** 32
table("t_sin", sinz, "0.6169", 4, Q31, "sin r / r in r^2 to (pi/4)^2")
table("t_cos", cosz, "0.6169", 4, Q31, "cos r in r^2")
table("t_atn", atnz, "0.17158", 6, Q31, "atn t / t in t^2 to tan(pi/8)^2")
table("t_exp", two, "0.5", 7, Q31, "2^r from -1/2 to 1/2", "-0.5")
table("t_log", logz, "0.029438", 4, Q31, "ln m / 2f in f^2, f = (m-1)/(m+1)")
pi = D("3.14159265358979323846264338327950288419716939937510582097494459230781640628620899862803482534211706798")
getcontext().prec = 110
ln2 = D(2).ln()
def num(name, v, note):
    e = 0
    while v >= 2: v /= 2; e += 1
    while v < 1: v *= 2; e -= 1
    print(f"{name:8}fdb     SBIAS{e:+d}         {note}\n        fqb     $%08X" % int(v * Q31 + D('.5')))
num("k_pio2", pi / 2, "pi/2"); num("k_pio4", pi / 4, "pi/4")
t = int(1 / ln2 * 2 ** 47 + D(".5")); print("k_l2e   fdb     $%04X,$%04X,$%04X  1/ln 2 * 2^47" % (t >> 32, t >> 16 & 65535, t & 65535))
hi = D(int(ln2 * 2 ** 20)) / 2 ** 20; num("k_ln2h", hi, "ln 2, its first 20 bits"); num("k_ln2l", ln2 - hi, "and the rest")
t = int(2 / pi * 2 ** 240)
b = bytes(5) + t.to_bytes(30, "big")
print("* 2/pi, after 40 bits of 0"); print("k_2opi" + "\n".join(("  " if i == 0 else "        ") + "fcb     " + ",".join("$%02X" % x for x in b[i:i + 8]) for i in range(0, len(b), 8)))

#!/usr/bin/env python3
"""coefd.py: the tables of ../engine/dfuncs.asm, on standard output: as coef.py makes those
of SINGLE's, with 64 bits."""
from decimal import Decimal as D, getcontext
import math, os, sys
sys.dont_write_bytecode = True
sys.stdout = open(os.devnull, "w")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from coef import fit, sinz, cosz, atnz, logz, two
sys.stdout = sys.__stdout__
getcontext().prec = 80
def words(v, k=4): return ",".join("$%04X" % (v >> 16 * i & 65535) for i in range(k - 1, -1, -1))
def table(name, f, top, n, minus, note):
    for n in range(4, n + 1):                 # no more terms than 64 bits have use for
        c, e = fit(f, D(top), n)
        if e < D(2) ** -67: break
    print(f"* {note}: error 2^{math.log2(float(e)):.1f}\n{name:8}fcb     {n},{minus}")
    for k, v in reversed(list(enumerate(c))):
        assert (v < 0) == bool(minus and k % 2), (name, k, v)
        print("        fdb     " + words(min(int(abs(v) * 2 ** 63 + D('.5')), 2 ** 64 - 1)))
table("t_dsin", sinz, "0.61686", 9, 1, "sin r / r in r^2 to (pi/4)^2")
table("t_dcos", cosz, "0.61686", 10, 1, "cos r in r^2")
table("t_datn", atnz, "0.171573", 20, 1, "atn t / t in t^2 to tan(pi/8)^2")
table("t_dexp", two, "1", 15, 0, "2^f from 0 to 1")
table("t_dlog", logz, "0.0294373", 11, 0, "ln m / 2s in s^2, s = (m-1)/(m+1)")
getcontext().prec = 420
def arctan(n):
    x = D(1) / n; s = t = x; k = 1
    while abs(t) > D(10) ** -415: t = -t / (n * n); k += 2; s += t / k
    return s
pi = 4 * (4 * arctan(5) - arctan(239)); ln2 = D(2).ln()
def num(name, v, note):
    e = 0
    while v >= 2: v /= 2; e += 1
    while v < 1: v *= 2; e -= 1
    print(f"{name:8}fdb     EBIAS{e:+d}         {note}\n        fdb     " + words(int(v * 2 ** 63 + D('.5'))))
num("d_pio2", pi / 2, "pi/2"); num("d_pio4", pi / 4, "pi/4"); num("d_ln2", ln2, "ln 2"); num("d_one", D(1), "1")
num("d_tan8", D(2).sqrt() - 1, "tan(pi/8)")
print("d_rt2   fdb     " + words(int(D(2).sqrt() * 2 ** 63)) + "  the root of 2")
t = int(1 / ln2 * 2 ** 127); print("d_l2e   fdb     " + words(t >> 64) + "  1/ln 2, 128 bits\n        fdb     " + words(t & 2 ** 64 - 1))
t = int(2 / pi * 2 ** 1176); b = bytes(13) + t.to_bytes(147, "big")
print("* 2/pi, after 104 bits of 0"); print("d_2opi" + "\n".join(("  " if i == 0 else "        ") + "fcb     " + ",".join("$%02X" % x for x in b[i:i + 8]) for i in range(0, len(b), 8)))

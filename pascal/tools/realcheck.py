#!/usr/bin/env python3
"""realcheck.py make SEED N FILE     operations for tests/real/realops.pas
   realcheck.py check FILE OUT       its output against exact results"""
import sys, random, math, struct
from decimal import Decimal, ROUND_HALF_UP, getcontext
getcontext().prec = 1200; getcontext().Emax = 99999; getcontext().Emin = -99999
F = lambda b: struct.unpack(">d", struct.pack(">Q", b))[0]
B = lambda x: struct.unpack(">Q", struct.pack(">d", x))[0]
def e17(x, n=17):
    if x == 0: return " 0." + "0" * (n - 1) + "e+00"
    d = abs(Decimal(x)); e = d.adjusted()
    m = (d.scaleb(-e)).quantize(Decimal(1).scaleb(1 - n), ROUND_HALF_UP)
    if m >= 10: m = (m / 10).quantize(Decimal(1).scaleb(1 - n), ROUND_HALF_UP); e += 1
    return ("-" if x < 0 else " ") + str(m) + "e%s%02d" % ("-" if e < 0 else "+", abs(e))
def wr(x, w):                      # p7's write(x: w)
    n = max(1, w - 7); s = e17(x, n + 1)
    if len(s.split("e")[1]) > 3 and n > 1: s = e17(x, n)
    return s.rjust(w)
def fx(x, w, d):
    q = abs(Decimal(x)).quantize(Decimal(1).scaleb(-d), ROUND_HALF_UP)
    return (("-" if x < 0 and q != 0 else "") + str(q)).rjust(w)
def rnd(r):
    k = r.randrange(9)
    if k == 0: return float(r.randint(-40, 40))
    if k == 1: return r.randint(-40000, 40000) / 2 ** r.randrange(12)
    if k == 2: return F(r.getrandbits(1) << 63 | r.randint(1000, 1046) << 52 | r.getrandbits(52))
    if k == 3: return F(r.getrandbits(1) << 63 | r.randint(1, 2046) << 52 | r.getrandbits(52))
    if k == 4: return F(r.getrandbits(1) << 63 | r.getrandbits(r.randint(1, 52)))
    if k == 5: return F(r.randint(1010, 1035) << 52 | (2 ** 52 - 1) ^ (1 << r.randrange(52)))
    if k == 6: return F(r.randint(1010, 1035) << 52 | (1 << r.randrange(52)))
    return round(r.uniform(-1000, 1000), r.randrange(6))
def res(o, x, y):
    if o == 0: return x + y
    if o == 1: return x - y
    if o == 2: return x * y
    if o == 3: return x / y
    if o == 4: return math.sqrt(x)
    return {8: math.sin, 9: math.cos, 10: math.exp, 11: math.log, 12: math.atan, 13: lambda v: v * v}[o](x)
a = sys.argv
if a[1] == "make":
    r = random.Random(int(a[2])); n = 0
    with open(a[4], "w") as f:
        while n < int(a[3]):
            o = r.choice([0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 5, 6, 7, 7, 8, 9, 10, 11, 12, 13]); x, y = rnd(r), rnd(r)
            if o < 6 and r.random() < .3 and 0 < abs(x) < 1e300: y = F(B(x) ^ r.getrandbits(r.randint(1, 54)))
            if o == 1 and r.random() < .1: y = x
            if o == 5 and r.random() < .3: y = r.choice([x, -x])
            if o in (4, 11): x = abs(x)
            if o == 6: x = r.choice([r.uniform(-32768.4, 32767.4), r.randint(-32767, 32766) + .5, r.uniform(-1, 1), math.nextafter(.5, 0)])
            if o == 7 and abs(x) > 1e20: x = 1 / x
            if o in (8, 9): x = r.choice([r.uniform(-7, 7), r.uniform(-1e5, 1e5), r.randint(1, 900) * math.pi / 4, x if abs(x) < 1e9 else 1.0])
            if o == 10: x = r.choice([r.uniform(-740, 709), r.uniform(-1, 1)])
            try:
                if o not in (5, 6, 7) and not math.isfinite(res(o, x, y)): continue
            except (ZeroDivisionError, ValueError, OverflowError): continue
            f.write(f"{o} {x!r} {y!r}\n"); n += 1
else:
    bad = n = 0; worst = {}
    L = open(a[2]).read().split("\n")[:-1]; O = open(a[3]).read().replace("\r", "\n").split("\n")[:-1]
    if len(L) != len(O): print(f"{len(L)} operations, {len(O)} results"); bad = 1
    for l, got in zip(L, O):
        o, x, y = l.split(); o, x, y = int(o), float(x), float(y); n += 1
        if o == 5: want = "%d%d%d%d" % (x < y, x == y, x > y, x <= y)
        elif o == 6:
            q = abs(x); k = math.floor(q) + (q - math.floor(q) >= .5); want = f"{k if x > 0 else -k} {math.trunc(x)}"
        elif o == 7: want = fx(x, 12, 5) + " " + wr(y, 9)
        else:
            v = res(o, x, y); want = wr(v, 24)
            if 8 <= o <= 12 and got != want:
                u = abs(float(got) - v) / math.ulp(v); worst[o] = max(worst.get(o, 0), u)
                if u <= 1: continue
        if got != want: bad += 1; print(f"{l}\n   want {want}\n   got  {got}") if bad < 12 else None
    print(f"{n} operations, {bad} wrong; units in the last place, sin cos exp ln arctan: "
          + " ".join("%g" % worst.get(k, 0) for k in range(8, 13))); sys.exit(bad > 0)

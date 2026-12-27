#!/usr/bin/env python3
"""randomnum.py SEED [LINES [REAL]]: random arithmetic with long integers and floats: a program, and on stderr what it must print, as Python
has it. REAL=1: also the functions of real numbers, where the last figure may differ (compare those with --near GOT EXPECTED)."""
import math, random, sys
def near(a, b):
    bad = 0
    x, y = open(a).read().split("\n"), open(b).read().split("\n")
    if len(x) != len(y): print("lines:", len(x), len(y)); bad = 1
    for i, (p, q) in enumerate(zip(x, y)):
        if p == q: continue
        try:
            if "." in p and "." in q and abs(float(p) - float(q)) <= 2 * math.ulp(float(q)): continue
        except ValueError: pass
        print(i + 1, p[:100], "not", q[:100]); bad = 1
    sys.exit(bad)
if sys.argv[1] == "--near": near(*sys.argv[2:4])
R = random.Random(int(sys.argv[1])); N = int(sys.argv[2]) if len(sys.argv) > 2 else 60; REAL = len(sys.argv) > 3
class Bad(Exception): pass
def integer():
    k = R.random()
    if k < .3: return R.randrange(-40, 40)
    if k < .45: return R.choice([-1, 1]) * (2 ** R.choice([14, 15, 16, 31, 32, 48, 53, 63, 64, 80, 128]) + R.randrange(-2, 3))
    n = R.choice([1, 2, 2, 3, 4, 5, 8, 33, 40]) if k < .95 else R.randrange(60, 90); v = 0
    for i in range(n): v = v << 16 | R.choice([0, 0xffff, 0x8000, 0x7fff, 1, 0xfffe] + [R.randrange(65536)] * 6)
    return v * R.choice([-1, 1])
def real():
    k = R.random()
    if k < .3: return R.randrange(-40, 40) / R.choice([1, 2, 4, 8, 10])
    if k < .6: return R.uniform(-1000, 1000)
    if k < .7: return float(R.randrange(-2 ** 53, 2 ** 53)) + 0.0
    if k < .75: return R.choice([1.7976931348623157e308, 2.0 ** 1023, 2.0 ** 1022, -2.0 ** 1023, 2.2250738585072014e-308, 5e-324, 1e-310, 2.0 ** 53, 2.0 ** 53 - 1, 4294967296.0])
    return R.choice([-1, 1]) * math.ldexp(R.uniform(.5, 1), R.randrange(-1060, 1024) if k < .85 else R.randrange(-60, 200))
def num(): return integer() if R.random() < .7 else real()
def fl(x):
    try: return float(x)
    except OverflowError: raise Bad
def out(v):
    if v is None: return "nil"
    if v is True: return "t"
    if isinstance(v, int): return str(v)
    if v != v or math.isinf(v): raise Bad
    if v == 0: return "0.0"
    f = "%.16e" % v; s = repr(v)        # as many figures as Python has, but written as C's %g does with that many, or 15
    d = s.partition("e")[0].replace("-", "").replace(".", "").strip("0") or "0"
    p = max(len(d), 15) if abs(v) >= 1e-292 else len(d)
    s = "%.*g" % (p, v); m, _, e = s.partition("e")
    if "." not in m: m += ".0"
    return m + ("e%d" % int(e) if e else "")
def lit(v):
    if isinstance(v, int) and R.random() < .2:
        c, f = R.choice([("x", "x"), ("b", "b"), ("o", "o")]); return "#" + c + format(v, f)
    return out(v) if isinstance(v, float) else str(v)
def mixed(a, b, f): return f(a, b) if isinstance(a, int) and isinstance(b, int) else f(fl(a), fl(b))
def quot(a, b):
    if b == 0: raise Bad
    if isinstance(a, int) and isinstance(b, int):
        if a % b == 0: return a // b
        return fl_div(a, b)
    x, y = fl(a), fl(b)
    return x / y
def fl_div(a, b):
    try: return a / b
    except OverflowError: raise Bad
OPS = {"+": lambda a, b: mixed(a, b, lambda x, y: x + y), "-": lambda a, b: mixed(a, b, lambda x, y: x - y), "*": lambda a, b: mixed(a, b, lambda x, y: x * y),
    "<": lambda a, b: a < b or None, ">": lambda a, b: a > b or None, "<=": lambda a, b: a <= b or None, ">=": lambda a, b: a >= b or None, "=": lambda a, b: a == b or None,
    "/=": lambda a, b: a != b or None, "eql": lambda a, b: (type(a) is type(b) and a == b) or None, "quotient": quot}
def idiv(f):
    def g(a, b):
        if not isinstance(a, int) or not isinstance(b, int) or b == 0: raise Bad
        return f(a, b)
    return g
OPS.update({"div": idiv(lambda a, b: a // b), "mod": idiv(lambda a, b: a % b), "gcd": lambda a, b: math.gcd(a, b) if type(a) is type(b) is int else bad(), "lcm": lambda a, b: math.lcm(a, b) if type(a) is type(b) is int else bad()})
def bad(): raise Bad
ONE = {"-": lambda a: -a, "abs": abs, "float": fl, "floor": math.floor, "ceiling": math.ceil, "truncate": math.trunc, "round": round,
    "isqrt": lambda a: math.isqrt(a) if isinstance(a, int) and a >= 0 else bad(), "integerp": lambda a: isinstance(a, int) or None}
def root(a):
    if a < 0: raise Bad
    if isinstance(a, int):
        r = math.isqrt(a)
        if r * r == a: return r
        if a < 2 ** 53: return math.sqrt(a)                 # (Python rounds twice)
        import fractions
        s = math.isqrt(a << 400); return fl_div(2 * s + 1, 2 ** 201)
    return math.sqrt(a)
FUN = {"exp": math.exp, "log": math.log, "sin": math.sin, "cos": math.cos, "tan": math.tan, "atan": math.atan, "sinh": math.sinh, "cosh": math.cosh, "tanh": math.tanh, "atanh": math.atanh}
n = 0
while n < N:
    try:
        k = R.random()
        if REAL and k < .5:
            o = R.choice(list(FUN)); a = R.choice([R.uniform(-1, 1), R.uniform(-.01, .01), R.uniform(-20, 20), R.uniform(0, 700), R.randrange(-5, 9)])
            if o in ("sinh", "cosh", "exp") and abs(a) > 700 or o in ("sin", "cos", "tan") and abs(a) > 100: raise Bad
            s = "(%s %s)" % (o, lit(a)); v = float(FUN[o](a))
        elif REAL and k < .6: a, b = R.uniform(0, 50), R.uniform(-9, 9); s = "(expt %s %s)" % (lit(a), lit(b)); v = a ** b
        elif REAL and k < .7: a, b = R.uniform(-9, 9), R.uniform(-9, 9); s = "(atan2 %s %s)" % (lit(a), lit(b)); v = math.atan2(a, b)
        elif k < .75:
            a, b = num(), num()
            if R.random() < .2: b = a if R.random() < .5 else fl(a)
            o = R.choice(list(OPS) + ["+", "-", "*", "div", "mod", "quotient"] * 3); s = "(%s %s %s)" % (o, lit(a), lit(b)); v = OPS[o](a, b)
        elif k < .9: a = num(); o = R.choice(list(ONE)); s = "(%s %s)" % (o, lit(a)); v = ONE[o](a)
        elif k < .95: a = num(); s = "(sqrt %s)" % lit(a); v = root(a)
        elif k < .98: a, b = R.randrange(-300, 300), R.randrange(60); s = "(expt %d %d)" % (a, b); v = a ** b
        else: a = num(); s = '(parse-number "%s")' % lit(a); v = a
        r = out(v)
    except (Bad, ValueError, OverflowError, ZeroDivisionError): continue
    if len(s) > 1500 or 'parse' in s and len(s) > 250: continue
    print("(print %s)" % s); sys.stderr.write(r + "\n"); n += 1

#!/usr/bin/env python3
"""fn.py make FOLDER N [SEED]: N programs for each function of SINGLEs, 100 arguments
each; they print how far F(X) is from the SINGLE nearest to the truth, which shows all
of its 32 bits.  fn.py check FOLDER GOT: the worst error, in units of 2^-32 of the value
(a SINGLE's last bit is 256 to 512 of them), and how often a stored result would not
be the nearest SINGLE."""
import math, random, struct, sys
from fractions import Fraction
single = lambda v: struct.unpack('>f', struct.pack('>f', v))[0]
def ulp(v): return 2.0 ** (math.frexp(v)[1] - 24)
SMALL = lambda r: r.choice((r.uniform(-.8, .8), r.uniform(-7, 7), r.gauss(0, 1) * 10 ** r.uniform(-4, 0)))
WIDE = lambda r: r.choice((r.uniform(-400, 400), r.uniform(-4e4, 4e4), r.gauss(0, 1) * 10 ** r.uniform(3, 30), round(r.uniform(-60, 60)) * math.pi / 2))
POS = lambda r: r.choice((r.uniform(0, 3), r.uniform(.9, 1.1), 10 ** r.uniform(-37, 37)))
SETS = {'sin': ('SIN', math.sin, SMALL), 'sinw': ('SIN', math.sin, WIDE), 'cos': ('COS', math.cos, SMALL), 'cosw': ('COS', math.cos, WIDE),
        'tan': ('TAN', math.tan, SMALL), 'atn': ('ATN', math.atan, lambda r: r.choice((r.uniform(-1.5, 1.5), r.uniform(-9, 9), r.gauss(0, 1) * 10 ** r.uniform(-6, 9)))),
        'exp': ('EXP', math.exp, lambda r: r.choice((r.uniform(-1, 1), r.uniform(-60, 60), r.gauss(0, 1) * 10 ** r.uniform(-5, 0)))),
        'log': ('LOG', math.log, POS), 'sqr': ('SQR', math.sqrt, POS)}
def args(name, k, seed=1):
    r = random.Random(f'{name} {k} {seed}'); f, g, h = SETS[name]; out = []
    while len(out) < 100:
        x = single(h(r))
        if x and abs(x) > 1e-37 and 1e-30 < abs(g(x)) < 1e30: out.append(x)
    return out
if sys.argv[1] == 'make':
    for name in SETS:
        for k in range(int(sys.argv[3])):
            f, g, _ = SETS[name]; o = []
            for x in args(name, k):
                y = single(g(x)); e = -math.frexp(y)[1]        # scaled in two steps: 2^(32+e)
                o.append(f"X = {x!r}: Y = {y!r}: PRINT ({f}(X) - Y) * 2 ^ {32 + e >> 1} * 2 ^ {32 + e - (32 + e >> 1)}")
            open(f'{sys.argv[2]}/{name}{k}.bas', 'w').write('\n'.join(o).replace('e+', 'E+').replace('e-', 'E-') + '\n'); open(f'{sys.argv[2]}/{name}{k}.exp', 'w').write('')
else:
    import glob
    for name in SETS:
        g = SETS[name][1]; worst = n = miss = 0; at = None
        for k in range(len(glob.glob(f'{sys.argv[2]}/{name}[0-9]*.bas'))):
            got = open(f'{sys.argv[3]}/{name}{k}.got').read().split('\n')
            for x, l in zip(args(name, k), got):
                y = g(x); s = single(y); u = 2.0 ** (math.frexp(s)[1] - 32); n += 1
                d = float(l); true = (y - s) / u; e = abs(d - true)
                miss += abs(d) > 128 * (1 + 1e-6) if math.frexp(s)[0] not in (.5, -.5) else 0
                if e > worst: worst, at = e, x
        print(f'{name:5} {n} values: at most {worst:.2f} units off, at {at!r}; {miss} would not be stored as the nearest SINGLE')

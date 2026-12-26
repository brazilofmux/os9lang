#!/usr/bin/env python3
"""dbl.py FOLDER N [SEED]: N programs, d0.bas ..., of DOUBLE functions and of numbers as
text, and what they must print. A function's line is how far it is from the DOUBLE next to
the truth: 0, or it says so. tools/test.sh counts a program with one such as failed."""
import random, struct, sys
from decimal import Decimal as D, getcontext, ROUND_HALF_EVEN, ROUND_HALF_UP
getcontext().prec = 60
def atan1(x):                                  # |x| <= 1
    k = 0
    while abs(x) > D('.05'): x = x / (1 + (1 + x * x).sqrt()); k += 1
    s = t = x; n = 1
    while t and abs(t) > abs(x) * D(10) ** -58: t = -t * x * x; n += 2; s += t / n
    return s * 2 ** k
PI = 4 * atan1(D(1))
def atn(x): return atan1(x) if abs(x) <= 1 else (PI / 2).copy_sign(x) - atan1(1 / x)
def trig(x, k):
    getcontext().prec = 60 + max(0, x.adjusted()); p = PI if x.adjusted() < 1 else pilong(); x = x % (2 * p); getcontext().prec = 60
    t = s = x if k else D(1); n = k
    while abs(t) > D(10) ** -70: t = -t * x * x / ((n + 1) * (n + 2)); n += 2; s += t
    return s
_pi = {}
def pilong():
    p = getcontext().prec
    if p not in _pi:
        def a(n):
            x = D(1) / n; s = t = x; k = 1
            while abs(t) > D(10) ** -(p + 3): t = -t / (n * n); k += 2; s += t / k
            return s
        _pi[p] = 4 * (4 * a(5) - a(239))
    return _pi[p]
F = dict(SIN=lambda x: trig(x, 1), COS=lambda x: trig(x, 0), TAN=lambda x: trig(x, 1) / trig(x, 0), ATN=atn, EXP=lambda x: x.exp(), LOG=lambda x: x.ln(), SQR=lambda x: x.sqrt())
def lit(v): return repr(v).upper().replace('E', 'D') + ('' if 'e' in repr(v) else '#')
def near(d): return float(d)                    # Python rounds this once
def show(v, p, e_):
    if v == 0: return ' 0 '
    x = D(abs(v)); e = x.adjusted() + 1
    n = int((x * D(10) ** (p - e)).quantize(D(1), ROUND_HALF_UP if p == 7 else ROUND_HALF_EVEN))
    if n == 10 ** p: n //= 10; e += 1
    d = str(n).rstrip('0'); s = '-' if v < 0 else ' '
    if e <= p and len(d) - e <= p:
        if e <= 0: return s + '.' + '0' * -e + d + ' '
        return s + (d.ljust(e, '0') if len(d) <= e else d[:e] + '.' + d[e:]) + ' '
    return s + d[0] + ('.' + d[1:] if len(d) > 1 else '') + e_ + '%+03d ' % (e - 1)
def single(v): return struct.unpack('>f', struct.pack('>f', v))[0]
R = random.Random(int(sys.argv[3]) if len(sys.argv) > 3 else 1)
for p in range(int(sys.argv[2])):
    out, exp = [], []
    for _ in range(28):
        f = R.choice(list(F) + ['^']); x = R.choice((R.uniform(-1, 1), R.uniform(-30, 30), R.uniform(0, 700), 10 ** R.uniform(-12, 12), round(R.uniform(-9, 9), 1), float(R.randrange(1, 99))))
        if f in ('LOG', 'SQR'): x = abs(x) or 1.0
        if f == 'EXP' and abs(x) > 700: x = 1.0
        if f == '^':
            x = abs(x) or 1.0; y = R.choice((.5, 2.0, 3.0, -1.0, 7.0, R.uniform(-9, 9), float(R.randrange(-20, 20)))); t = f'{lit(x)} ^ ({lit(y)})'; v = near((D(y) * D(x).ln()).exp() if y != int(y) else D(x) ** int(y))
        else: t = f'{f}({lit(x)})'; v = near(F[f](D(x)))
        out.append(f'PRINT {t} - ({lit(v)})'); exp.append(' 0 ')
    for _ in range(25):
        n = R.choice((1, 3, 7, 9, 12, 16, 17, 20, 30)); m = str(R.randrange(1, 10 ** n)); k = R.randrange(0, len(m) + 1)
        big = R.random() < .5; t = m[:k] + '.' + m[k:] + ('E%d' % R.randrange(-300, 270) if big else '')
        q = f'"{t}"'; v = float(t); out.append(f'READ X#: PRINT X#; X# - VAL({q}): DATA {t}'); exp.append(show(v, 16, 'D') + ' 0 ')
        t = m[:k] + '.' + m[k:] + (R.choice('ED') + '%d' % (R.randrange(-36, 38) - k) if big else '')
        out.append(f'READ X!: PRINT X!: DATA {t}'); v = single(float(D(t.replace('D', 'E')))) if abs(D(t.replace('D', 'E'))) > D('1.2e-38') else None
        if v is None: out.pop()
        else: exp.append(show(v, 7, 'E'))
    open(f'{sys.argv[1]}/d{p}.bas', 'w').write('\n'.join(out) + '\n'); open(f'{sys.argv[1]}/d{p}.exp', 'w').write('\n'.join(exp) + '\n')

#!/usr/bin/env python3
"""sng.py make FOLDER N [SEED]: N random programs of SINGLE expressions, 60 values each,
and for each a .val: what every value is with doubles between SINGLE variables (as
QBasic has it), and how far 32 bits may be from that.
sng.py check VAL GOT ...: hold what brun printed to that, and say how often it is
not to the last digit what QBasic prints."""
import math, os, random, struct, sys
from decimal import Decimal, ROUND_HALF_UP
def single(v): return struct.unpack('>f', struct.pack('>f', v))[0]
def text(v):
    """as PRINT has it, without the blanks"""
    v = single(v)
    if v == 0: return '0'
    t = Decimal(abs(v)); e = t.adjusted() + 1
    n = int((t * Decimal(10) ** (7 - e)).quantize(Decimal(1), ROUND_HALF_UP))
    if n == 10 ** 7: n = 10 ** 6; e += 1
    d = str(n).rstrip('0'); s = '-' if v < 0 else ''
    if e <= 7 and len(d) - e <= 7:
        if e <= 0: return s + '.' + '0' * -e + d
        return s + (d.ljust(e, '0') if len(d) <= e else d[:e] + '.' + d[e:])
    return s + d[0] + ('.' + d[1:] if len(d) > 1 else '') + 'E%+03d' % (e - 1)
class Skip(Exception): pass
U = 2.0 ** -30
FN = {'SIN': math.sin, 'COS': math.cos, 'TAN': math.tan, 'ATN': math.atan, 'EXP': math.exp, 'LOG': math.log, 'SQR': math.sqrt}
def near(f, v, e, limit=1e37):
    try: y = f(v); d = max(abs(f(v - e) - y), abs(f(v + e) - y)) if e else 0.0
    except (ValueError, OverflowError, ZeroDivisionError): raise Skip
    if abs(y) > limit or d > .001 * abs(y) + 1e-30: raise Skip
    return y, d + abs(y) * U
def literal(r):
    k = r.random()
    if k < .3: v = r.choice((0, 1, 2, 3, 10, r.randrange(100), r.randrange(32768))); return str(v), float(v), True
    s = text(r.choice((r.uniform(0, 1), r.uniform(0, 100), r.uniform(0, 1e6), 10 ** r.uniform(-20, 20), round(r.uniform(0, 100), 2))))
    if s.isdigit(): s += '!'
    return s, float(s.rstrip('!')), False
def expr(r, d, env):
    """text, priority, value, how far off, is it an INTEGER"""
    k = r.random()
    if d == 0 or k < .15:
        if r.random() < .6: n = r.choice(list(env)); return n, 99, env[n], 0.0, n[-1] == '%'
        t, v, i = literal(r); return t, 99, single(v), 0.0, i
    if k < .22:
        t, p, v, e, i = expr(r, d - 1, env); return '-' + (t if p >= 10 else f'({t})'), 10, -v, e, i
    if k < .45:
        f = r.choice(list(FN) + ['INT', 'FIX', 'ABS', 'SGN', 'CINT', 'CSNG']); t, p, v, e, i = expr(r, d - 1, env)
        if f in FN: v, e = near(FN[f], v, e); return f'{f}({t})', 99, v, e, False
        if f == 'ABS': return f'ABS({t})', 99, abs(v), e, i
        if f == 'CSNG':
            if abs(v) > 1e37: raise Skip
            return f'CSNG({t})', 99, single(v), e + abs(v) * 2.0 ** -23, False
        g = {'INT': math.floor, 'FIX': math.trunc, 'SGN': lambda x: (x > 0) - (x < 0), 'CINT': round}[f]
        if not g(v - e) == g(v) == g(v + e) or f == 'CINT' and abs(g(v)) > 32767: raise Skip
        return f'{f}({t})', 99, float(g(v)), 0.0, i or f in ('SGN', 'CINT')
    a, pa, x, ex, ix = expr(r, d - 1, env)
    if k < .5:
        n = r.choice((2, 2, 3, 4, -1, -2, 5, 10)); v, e = near(lambda q: q ** n, x, ex)
        return (a if pa > 12 and a[0] not in '-' else f'({a})') + f' ^ {n}', 12, v, e * 8, False
    b, pb, y, ey, iy = expr(r, d - 1, env)
    if k < .54:
        if x <= 0: raise Skip
        v, e = near(lambda q: q ** y, x, ex); w, g = near(lambda q: x ** q, y, ey)
        if v == 0 or abs(math.log(abs(v))) > 60: raise Skip
        return f'({a}) ^ ({b})', 12, v, 16 * (e + g) + abs(v) * U * 32, False
    o = r.choice('+-*/+-*/+-*/=<>'); i = ix and iy and o != '/'
    if o in '=<>':
        if abs(x - y) <= ex + ey + abs(x) * U and (ex or ey): raise Skip
        p, v, e, i = 5, -float(x == y if o == '=' else x < y if o == '<' else x > y), 0.0, True
    elif o in '+-':
        y_ = y if o == '+' else -y; p, v = 6, x + y_; e = ex + ey + max(abs(x), abs(y)) * U
    elif o == '*': p, v = 9, x * y; e = abs(x) * ey + abs(y) * ex + ex * ey + abs(v) * U
    else:
        if y == 0 or ey > abs(y) * .001: raise Skip
        p, v = 9, x / y; e = (ex + abs(v) * ey) / (abs(y) - ey) + abs(v) * U * 16
    if abs(v) > 1e37 or i and abs(v) > 32767: raise Skip
    if i: e = 0.0
    if pa < p or r.random() < .1: a = f'({a})'
    if pb <= p or r.random() < .1: b = f'({b})'
    return f'{a} {o} {b}', p, v, e, i
def make(folder, count, seed):
    for k in range(count):
        r = random.Random(seed * 1000 + k); env = {}; out = []; val = []
        for n in 'ABCDEF':
            v = r.choice((r.uniform(-10, 10), r.uniform(-1e4, 1e4), r.gauss(0, 1) * 10 ** r.uniform(-15, 15), r.randrange(-50, 50) / 4))
            t = text(v); env[n] = single(float(t)); out.append(f"{n} = {t}")
        for n in ('I%', 'J%'): env[n] = float(r.randrange(-300, 300)); out.append(f'{n} = {int(env[n])}')
        while len(val) < 60:
            try: t, _, v, e, i = expr(r, r.randrange(1, 5), env)
            except Skip: continue
            if len(t) > 180 or 0 < abs(v) < 1e-30 or e > .01 * abs(v) + 1e-30: continue
            out.append('PRINT ' + t); val.append((v, e, t))
        open(f'{folder}/f{k}.bas', 'w').write('\n'.join(out) + '\n')
        open(f'{folder}/f{k}.val', 'w').write(''.join(f'{v!r} {e!r} {t}\n' for v, e, t in val)); open(f'{folder}/f{k}.exp', 'w').write('')
def check(names):
    n = last = bad = 0
    for a, b in zip(names[::2], names[1::2]):
        V = [l.split(' ', 2) for l in open(a)]; G = [l.strip() for l in open(b)]
        if len(V) != len(G): print(b, len(G), 'lines, not', len(V), G[-1:]); bad += 1
        for (v, e, t), g in zip(V, G):
            v, e = float(v), float(e); n += 1
            if g == text(v): continue
            try: d = abs(float(g) - v)
            except ValueError: d = math.inf
            digit = 10.0 ** (Decimal(abs(v)).adjusted() - 6) if v else 0.0
            if d <= e + digit * .5001 + abs(v) * 2.0 ** -24 and g == text(float(g)):
                last += 1
                if os.environ.get('V'): print(g, text(v), repr(v), t.strip())
            else:
                bad += 1
                if bad <= 12: print('got', g, 'want', text(v), 'within %.2g' % e, t.strip())
    print(n, 'values;', last, 'not to the last digit what doubles give;', bad, 'wrong'); return bad
if sys.argv[1] == 'make': make(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]) if len(sys.argv) > 4 else 1)
else: sys.exit(check(sys.argv[2:]) > 0)

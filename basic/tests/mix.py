#!/usr/bin/env python3
"""mix.py FOLDER N [SEED]: N random programs of expressions that mix INTEGER, LONG, SINGLE
and DOUBLE, r0.bas ... and what they must print, .exp: worked out here with Python's
integers and doubles. (tools/test.sh's ORACLE also holds that to another BASIC.)"""
import math, random, struct, sys
from decimal import Decimal, ROUND_HALF_EVEN, ROUND_HALF_UP
class Skip(Exception): pass
def single(v):
    try: return struct.unpack('>f', struct.pack('>f', v))[0]
    except OverflowError: raise Skip
def text(v, t):
    """as PRINT has it"""
    if t in 'IL': return (' ' if v >= 0 else '') + str(int(v)) + ' '
    p = 7 if t == 'S' else 16
    if t == 'S': v = single(v)
    if v == 0: return ' 0 '
    x = Decimal(abs(v)); e = x.adjusted() + 1
    n = int((x * Decimal(10) ** (p - e)).quantize(Decimal(1), ROUND_HALF_UP if p == 7 else ROUND_HALF_EVEN))
    if n == 10 ** p: n = 10 ** (p - 1); e += 1
    d = str(n).rstrip('0'); s = '-' if v < 0 else ' '
    if e <= p and len(d) - e <= p:
        if e <= 0: return s + '.' + '0' * -e + d + ' '
        return s + (d.ljust(e, '0') if len(d) <= e else d[:e] + '.' + d[e:]) + ' '
    return s + d[0] + ('.' + d[1:] if len(d) > 1 else '') + ('E' if t == 'S' else 'D') + '%+03d ' % (e - 1)
def fit(v, t):
    """v as a t"""
    if t in 'IL':
        v = round(v); m = 1 << (15 if t == 'I' else 31)
        if not -m <= v < m: raise Skip
        return v
    v = float(v)
    if abs(v) > 1e300 or v and abs(v) < 1e-300: raise Skip
    if t == 'S' and v and not 1e-37 < abs(v) < 1e37: raise Skip
    return single(v) if t == 'S' else v
def common(a, b):
    if a == b: return a
    if 'D' in a + b: return 'D'
    if 'S' in a + b: return 'D' if 'L' in a + b else 'S'
    return 'L'
def quo(a, b):
    if b == 0 or abs(a) == 1 << 31: raise Skip
    q = abs(a) // abs(b); return q if (a < 0) == (b < 0) else -q
R = random.Random(int(sys.argv[3]) if len(sys.argv) > 3 else 1)
def literal():
    k = R.randrange(12)
    if k < 3: v = R.choice((0, 1, 2, 3, 10, R.randrange(32768))); return str(v), v, 'I'
    if k < 5: v = R.choice((32768, 65536, 100000, 2147483647, R.randrange(32768, 1 << 31))); return str(v), v, 'L'
    if k == 5: v = R.randrange(200); return f'{v}&', v, 'L'
    if k == 6: v = R.randrange(1 << 32); return '&H%X&' % v, v - (v >> 31 << 32), 'L'
    if k < 9: s = R.choice(('.5', '.1', '2.5', '1E3', '%.3f' % R.uniform(0, 100), '%d!' % R.randrange(9999999), '%.3E' % 10 ** R.uniform(-9, 9))); return s, single(float(s.rstrip('!'))), 'S'
    s = R.choice(('.1#', '2#', '1D10', '%.9f' % R.uniform(1, 100), '%.14f' % R.random() + '#', '%.12E' % 10 ** R.uniform(-20, 20))).replace('E', 'D')
    return s, float(s.rstrip('#').replace('D', 'E')), 'D'
OPS = {'+': 6, '-': 6, '*': 9, '/': 9, '\\': 8, 'MOD': 7, '=': 5, '<>': 5, '<': 5, '>': 5, '<=': 5, '>=': 5, 'AND': 3, 'OR': 2, 'XOR': 1, 'EQV': 0, 'IMP': -1}
def expr(d, env):
    """text, priority, value, type"""
    k = R.random()
    if d == 0 or k < .15:
        if R.random() < .6: n = R.choice(list(env)); return n, 99, env[n], TY[n[-1]]
        t, v, y = literal(); return t, 99, v, y
    if k < .22:
        t, p, v, y = expr(d - 1, env)
        if y in 'IL': fit(-v, y)
        return '-' + (t if p >= 10 else f'({t})'), 10, -v, y
    if k < .25: t, p, v, y = expr(d - 1, env); y = y if y == 'I' else 'L'; return 'NOT ' + (t if p >= 4 else f'({t})'), 4, ~fit(v, y), y
    if k < .42:
        t, p, v, y = expr(d - 1, env); f = R.choice(('INT', 'FIX', 'ABS', 'SGN', 'CINT', 'CLNG', 'CSNG', 'CDBL', 'SQR')); u = f'{f}({t})'
        if f == 'SQR':
            if v < 0: raise Skip
            return u, 99, math.sqrt(v), 'S' if y in 'IS' else 'D'
        if f[0] == 'C': z = dict(CINT='I', CLNG='L', CSNG='S', CDBL='D')[f]; return u, 99, fit(v, z), z
        if f == 'SGN': return u, 99, (v > 0) - (v < 0), 'I'
        if f == 'ABS': return u, 99, fit(abs(v), y) if y in 'IL' else abs(v), y
        return u, 99, v if y in 'IL' else float(math.floor(v) if f == 'INT' else math.trunc(v)), y
    o = R.choice(list(OPS) + list('+-*/') * 3); p = OPS[o]
    a, pa, x, ta = expr(d - 1, env); b, pb, y, tb = expr(d - 1, env)
    if o in ('\\', 'MOD', 'AND', 'OR', 'XOR', 'EQV', 'IMP'):
        t = 'I' if ta == tb == 'I' else 'L'; x, y = fit(x, t), fit(y, t)
        v = (quo(x, y) if o == '\\' else x - quo(x, y) * y if o == 'MOD' else x & y if o == 'AND' else x | y if o == 'OR'
             else x ^ y if o == 'XOR' else ~(x ^ y) if o == 'EQV' else ~x | y)
        v = fit(v, t)
    elif p == 5:
        t = common(ta, tb)
        if t in 'SD': x, y = float(x), float(y)
        v = -int(x == y if o == '=' else x != y if o == '<>' else x < y if o == '<' else x > y if o == '>' else x <= y if o == '<=' else x >= y); t = 'I'
    else:
        t = common(ta, tb)
        if o == '/': t = 'S' if t in 'IS' else 'D'
        if t in 'SD': x, y = float(x), float(y)
        if o == '/':
            if y == 0: raise Skip
            v = x / y
        else: v = x + y if o == '+' else x - y if o == '-' else x * y
        if t in 'IL': fit(v, t)
        elif abs(v) > 1e300 or v and abs(v) < 1e-300: raise Skip
    if pa < p or R.random() < .1: a = f'({a})'
    if pb <= p or R.random() < .1: b = f'({b})'
    return f'{a} {o} {b}', p, v, t
TY = {'%': 'I', '&': 'L', '!': 'S', '#': 'D'}
WIDE = ' + 0 * W#'                              # so that SINGLEs are done as DOUBLEs
for p in range(int(sys.argv[2])):
    env, out, exp = {}, ['W# = 1'], []
    for n in ('A%', 'B%', 'C&', 'D&', 'E!', 'F!', 'G#', 'H#', 'M&(3)', 'N#(3)'):
        while True:
            t, v, y = literal(); s = R.random() < .3
            try: v = fit(-v if s else v, TY[n[-1] if n[-1] != ')' else n[-4]])
            except Skip: continue
            break
        TY.setdefault(n[-1], '')
        if n[-1] == ')': n = 'M&' if n[0] == 'M' else 'N#'; out.append(f'{n}(3) = {"-" * s}{t}'); out.append(f'{n} = {n}(3)')
        else: out.append(f'{n} = {"-" * s}{t}')
        env[n] = v
    k = 0
    while k < 50:
        try:
            t, q, v, y = expr(R.randrange(1, 5), env)
            if len(t) > 180: continue
            if y in 'SD': fit(v, y)
            r = R.random()
            if r < .4:
                n = R.choice(list(env)); z = TY[n[-1]]; w = fit(v, z); env[n] = w
                out.append(f'{n} = {t}: PRINT {n}' if R.random() < .5 else f'X9 = 0 * W#: {n} = {t}: PRINT {n}'); exp.append(text(w, z))
                if not any(c in t for c in '#&') and any(c in t for c in '!./E'): out[-1] = f'{n} = 0 * W# + ({t}): PRINT {n}'
            elif r < .5: out.append(f'IF {t} THEN PRINT "yes" ELSE PRINT "no"'); exp.append('yes' if v else 'no')
            else: out.append(f'PRINT {t}; W#'); exp.append(text(v, y) + ' 1 ')
            k += 1
        except (Skip, OverflowError): continue
    open(f'{sys.argv[1]}/r{p}.bas', 'w').write('\n'.join(out) + '\n'); open(f'{sys.argv[1]}/r{p}.exp', 'w').write('\n'.join(exp) + '\n')

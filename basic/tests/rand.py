#!/usr/bin/env python3
"""rand.py FOLDER N [SEED]: N random programs of INTEGER expressions, each with an
expression at its end that fails; and big.bas, which jumps all over four pages of
code. What they print must come from another BASIC (tools/test.sh, EXTRA)."""
import random, sys
class Fail(Exception): pass
W = lambda v: v if -32768 <= v <= 32767 else fail()
def fail(): raise Fail
S = lambda v: ((v + 32768) & 65535) - 32768
def quo(a, b):
    if b == 0 or a == -32768 and b == -1: fail()
    q = abs(a) // abs(b); return q if (a < 0) == (b < 0) else -q
T = lambda c: -1 if c else 0
OPS = {'+': (6, lambda a, b: W(a + b)), '-': (6, lambda a, b: W(a - b)), '*': (9, lambda a, b: W(a * b)), '\\': (8, quo),
       'MOD': (7, lambda a, b: W(a - quo(a, b) * b)), '=': (5, lambda a, b: T(a == b)), '<>': (5, lambda a, b: T(a != b)),
       '<': (5, lambda a, b: T(a < b)), '>': (5, lambda a, b: T(a > b)), '<=': (5, lambda a, b: T(a <= b)), '>=': (5, lambda a, b: T(a >= b)),
       'AND': (3, lambda a, b: a & b), 'OR': (2, lambda a, b: a | b), 'XOR': (1, lambda a, b: a ^ b), 'EQV': (0, lambda a, b: S(~(a ^ b))), 'IMP': (-1, lambda a, b: S(~a | b))}
def expr(r, d, env):
    """text, priority, value"""
    k = r.random()
    if d == 0 or k < .15:
        if r.random() < .55: n = r.choice(list(env)); return n, 99, env[n]
        v = r.choice((0, 1, 2, 3, 7, 10, 100, 255, 256, 32767, r.randrange(32768), r.randrange(40)))
        return (str(v) if r.random() < .8 else '&H%X' % v), 99, v
    if k < .22: t, p, v = expr(r, d - 1, env); return '-' + (t if p >= 10 else f'({t})'), 10, W(-v)
    if k < .30: t, p, v = expr(r, d - 1, env); return 'NOT ' + (t if p >= 4 else f'({t})'), 4, S(~v)
    o = r.choice(list(OPS)); p, f = OPS[o]
    a, pa, x = expr(r, d - 1, env); b, pb, y = expr(r, d - 1, env)
    if pa < p or r.random() < .1: a = f'({a})'
    if pb <= p or r.random() < .1: b = f'({b})'
    return f'{a} {o} {b}', p, f(x, y)
def make(r):
    env = {}; out = ['DEFINT A-Z']
    for n in 'ABCDEFGH':
        env[n] = r.choice((0, 1, -1, 2, -2, 32767, -32767, r.randrange(-32767, 32768), r.randrange(-50, 50), r.randrange(-300, 300)))
        out.append(f'{n} = {env[n]}')
    k = 0
    while k < 40:
        try: t, _, v = expr(r, r.randrange(1, 5), env)
        except Fail: continue
        if len(t) > 200: continue
        k += 1
        if r.random() < .25: n = r.choice(list(env)); env[n] = v; out.append(f'{n} = {t}: PRINT {n}')
        elif r.random() < .3: out.append(f'IF {t} THEN PRINT "yes" ELSE PRINT "no"')
        else: out.append(f'PRINT {t}')
    while True:                              # the last one fails: operands that do not
        o = r.choice('+-*\\'); a, b = r.sample(list(env), 2)
        try: OPS[o][1](env[a], env[b])
        except Fail: out.append(f'PRINT {a} {o} {b}'); return out
        n = r.choice(list(env)); env[n] = r.choice((0, 32767, -32767)); out.append(f'{n} = {env[n]}')
def big(r):
    n = 150; order = list(range(n)); r.shuffle(order); nxt = dict(zip(order, order[1:]))
    out = ['DEFINT A-Z', f'GOTO {order[0] * 10 + 10}']
    for k in range(n):
        out.append(f'{k * 10 + 10} S = S + {k}: IF S > 20000 THEN S = S - 20000')
        out += [f'IF S MOD {j + 2} = {j} THEN PRINT "block {k}, part {j}"; S ELSE T = T XOR S * {j % 2}' for j in range(4)]
        if k % 3 == 0: out.append(f'GOSUB {r.randrange(20) * 10 + 5000}')
        out.append(f'GOTO {nxt[k] * 10 + 10}' if k in nxt else 'GOTO 9000')
    for k in range(20): out += [f'{k * 10 + 5000} T = T + 1: PRINT "sub {k}"; T' + (f': GOSUB {k * 10 + 5010}' if k % 4 < 3 else ''), 'RETURN']
    return out + ['9000 PRINT S; T']
r = random.Random(int(sys.argv[3]) if len(sys.argv) > 3 else 1)
for k in range(int(sys.argv[2])): open(f'{sys.argv[1]}/r{k}.bas', 'w').write('\n'.join(make(r)) + '\n')
open(f'{sys.argv[1]}/big.bas', 'w').write('\n'.join(big(r)) + '\n')

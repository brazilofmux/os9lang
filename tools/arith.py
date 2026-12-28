#!/usr/bin/env python3
# Forth lines with arithmetic and memory copies, and what they must print:
# tools/arith.py FILE.f FILE.exp [SEED]
import random, sys
random.seed(int(sys.argv[3]) if len(sys.argv) > 3 else 9)
EDGE = [0, 1, 2, -1, -2, 7, 10, 127, 128, 255, 256, 257, -255, -256, -257, 32767, -32768, -32767]
v = lambda: random.choice(EDGE) if random.random() < .5 else random.randint(-32768, 32767)
u = lambda x: x & 65535
s = lambda x: (x & 65535) - ((x & 32768) << 1)
f = [""": T1 2DUP * U. 2DUP UM* U. U. 2DUP M* U. U. 2DUP + U. 2DUP - U.
  2DUP AND U. 2DUP OR U. 2DUP XOR U. 2DUP = . 2DUP < . 2DUP U< .
  DUP IF 2DUP /MOD U. U. 2DUP / U. 2DUP MOD U. THEN 2DROP CR ;
: T2 DUP NEGATE U. DUP ABS U. DUP INVERT U. DUP 2* U. DUP 2/ U. DUP 0= . DUP 3 LSHIFT U. 3 RSHIFT U. CR ;
: T3 2OVER 2OVER D+ U. U. 2SWAP ROT U. U. U. DNEGATE U. U. DEPTH U. CR ;
: T4 UM/MOD U. U. CR ;
: T5 <# #S #> TYPE SPACE DEPTH U. CR ;
CREATE B 80 ALLOT
: NEW 80 0 DO I 33 + B I + C! LOOP ;
: SHOW B 70 TYPE CR ;"""]
exp = []
def t(line, *out):
    f.append('CR .( = ) ' + line); exp.append(' '.join(['='] + [str(o) for o in out]))
flag = lambda x: -1 if x else 0
def quot(a, b):
    q = abs(a) // abs(b); q = -q if (a < 0) != (b < 0) else q; return q, a - q * b
for _ in range(150):
    a, b = v(), v(); m, n = u(a) * u(b), a * b & 0xFFFFFFFF
    o = [u(a * b), m >> 16, m & 65535, n >> 16, n & 65535, u(a + b), u(a - b), u(a & b), u(a | b), u(a ^ b), flag(a == b), flag(a < b), flag(u(a) < u(b))]
    if b: q, r = quot(a, b); o += [u(q), u(r), u(q), u(r)]
    t(f'{a} {b} T1', *o)
for _ in range(40):
    a = v(); t(f'{a} T2', u(-a), u(abs(a)), u(~a), u(a * 2), u(a >> 1), flag(a == 0), u(a << 3), u(a) >> 3)
for _ in range(30):
    a, b, c, d = v(), v(), v(), v(); x = (u(b) << 16 | u(a)) + (u(d) << 16 | u(c)) & 0xFFFFFFFF; n = -(u(d) << 16 | u(a)) & 0xFFFFFFFF
    # a b c d 2SWAP: c d a b; ROT prints d, then b and a; c is left for DNEGATE with the 5 below
    n = -(u(c) << 16 | 5) & 0xFFFFFFFF
    t(f'5 {a} {b} {c} {d} T3', x >> 16, x & 65535, u(d), u(b), u(a), n >> 16, n & 65535, 0)
for _ in range(60):
    d = random.choice([1, 2, 255, 256, 257, 32768, 65535, random.randint(1, 65535)]); x = random.randint(0, d * 65536 - 1)
    t(f'{x & 65535} {x >> 16} {d} T4', x // d, x % d)
def base(x, b):
    r = ''
    while True:
        r = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'[x % b] + r; x //= b
        if not x: return r
for _ in range(40):
    x = random.choice([0, 1, 65535, 65536, 0xFFFFFFFF, random.getrandbits(32), random.getrandbits(20)]); b = random.choice([2, 3, 8, 10, 16, 36])
    t(f'{x & 65535} {x >> 16} {b} BASE ! T5 DECIMAL', base(x, b), 0)
for _ in range(100):
    a, n = random.randint(0, 30), random.choice([0, 1, 2, 3, 7, 8, 25, 30]); c = random.choice(['CMOVE', 'CMOVE>', 'MOVE', 'FILL'])
    b = a + random.randint(-3, 3) if random.random() < .5 else random.randint(0, 30); b = max(0, b); m = [33 + i for i in range(80)]
    if c == 'FILL': m[b:b + n] = [42] * n; t(f'NEW B {b} + {n} 42 FILL SHOW', ''.join(map(chr, m[:70]))); continue
    if c == 'MOVE': m[b:b + n] = m[a:a + n]
    else:
        for i in (range(n) if c == 'CMOVE' else reversed(range(n))): m[b + i] = m[a + i]
    t(f'NEW B {a} + B {b} + {n} {c} SHOW', ''.join(map(chr, m[:70])))
open(sys.argv[1], 'w').write('\n'.join(f) + '\n'); open(sys.argv[2], 'w').write('\n'.join(exp) + '\n')

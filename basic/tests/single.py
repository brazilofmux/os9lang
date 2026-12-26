#!/usr/bin/env python3
"""single.py make N IN  -- write N random operations and the timing record
single.py check IN OUT -- hold what the CoCo made of them to exact arithmetic"""
import random, struct, sys
from fractions import Fraction as F

def value(b):
    n = int.from_bytes(b, 'big'); e = n >> 23 & 255
    if e == 0: return F(n & 0x7FFFFF) * F(2) ** -149 * (-1 if n >> 31 else 1)
    return F((n & 0x7FFFFF) | 0x800000) * F(2) ** (e - 150) * (-1 if n >> 31 else 1)

def single(v):
    """v rounded to nearest, ties to even"""
    if v == 0: return bytes(4), 0
    s, v = v < 0, abs(v)
    e = v.numerator.bit_length() - v.denominator.bit_length()
    if F(2) ** e > v: e -= 1
    if e < -126:
        m = round(v * F(2) ** 149)
        return (s << 31 | m).to_bytes(4, 'big'), 0
    m = round(v / F(2) ** (e - 23))
    if m == 1 << 24: m >>= 1; e += 1
    if e < -126: return bytes(4), 0
    if e > 127: return None, 1
    return (s << 31 | e + 127 << 23 | m & 0x7FFFFF).to_bytes(4, 'big'), 0

def mant(r):
    k = r.randrange(5)
    if k == 0: return r.getrandbits(23)
    if k == 1: return r.getrandbits(23) & r.getrandbits(23) & r.getrandbits(23)
    if k == 2: return 0x7FFFFF ^ (r.getrandbits(23) & r.getrandbits(23) & r.getrandbits(23))
    if k == 3: return r.choice((0, 1, 2, 0x7FFFFF, 0x7FFFFE, 0x400000, 0x3FFFFF))
    return r.getrandbits(8) << 15

def wide(r):
    k = r.randrange(4)
    n = r.getrandbits(32)
    if k == 1: n &= r.getrandbits(32) & r.getrandbits(32)
    if k == 2: n |= r.getrandbits(32) | r.getrandbits(32)
    if k == 3: n = r.choice((0, 1, 0xFFFF, 0x10000, 0x7FFF0000, 0x7FFFFFFF, 0x7FFFFFFE, 0x8000))
    return (n | 1 << 31).to_bytes(4, 'big')

def wvalue(b):
    x, m = struct.unpack('>HI', b)
    return F(m) * F(2) ** ((x & 0x7FFF) - 0x207F - 31) * (-1 if x >> 15 else 1)

def make(n, name):
    r = random.Random(6309); out = bytearray()
    for i in range(n):
        op = i % 4; e = r.randrange(1, 255)
        if r.random() < .6: e = r.randrange(90, 165)
        g = max(1, min(254, e + r.randrange(-34, 35))) if r.random() < .8 else r.randrange(1, 255)
        a, b = ((r.getrandbits(1) << 31 | x << 23 | mant(r)) for x in (e, g))
        if r.random() < .1: a = a & 0x807FFFFF | r.randrange(2) << 23; b = b & 0x807FFFFF | r.choice((0, 1, 100, 120, 127, 128, 140)) << 23
        k = r.random()
        if k < .02: a = 0
        elif k < .04: b = 0
        elif k < .06: b = a
        elif k < .08: b = a ^ 1
        if i % 3 == 2:          # all 32 bits, as inside an expression
            out += bytes([op | 16 | r.getrandbits(2) << 2 | r.getrandbits(3) << 5]) + wide(r) + wide(r); continue
        out += bytes([op]) + a.to_bytes(4, 'big') + b.to_bytes(4, 'big')
    out += bytes([9]) + struct.pack('>ff', 1.2345678, 7.6543217)
    open(name, 'wb').write(out)

def check(a, b):
    I, O = open(a, 'rb').read(), open(b, 'rb').read()
    n = len(I) // 9 - 1; bad = [0] * 4; tot = [0] * 4; fails = p = 0
    wtot = [0] * 4; worst = [0.0] * 4; wbad = 0
    for i in range(n):
        code = I[9*i]; op = code & 3; A, B = I[9*i+1:9*i+5], I[9*i+5:9*i+9]
        if code & 16:
            x = wvalue(struct.pack('>H', 0x207F | (code & 4) << 13) + A)
            y = wvalue(struct.pack('>H', 0x207F - 5 * (code >> 5) | (code & 8) << 12) + B)
            got = O[p:p+6]; p += 6; wtot[op] += 1
            want = (x + y, x - y, x * y, x / y)[op]; g = wvalue(got) if len(got) == 6 else F(0)
            if want == 0: ok = g == 0
            else:
                # one unit is the last of the 32 bits; + and - count it from the
                # larger operand's, as what cancels was right to begin with
                u = max(abs(x), abs(y), abs(want)) if op < 2 else abs(want)
                e = float(abs(g - want) / u * F(2) ** 31); worst[op] = max(worst[op], e)
                ok = e <= 1.001 and (g == 0 or got[2] >> 7)
            if not ok:
                wbad += 1
                if wbad <= 6: print('wide', '+-*/'[op], hex(code), A.hex(), B.hex(), 'got', got.hex(), float(g), 'want', float(want))
            continue
        x, y = value(A), value(B)
        if op == 3 and y == 0: want = None, 1
        else: want = single((x + y, x - y, x * y, x / y if y else 0)[op])
        got = O[p:p+4], O[p+4] if p + 4 < len(O) else 9; p += 5; tot[op] += 1; fails += want[1]
        # divided by 0 is bit 1, too large to store bit 0
        if (got[1] != 0) != want[1] or not want[1] and got[0] != want[0] and (value(got[0]) or value(want[0])):
            bad[op] += 1
            if bad[op] <= 4: print('+-*/'[op], A.hex(), B.hex(), 'got', got[0].hex(), got[1], 'want', want[0] and want[0].hex(), want[1])
    for k in range(4): print('+-*/'[k], tot[k], 'done,', bad[k], 'wrong; with 32 bits', wtot[k], 'done, at most', round(worst[k], 2), 'units off')
    print(fails, 'of them had to fail;', wbad, 'of 32 bits too far off')
    if p != len(O): print('answers:', len(O), 'bytes, not', p)
    sys.exit(any(bad) or wbad > 0 or p != len(O))

if sys.argv[1] == 'make': make(int(sys.argv[2]), sys.argv[3])
else: check(*sys.argv[2:4])

#!/usr/bin/env python3
"""randomexpr.py SEED LINES: a program with random expressions, for tools/oracle.sh. Variables, as Harbour works out constants while it compiles, by other rules"""
import random, sys
r = random.Random(int(sys.argv[1])); L = int(sys.argv[2])
def num():
    d = r.choice([0, 0, 0, 1, 2, 2, 3]); n = r.choice([9, 99, 999, 9999, 99999, 999999])
    x = r.randint(0, n); return ("%d" % x) if not d else "%d.%0*d" % (x // 10 ** d, d, x % 10 ** d)
W = ["", "a", "ab", "abc", "Abc ", "  xy", "banana", "The quick", "12.5", " 7", "x y z ", "a,b", "  "]
N = {c: ("-" if r.random() < .3 else "") + num() for c in "abcdefgh"}; N["z"] = "0"
C = {c: r.choice(W) for c in "stuvw"}
D = {c: "%02d/%02d/%04d" % (r.randint(1, 12), r.randint(1, 28), r.randint(1900, 2099)) for c in "ijk"}
B = {"x": ".t.", "y": ".f."}
print("set century on")
for k, v in N.items(): print(f"{k} = {v}")
for k, v in C.items(): print(f'{k} = "{v}"')
for k, v in D.items(): print(f'{k} = ctod("{v}")')
for k, v in B.items(): print(f"{k} = {v}")
print("m1 = 1\nm2 = 2\nm3 = 3\nm5 = 5\nm9 = 9\nm10 = 10\nm12 = 12")
def small(): return r.choice(["m1", "m2", "m3", "m5", "z", "m9"])
def n(q):
    if q <= 0: return r.choice(list(N))
    k = r.randint(0, 19); s = q - 1
    if k < 4: return f"{n(s)} {r.choice('+-')} {n(s)}"
    if k < 6: return f"({n(s)}) * {n(s - 1)}"
    if k < 7: return f"({n(s)}) / {r.choice(['m3', 'm5', 'm9', 'm2', 'm12'])}"
    if k < 8: return f"-({n(s)})"
    if k == 8: return f"int({n(s)})"
    if k == 9: return f"round({n(s)}, {small()})"
    if k == 10: return f"{r.choice(['max', 'min'])}({n(s)}, {n(s)})"
    if k == 11: return f"{r.choice(['len', 'asc', 'val'])}({c(s)})"
    if k == 12: return f"{r.choice(['at', 'rat'])}({c(0)}, {c(s)})"
    if k == 13: return f"{r.choice(['day', 'month', 'year', 'dow'])}({d(s)})"
    if k == 14: return f"({d(s)} - {d(s)})"
    if k == 15: return f"iif({b(s)}, {n(s)}, {n(s)})"
    if k == 16: return f"abs({n(s)})"
    if k == 17: return f"mod({n(s)}, {r.choice(['m3', 'm5', 'm12'])})"
    if k == 18: return f"sqrt(abs({n(s)}))"
    return f"({n(s)}) {r.choice(['%', '**'])} {r.choice(['m2', 'm3', 'm2'])}"
def c(q):
    if q <= 0: return r.choice(list(C))
    k = r.randint(0, 17); s = q - 1
    if k < 4: return f"({c(s)} {r.choice('++-')} {c(s)})"
    if k == 4: return f"substr({c(s)}, {small()})"
    if k == 5: return f"substr({c(s)}, {small()}, {small()})"
    if k == 6: return f"{r.choice(['left', 'right'])}({c(s)}, {small()})"
    if k == 7: return f"{r.choice(['trim', 'ltrim', 'alltrim', 'upper', 'lower'])}({c(s)})"
    if k == 8: return f"str({n(s)})"
    if k == 9: return f"str({n(s)}, m{r.choice([9, 12, 5])}, {small()})"
    if k == 10: return f"{r.choice(['dtoc', 'dtos', 'cdow', 'cmonth'])}({d(s)})"
    if k == 11: return f"iif({b(s)}, {c(s)}, {c(s)})"
    if k == 12: return f"stuff({c(s)}, {small()}, {small()}, {c(s)})"
    if k == 13: return f"strtran({c(s)}, {c(0)}, {c(0)})"
    if k == 14: return f"{r.choice(['padl', 'padr', 'padc'])}({c(s)}, m{r.choice([3, 9, 12])})"
    if k == 15: return f"replicate({c(0)}, {small()})"
    if k == 16: return f"str({n(s)}, m12)"
    return f"space({small()})"
def d(q): return r.choice(list(D)) if q <= 0 or r.random() < .5 else f"({d(q - 1)} {r.choice('+-')} {small()})"
def b(q):
    if q <= 0: return r.choice(list(B))
    k = r.randint(0, 9); s = q - 1; o = r.choice(["=", "<>", "<", ">", "<=", ">=", "#"])
    if k < 2: return f"{c(s)} {o} {c(s)}"
    if k < 4: return f"int({n(s)}) {o} {n(0)}"
    if k == 4: return f"{d(s)} {o} {d(s)}"
    if k == 5: return f"({b(s)} {r.choice(['.and.', '.or.'])} {b(s)})"
    if k == 6: return f".not. ({b(s)})"
    if k == 7: return f"{c(0)} $ {c(s)}"
    if k == 8: return f"{r.choice(['empty', 'isalpha', 'isupper', 'islower'])}({c(s)})"
    return f"({c(s)}) == {c(s)}"
i = 0
while i < L:
    e = r.choice([n, n, c, c, d, b])(r.randint(1, 3)); k = "[]" if e in C else "||"
    if len(e) < 200: print(f'? "{i}", {e}, "|"'); i += 1

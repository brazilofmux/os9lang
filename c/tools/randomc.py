#!/usr/bin/env python3
"""randomc.py SEED FOLDER [SIZE]   writes FOLDER/rSEED.c, a random C program, and FOLDER/rSEED.exp, what it
must print. It is worked out here, with an int of 16 bits. What C leaves open is not in it: two
changes of a variable in one expression, or a call that changes what is read next to it."""
import random, sys
BIG = int(sys.argv[3]) if len(sys.argv) > 3 else 1; seed = int(sys.argv[1]); r = random.Random(seed)
def wrap(t, v):
    if t == "int": return (v + 32768) % 65536 - 32768
    if t == "unsigned": return v % 65536
    if t == "long": return (v + 2**31) % 2**32 - 2**31
    if t == "unsigned long": return v % 2**32
    if t == "char": return (v + 128) % 256 - 128
    return v % 256
TYPES = ["int", "int", "int", "unsigned", "char", "unsigned char"] + ["long", "long", "unsigned long"] * (seed % 3 != 0)
RANK = ["int", "unsigned", "long", "unsigned long"]
up = lambda t: t if t in RANK else "int"
both = lambda a, b: max(up(a), up(b), key=RANK.index)
ctype = lambda v: "int" if v < 32768 else "unsigned" if v < 65536 else "long" if v < 2**31 else "unsigned long"

class Skip(Exception): pass          # a program that divides by 0 or shifts too far, or runs too long
class Stop(Exception): pass
glob = {f"g{i}": r.choice(TYPES) for i in range(6)}
arrs = {f"a{i}": (r.choice(TYPES), r.choice([4, 8, 16])) for i in range(4)}
# structs: an array of each, whose field f is kept as the array "s0.f"
structs = {f"s{i}": ([(f"m{k}", r.choice(TYPES)) for k in range(r.randrange(1, 7))], r.choice([2, 4])) for i in range(2)}
for a, (fs, n) in structs.items():
    for f, t in fs: arrs[f"{a}.{f}"] = (t, n)
changes = {a: (r.choice(fs)[0], r.choice(["+", "-", "^", "*"]), r.choice(fs)[0]) for a, (fs, n) in structs.items()}   # what change_s0(x, v) does
funcs = []                           # name, result, parameters' types, body, locals
steps = 0

# expressions: (kind, ...); each function gives text; run() its type and value
def leaf(sc):
    k = r.randrange(10)
    if k < 3: return ("con", r.choice([0, 1, 2, 3, 5, 10, 100, 255, 256, 1000, 32767, r.randrange(32768)]))
    if k == 3: return ("con", r.choice([r.randrange(32768, 65536), r.randrange(65536, 2**32), 65536 << r.randrange(16)]) if "long" in TYPES else r.randrange(32768, 65536))
    if k < 8: return ("var", r.choice(sc["vars"]))
    return ("elt", r.choice(list(arrs)), small(sc, 0))
def small(sc, d): return ("var", r.choice(sc["loops"])) if sc["loops"] and r.random() < .7 else ("con", r.randrange(4)) if d == 0 or r.random() < .5 else expr(sc, d)
OPS = "+ - * / % & | ^ << >> == != < <= > >=".split()
def odd(op, b): return ("bin", "|", b, ("con", 1)) if op in ("/", "%") and r.random() < .97 else b      # never 0
def expr(sc, d):
    if d <= 0 or r.random() < .15: return leaf(sc)
    k = r.randrange(20)
    if k < 11: op = r.choice(OPS); a, b = expr(sc, d - 1), expr(sc, d - 1); return ("bin", op, a, odd(op, b))
    if k < 13: return ("un", r.choice("-~!"), expr(sc, d - 1))
    if k == 13: return ("log", r.choice(["&&", "||"]), expr(sc, d - 1), expr(sc, d - 1))
    if k == 14: return ("cond", expr(sc, d - 1), expr(sc, d - 1), expr(sc, d - 1))
    if k == 15: return ("cast", r.choice(TYPES), expr(sc, d - 1))
    if k == 16: return ("elt", r.choice(list(arrs)), expr(sc, d - 1))
    if k == 17: return ["ptr", r.choice(list(arrs)), small(sc, 0), r.randrange(3)]
    return leaf(sc)
def lval(sc):
    if r.random() < .6: return ("var", r.choice(sc["free"]))
    return ("elt", r.choice(list(arrs)), small(sc, 1))
def text(e):
    k = e[0]
    if k == "con": return str(e[1]) if e[1] < 32768 else hex(e[1]) if e[1] % 2 == 0 else f"{e[1]}u" if ctype(e[1]) != "long" else f"{e[1]}"
    if k == "var": return e[1]
    if k in ("elt", "ptr") and "." in e[1]:
        a, f = e[1].split("."); i = f"({text(e[2])} & {arrs[e[1]][1] - 1})"
        if k == "ptr": e[3] = 0; i = f"({text(e[2])} & {arrs[e[1]][1] // 2 - 1})"
        return f"({a} + {i})->{f}" if e[2][0] == "con" else f"{a}[{i}].{f}"
    if k == "copy": return f"{e[1]}[{text(e[2])} & {structs[e[1]][1] - 1}] = {e[1]}[{text(e[3])} & {structs[e[1]][1] - 1}]"
    if k == "chg": return f"{e[1]}[{text(e[2])} & {structs[e[1]][1] - 1}] = change_{e[1]}(7, {e[1]}[{text(e[3])} & {structs[e[1]][1] - 1}], {text(e[4])})"
    if k == "elt": return f"{e[1]}[{text(e[2])} & {arrs[e[1]][1] - 1}]"
    if k == "ptr":
        n = arrs[e[1]][1]; i = f"({text(e[2])} & {n // 2 - 1})"
        return [f"*({e[1]} + {i})", f"(&{e[1]}[1])[{i}]", f"*(&{e[1]}[{n - 1}] - {i})"][e[3]]
    if k == "bin":
        if e[1] in ("<<", ">>"): return f"({text(e[2])} {e[1]} ({text(e[3])} & 15))"
        return f"({text(e[2])} {e[1]} {text(e[3])})"
    if k == "un": return f"({e[1]} {text(e[2])})"
    if k == "log": return f"({text(e[2])} {e[1]} {text(e[3])})"
    if k == "cond": return f"({text(e[1])} ? {text(e[2])} : {text(e[3])})"
    if k == "cast": return f"(({e[1]}){text(e[2])})"
    if k == "call": return f"{e[1]}({', '.join(text(a) for a in e[2])})"
    if k == "asg": return f"{text(e[1])} = {text(e[2])}"
    if k == "op": return f"{text(e[2])} {e[1]}= " + (f"({text(e[3])} & 15)" if e[1] in ("<<", ">>") else text(e[3]))
    if k == "inc": return text(e[1]) + e[2] if e[3] else e[2] + text(e[1])
def lget(e, env):
    if e[0] == "var":
        d = env if e[1] in env else mem
        return d, e[1]
    n = arrs[e[1]][1]; i = val(e[2], env)[1]
    if e[0] == "elt": i &= n - 1
    else: i &= n // 2 - 1; i = i if e[3] == 0 else i + 1 if e[3] == 1 else n - 1 - i
    return mem[e[1]], i
def rd(d, k): x = d[k]; return x if isinstance(x, tuple) else (d["t"], x)
def wr(d, k, v): 
    t = rd(d, k)[0]; v = wrap(t, v)
    if isinstance(d[k], tuple): d[k] = (t, v)
    else: d[k] = v
    return t, v
def arith(op, a, b):
    ta, a = up(a[0]), a[1]; tb, b = up(b[0]), b[1]
    if op in ("<<", ">>"): b &= 15; t = ta
    else: t = both(ta, tb); a, b = wrap(t, a), wrap(t, b)
    if op in ("/", "%"):
        if b == 0: raise Skip
        q = abs(a) // abs(b) * (1 if (a < 0) == (b < 0) else -1)
        return t, wrap(t, q if op == "/" else a - q * b)
    if op in OPS[10:]: return "int", int(dict(zip(OPS[10:], (a == b, a != b, a < b, a <= b, a > b, a >= b)))[op])
    return t, wrap(t, {"+": lambda: a + b, "-": lambda: a - b, "*": lambda: a * b, "&": lambda: a & b, "|": lambda: a | b, "^": lambda: a ^ b, "<<": lambda: a << b, ">>": lambda: a >> b}[op]())
def val(e, env):
    global steps
    steps += 1
    if steps > 60000 * BIG: raise Skip
    k = e[0]
    if k == "con": return ctype(e[1]), e[1]
    if k in ("var", "elt", "ptr"): return rd(*lget(e, env))
    if k == "bin": return arith(e[1], val(e[2], env), val(e[3], env))
    if k == "un":
        t, v = val(e[2], env); t = up(t)
        return ("int", int(not v)) if e[1] == "!" else (t, wrap(t, -v if e[1] == "-" else ~v))
    if k == "log":
        a = val(e[2], env)[1]
        if bool(a) == (e[1] == "||"): return "int", int(bool(a))
        return "int", int(bool(val(e[3], env)[1]))
    if k == "cond":
        c = val(e[1], env)[1]; t = both(typ(e[2], env), typ(e[3], env))
        return t, wrap(t, val(e[2 if c else 3], env)[1])
    if k == "cast": return e[1], wrap(e[1], val(e[2], env)[1])
    if k == "call": return call(e[1], [val(a, env)[1] for a in e[2]])
    if k in ("copy", "chg"):
        fs, n = structs[e[1]]; to, frm = val(e[2], env)[1] & n - 1, val(e[3], env)[1] & n - 1
        x = {f: rd(mem[f"{e[1]}.{f}"], frm) for f, _ in fs}
        if k == "chg":
            v = val(e[4], env); f, op, g = changes[e[1]]; v = ("long", wrap("long", v[1])); t = dict(fs)
            x[f] = (t[f], wrap(t[f], arith(op, x[g], v)[1]))
            f2 = fs[0][0]; x[f2] = (t[f2], wrap(t[f2], arith("+", x[f2], ("int", wrap("int", v[1])))[1]))
        for f, _ in fs: wr(mem[f"{e[1]}.{f}"], to, x[f][1])
        return "int", 0
    if k == "asg": v = val(e[2], env)[1]; d, i = lget(e[1], env); return wr(d, i, v)
    if k == "op": b = val(e[3], env); d, i = lget(e[2], env); return wr(d, i, arith(e[1], rd(d, i), b)[1])
    if k == "inc":
        d, i = lget(e[1], env); old = rd(d, i); new = wr(d, i, old[1] + (1 if e[2] == "++" else -1)); return old if e[3] else new
def typ(e, env):
    k = e[0]
    if k == "con": return ctype(e[1])
    if k in ("var", "elt", "ptr"): return rd(*lget(("con",) and e if k == "var" else (k, e[1], ("con", 0)) + tuple(e[3:]), env))[0]
    if k == "bin":
        if e[1] in OPS[10:]: return "int"
        a, b = up(typ(e[2], env)), up(typ(e[3], env))
        return a if e[1] in ("<<", ">>") else both(a, b)
    if k == "un": return "int" if e[1] == "!" else up(typ(e[2], env))
    if k == "log": return "int"
    if k == "cond": return both(typ(e[2], env), typ(e[3], env))
    if k == "cast": return e[1]

def simple(sc):
    k = r.randrange(15); D = r.randrange(1, 4)
    if k < 5: return ("asg", lval(sc), expr(sc, D))
    if k < 8: op = r.choice(OPS[:10]); return ("op", op, lval(sc), odd(op, expr(sc, D)))
    if k == 8: return ("asg", ("var", r.choice(sc["free"])), ("inc", ("elt", r.choice(list(arrs)), small(sc, 0)), r.choice(["++", "--"]), r.randrange(2)))
    if k == 9: return ("asg", ("var", r.choice(sc["free"])), ("asg", ("elt", r.choice(list(arrs)), small(sc, 0)), expr(sc, D)))
    if k == 10 and funcs:
        f = r.choice(funcs); c = ("call", f[0], [expr(sc, 1) for _ in f[2]])
        return ("asg", ("var", r.choice(sc["free"])), c)
    if k == 12: return ("copy", r.choice(list(structs)), small(sc, 0), small(sc, 0))
    if k > 12: return ("chg", r.choice(list(structs)), small(sc, 0), small(sc, 0), ("bin", r.choice(["+", "-", "^"]), small(sc, 1), small(sc, 1)))
    return ("inc", lval(sc), r.choice(["++", "--"]), r.randrange(2))
def stmts(sc, d, n): return [stmt(sc, d) for _ in range(n)]
def stmt(sc, d):
    k = r.randrange(16)
    if d and k == 0: return ("if", expr(sc, 2), stmts(sc, d - 1, r.randrange(1, 4)), stmts(sc, d - 1, r.randrange(3)))
    if d and k in (1, 2, 3):
        free = [v for v in sc["ctr"] if v not in sc["loops"]]
        if free:
            v = r.choice(free); inner = dict(sc, loops=sc["loops"] + [v]); a = r.randrange(-3, 5); n = r.randrange(1, 9)
            f = r.choice(["for", "for", "while", "do", "down", "limit"])
            return (f, v, a, a + n, stmts(inner, d - 1, r.randrange(1, 4)), r.choice(["", "", "break", "continue"]), expr(inner, 1))
    if d and k == 4:
        cs = r.sample([0, 1, 2, 3, 4, 5, -1, 100, 7, 8], r.randrange(1, 6))
        if r.random() < .4:             # with a long: some cases differ only in one half
            cs = r.sample([0, 1, 2, 3, 65535, 65536, 65537, 65538, -65536, -1, -2, 131072, -65535, 2147483647], r.randrange(2, 9))
            m = r.choice([3, 65537, 65539, 131073, 0xffff0003, 0xffffffff])
            return ("lswitch", ("bin", "&", expr(sc, 1), ("con", m)), [(c, stmts(sc, d - 1, r.randrange(3)), r.random() < .7) for c in cs], stmts(sc, d - 1, 1) if r.random() < .6 else None)
        return ("switch", ("bin", "&", expr(sc, 1), ("con", 7)), [(c, stmts(sc, d - 1, r.randrange(3)), r.random() < .7) for c in cs], stmts(sc, d - 1, 1) if r.random() < .6 else None)
    return ("expr", simple(sc))
def show(s, ind, o):
    p = "    " * ind; k = s[0]
    def body(b):
        for x in b: show(x, ind + 1, o)
    if k == "expr": o.append(p + text(s[1]) + ";")
    elif k == "if":
        o.append(p + f"if ({text(s[1])}) {{"); body(s[2])
        if s[3]: o.append(p + "} else {"); body(s[3])
        o.append(p + "}")
    elif k in ("switch", "lswitch"):
        o.append(p + f"switch (({'long' if k == 'lswitch' else 'int'}){text(s[1])}) {{")
        for c, b, brk in s[2]:
            o.append(p + f"case {c}:"); body(b)
            o.append(p + ("    break;" if brk else "    ;"))
        if s[3] is not None: o.append(p + "default:"); body(s[3])
        o.append(p + "}")
    else:
        _, v, a, b, bd, extra, c = s
        head = {"for": f"for ({v} = {a}; {v} < {b}; {v}++) {{", "while": f"{v} = {a};\n{p}while ({v} < {b}) {{", "do": f"{v} = {a};\n{p}do {{",
                "down": f"for ({v} = {b}; {v} > {a}; {v}--) {{", "limit": f"lim = {b - 1};\n{p}for ({v} = {a}; {v} <= lim; ++{v}) {{"}[k]
        o.append(p + head)
        if k in ("while", "do"): o.append(p + f"    {v}++;")
        if k == "limit" : bd = [x for x in bd if x[0] == "expr"]
        half = len(bd) // 2
        for x in bd[:half]: show(x, ind + 1, o)
        if extra: o.append(p + f"    if ({text(c)}) {extra};")
        for x in bd[half:]: show(x, ind + 1, o)
        o.append(p + ("}" if k != "do" else f"}} while ({v} < {b});"))
class Brk(Exception): pass
def run(s, env):
    k = s[0]
    if k == "expr": val(s[1], env)
    elif k == "if":
        for x in s[2 if val(s[1], env)[1] else 3]: run(x, env)
    elif k in ("switch", "lswitch"):
        v = val(s[1], env)[1]
        if k == "lswitch": v = wrap("long", v)
        on = [i for i, c in enumerate(s[2]) if c[0] == v]
        if on: 
            for c, b, brk in s[2][on[0]:]:
                for x in b: run(x, env)
                if brk: return
        if s[3] is not None:
            for x in s[3]: run(x, env)
    else:
        _, v, a, b, bd, extra, c = s; half = len(bd) // 2
        if k == "limit": env["lim"] = ("int", b - 1); bd = [x for x in bd if x[0] == "expr"]; half = len(bd) // 2
        env[v] = ("int", b if k == "down" else a)
        while True:
            i = env[v][1]
            if k != "do" and not (i > a if k == "down" else i < b): break
            if k in ("while", "do"): env[v] = ("int", i + 1)
            for x in bd[:half]: run(x, env)
            go = True
            if extra and val(c, env)[1]:
                if extra == "break": break
                go = False
            if go:
                for x in bd[half:]: run(x, env)
            if k not in ("while", "do"): env[v] = ("int", env[v][1] + (-1 if k == "down" else 1))
            if k == "do" and not env[v][1] < b: break
def call(name, args):
    f = next(x for x in funcs if x[0] == name); env = {p: (t, wrap(t, v)) for (p, t), v in zip(f[2], args)}
    for v, t in f[4].items(): env[v] = (t, 0)
    for x in f[3]: run(x, env)
    return f[1], wrap(f[1], val(f[5], env)[1])
def scope(ps, main):
    loc = {f"{'v' if main else 'w'}{i}": r.choice(TYPES) for i in range(r.randrange(2, 7))}
    vs = list(loc) + [p for p, _ in ps]; free = vs + list(glob)
    ctr = ["i", "j", "k"]; al = {**loc, "i": "int", "j": "int", "k": "int", "lim": "int"}
    return dict(vars=free + ctr, free=free, loops=[], ctr=ctr), al
for i in range(r.randrange(1, 4) * BIG):
    ps = [(f"p{k}", r.choice(TYPES)) for k in range(r.randrange(1, 4))]; sc, loc = scope(ps, False)
    funcs.append((f"f{i}", r.choice(TYPES), ps, stmts(sc, 1, r.randrange(1, 4)), loc, expr(sc, 2)))
sc, loc = scope([], True); body = stmts(sc, 3, r.randrange(8, 16) * BIG)
mem = {g: (t, 0) for g, t in glob.items()}
for a, (t, n) in arrs.items(): mem[a] = {"t": t, **{i: wrap(t, wrap('int', i * 7919)) for i in range(n)}}
env = {v: (t, 0) for v, t in loc.items()}
init = lambda t, i, n: str(wrap(t, wrap('int', i * 7919))) if i else '0'
out = []; o = ["int putchar(int c);", "void num(unsigned long n) { if (n > 9) num(n / 10); putchar(n % 10 + '0'); }", "void show(unsigned long n) { num(n); putchar(' '); }", ""]
o += [f"{t} {g};" for g, t in glob.items()] + [f"{t} {a}[{n}] = {{ {', '.join(init(t, i, n) for i in range(n))} }};" for a, (t, n) in arrs.items() if "." not in a]
for a, (fs, n) in structs.items():
    o.append(f"struct {a} {{ {' '.join(t + ' ' + f + ';' for f, t in fs)} }} {a}[{n}] = {{ " + ", ".join("{ " + ", ".join(init(t, i, n) for f, t in fs) + " }" for i in range(n)) + " };")
    f, op, g = changes[a]
    o.append(f"struct {a} change_{a}(char c, struct {a} x, long v) {{ x.{f} = x.{g} {op} v; x.{fs[0][0]} += (int)v; return x; }}")
def decl(loc):
    return [f"    {t} {v} = 0;" for v, t in loc.items()]
for f in funcs:
    o += ["", f"{f[1]} {f[0]}({', '.join(t + ' ' + p for p, t in f[2])})", "{"] + decl(f[4])
    for s in f[3]: show(s, 1, o)
    o += [f"    return {text(f[5])};", "}"]
o += ["", "int main(void)", "{"] + decl(loc)
o += ["    i = 0;"]
def dump():
    names = [v for v in loc if v not in ("i", "j", "k", "lim")] + list(glob)
    o.append("    " + " ".join(f"show({v});" for v in names) + " putchar('\\n');")
    out.append("".join(f"{rd(env if v in env else mem, v)[1] % 2**32} " for v in names))
try:
    for s in body: show(s, 1, o); run(s, env); dump()
    for a, (t, n) in arrs.items():
        o.append(f"    for (i = 0; i < {n}; i++) show({a.replace('.', '[i].') if '.' in a else a + '[i]'}); putchar('\\n');")
        out.append("".join(f"{mem[a][i] % 2**32} " for i in range(n)))
except Skip: sys.exit(1)
o += ["    return 0;", "}"]
open(f"{sys.argv[2]}/r{seed}.c", "w").write("\n".join(o) + "\n"); open(f"{sys.argv[2]}/r{seed}.exp", "w").write("\n".join(out) + "\n")

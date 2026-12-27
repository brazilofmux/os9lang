#!/usr/bin/env python3
"""randomlisp.py SEED [FORMS]: a program of random forms; each prints what it is and what it should be, as an evaluator in here has it.
What is wrong is printed with (wrong ...); a program that is right prints the number of its forms only."""
import random, sys
R = random.Random(int(sys.argv[1])); N = int(sys.argv[2]) if len(sys.argv) > 2 else 60
class Bad(Exception): pass
LO, HI = -16384, 16383
def num(n):
    if not LO <= n <= HI: raise Bad
    return n
class Fn:
    def __init__(s, params, rest, body, env): s.p, s.r, s.b, s.e = params, rest, body, env
def show(v):
    if v is True: return "t"
    if v is None: return "nil"
    if isinstance(v, tuple): return "(%s . %s)" % (show(v[0]), show(v[1]))
    return str(v)
steps = 0
glob = {}
def ev(x, e):
    global steps
    steps += 1
    if steps > 3000: raise Bad
    if isinstance(x, (int, bool)) or x is None: return x
    if isinstance(x, str):
        while e:
            if x in e[0]: return e[0][x]
            e = e[1]
        return glob[x]
    o, a = x[0], x[1:]
    if o == "quote": return a[0]
    if o == "if": return ev(a[1], e) if ev(a[0], e) is not None else ev(a[2], e)
    if o == "progn":
        v = None
        for y in a: v = ev(y, e)
        return v
    if o in ("let", "let*"):
        n = ({}, e)
        if o == "let": n = ({v: ev(y, e) for v, y in a[0]}, e)
        else:
            for v, y in a[0]: n = ({v: ev(y, n)}, n)
        return ev(("progn",) + a[1:], n)
    if o == "setq":
        v = ev(a[1], e); f = e
        while f:
            if a[0] in f[0]: f[0][a[0]] = v; return v
            f = f[1]
        glob[a[0]] = v; return v
    if o == "and":
        v = True
        for y in a:
            v = ev(y, e)
            if v is None: return None
        return v
    if o == "or":
        for y in a:
            v = ev(y, e)
            if v is not None: return v
        return None
    if o == "cond":
        for c in a:
            v = ev(c[0], e)
            if v is not None: return ev(("progn",) + c[1:], e) if len(c) > 1 else v
        return None
    if o == "while":
        while ev(a[0], e) is not None: ev(("progn",) + a[1:], e)
        return None
    if o == "lambda":
        p = list(a[0]); r = None
        if "&rest" in p: r = p[-1]; p = p[:-2]
        return Fn(p, r, a[1:], e)
    if o == "funcall" or isinstance(o, tuple):
        if o == "funcall": f = ev(a[0], e); w = [ev(y, e) for y in a[1:]]
        else: f = ev(o, e); w = [ev(y, e) for y in a]
        if not isinstance(f, Fn) or len(w) < len(f.p) or (len(w) > len(f.p) and not f.r): raise Bad
        n = dict(zip(f.p, w))
        if f.r:
            l = None
            for y in reversed(w[len(f.p):]): l = (y, l)
            n[f.r] = l
        return ev(("progn",) + f.b, (n, f.e))
    w = [ev(y, e) for y in a]
    if o in ("+", "-", "*", "<", ">", "<=", ">=", "=", "div", "mod"):
        if any(type(y) is not int for y in w): raise Bad
        if o == "-" and len(w) == 1: return num(-w[0])
        if o in "+-*":
            v = w[0]
            for y in w[1:]: v = num(v + y if o == "+" else v - y if o == "-" else v * y)
            return v
        if o in ("div", "mod"):
            if not w[1]: raise Bad
            return num(w[0] // w[1] if o == "div" else w[0] % w[1])
        return True if {"<": w[0] < w[1], ">": w[0] > w[1], "<=": w[0] <= w[1], ">=": w[0] >= w[1], "=": w[0] == w[1]}[o] else None
    if o == "cons": return (w[0], w[1])
    if o in ("car", "cdr"):
        if not isinstance(w[0], tuple): raise Bad
        return w[0][o == "cdr"]
    if o in ("null", "not"): return True if w[0] is None else None
    if o == "consp": return True if isinstance(w[0], tuple) else None
    if o == "eq":
        if isinstance(w[0], (tuple, Fn)) or isinstance(w[1], (tuple, Fn)): raise Bad
        return True if type(w[0]) is type(w[1]) and w[0] == w[1] else None
    if o == "list":
        l = None
        for y in reversed(w): l = (y, l)
        return l
    raise Exception(o)
def text(x):
    if x is True: return "t"
    if x is None: return "nil"
    if isinstance(x, tuple):
        if x[0] == "quote": return "'" + show(x[1])
        if x[0] in ("let", "let*"): return "(%s (%s) %s)" % (x[0], " ".join("(%s %s)" % (v, text(y)) for v, y in x[1]), " ".join(map(text, x[2:])))
        if x[0] == "lambda": return "(lambda (%s) %s)" % (" ".join(x[1]), " ".join(map(text, x[2:])))
        if x[0] == "cond": return "(cond %s)" % " ".join("(" + " ".join(map(text, c)) + ")" for c in x[1:])
        return "(" + " ".join(map(text, x)) + ")"
    return str(x)
n = 0
def new():
    global n
    n += 1; return "v%d" % n
def const():
    k = R.random()
    if k < .6: return R.randrange(-9, 30)
    if k < .7: return R.choice([LO, HI, 128, -129, 255, 1000, -300])
    if k < .8: return None
    if k < .9: return True
    return ("quote", (R.randrange(9), (True, (R.randrange(9), None))))
def pick(vs): return R.choice(vs[-4:]) if R.random() < .6 else R.choice(vs)     # rather a new one
def gen(d, vs, fs):         # vs: the variables that are there; fs: those with functions, and how many arguments
    if d <= 0 or R.random() < .08: return pick(vs) if vs and R.random() < .75 else const()
    g = lambda: gen(d - 1 - (R.random() < .3), vs, fs)
    k = R.choice(["ar"] * 6 + ["cmp"] * 3 + ["if"] * 3 + ["let"] * 4 + ["let*"] * 2 + ["setq"] * 4 + ["and", "or", "cond", "progn", "while", "cons", "car", "null", "eq", "list", "call", "call", "clo", "clo", "clo", "count", "count", "count", "rest", "direct"])
    if k == "ar":
        o = R.choice("++++---*") if R.random() < .8 else R.choice(["div", "mod"])
        if o in "+-*" and R.random() < .2: return (o, g(), g(), g())
        if o == "-" and R.random() < .1: return (o, g())
        return (o, g(), R.choice([1, 2, -1, 7]) if R.random() < .4 else g())
    if k == "cmp": return (R.choice(["<", ">", "<=", ">=", "="]), g(), g())
    if k == "if": return ("if", g(), g(), g())
    if k in ("let", "let*"):
        b, w = [], list(vs)
        for i in range(R.randrange(1, 4)):
            v = new() if R.random() < .8 or not vs else R.choice(vs)
            if v in [y[0] for y in b]: continue
            b.append((v, gen(d - 1, w if k == "let*" else vs, fs if k == "let*" else fs))); w = w + [v]
        hide = [y[0] for y in b]
        return (k, tuple(b)) + tuple(gen(d - 1, w, [f for f in fs if f[0] not in hide]) for i in range(R.randrange(1, 3))) + ((('list',) + tuple(hide),) if R.random() < .3 else ())
    if k == "setq" and vs: return ("setq", pick(vs), ("+", pick(vs), R.randrange(1, 5)) if R.random() < .4 else g())
    if k in ("and", "or", "progn"): return (k,) + tuple(g() for i in range(R.randrange(1, 4)))
    if k == "cond": return ("cond",) + tuple((g(),) + tuple(g() for j in range(R.randrange(3))) for i in range(R.randrange(1, 4)))
    if k == "while":
        i, s = new(), new(); w = vs + [s]
        return ("let", ((i, R.randrange(1, 5)), (s, g())), ("while", (">", i, 0), ("setq", s, gen(d - 1, w, fs)), ("setq", i, ("-", i, 1))), s)
    if k == "cons": return ("cons", g(), g())
    if k == "car": return (R.choice(["car", "cdr"]), ("cons", g(), g()))
    if k == "null": return (R.choice(["null", "not", "consp"]), g())
    if k == "eq": return ("eq", g(), const() if R.random() < .5 else g())
    if k == "list": return ("list",) + tuple(g() for i in range(R.randrange(4)))
    if k == "call" and fs: f = R.choice(fs); return ("funcall", f[0]) + tuple(g() for i in range(f[1]))
    if k == "clo":
        f, p = new(), [new() for i in range(R.randrange(4))]
        return ("let", ((f, ("lambda", tuple(p)) + tuple(gen(d - 1, vs + p, fs) for i in range(R.randrange(1, 3)))),)) + tuple(gen(d - 1, vs, fs + [(f, len(p))]) for i in range(R.randrange(1, 3)))
    if k == "count":        # a function that changes what is around it, called some times
        c, f, p = new(), new(), new(); w = vs + [c]
        s = lambda v, *more: ("setq", v, ("+", v, R.choice((1, 2) + more)))
        l = ("lambda", (p,), s(R.choice([c, c, p] + vs[-2:]), p)) + tuple(R.choice([lambda: s(c, p), lambda: ("setq", c, gen(d - 2, w + [p], fs)), lambda: gen(d - 1, w + [p], fs)])() for i in range(R.randrange(3))) + ((("list", c, p),) if R.random() < .5 else ())
        call = lambda: ("funcall", f, R.randrange(9))
        q = new(); b = ("let", ((c, R.randrange(20)),), ("let", ((f, l),), ("list", call(), c, R.choice([call(), s(c), g()]), call(), c)))
        return b if R.random() < .5 else ("funcall", ("lambda", (c, q), ("setq", q, l), ("list", ("funcall", q, 1), c, s(c), ("funcall", q, 2), c)), g(), None)
    if k == "rest":
        p = [new() for i in range(R.randrange(3))]; r = new()
        return ("funcall", ("lambda", tuple(p) + ("&rest", r), gen(d - 1, vs + p + [r], fs))) + tuple(g() for i in range(len(p) + R.randrange(3)))
    if k == "direct":
        p = [new() for i in range(R.randrange(3))]
        return (("lambda", tuple(p), gen(d - 1, vs + p, fs)),) + tuple(g() for i in p)
    return g()
G = ["g1", "g2", "g3"]
print("(defun check (n a b) (if (same a b) nil (progn (print (list 'wrong n a b)))))")
print("(defun same (a b) (cond ((eq a b) t) ((and (consp a) (consp b)) (and (same (car a) (car b)) (same (cdr a) (cdr b))))))")
for v in G: glob[v] = 1; print("(defglobal %s 1)" % v)
def clean(v): return not isinstance(v, Fn) and (not isinstance(v, tuple) or (clean(v[0]) and clean(v[1])))
i = 0
while i < N:
    x = gen(R.randrange(3, 7), G, []); was = dict(glob); steps = 0
    if len(text(x)) > 900 or len(text(x)) < 12: continue
    try:
        v = ev(x, None)
        if not clean(v) or not all(map(clean, glob.values())) or len(show(v)) > 100: raise Bad
    except (Bad, RecursionError): glob.clear(); glob.update(was); continue
    i += 1; fn = "f%d" % i if R.random() < .5 else None
    if fn: print("(defun %s () %s)\n(check %d (%s) '%s)" % (fn, text(x), i, fn, show(v)))
    else: print("(check %d %s '%s)" % (i, text(x), show(v)))
print("(print %d)" % N)

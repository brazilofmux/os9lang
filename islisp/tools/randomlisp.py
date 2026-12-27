#!/usr/bin/env python3
"""randomlisp.py SEED [FORMS]: a program of random forms; each prints what it is and what it should be, as an evaluator in here has it.
What is wrong is printed with (wrong ...); a program that is right prints the number of its forms only."""
import random, sys
R = random.Random(int(sys.argv[1])); N = int(sys.argv[2]) if len(sys.argv) > 2 else 60
class Bad(Exception): pass
LO, HI = -16384, 16383
def num(n):
    if n.bit_length() > 9000: raise Bad
    return n
class Fn:
    def __init__(s, params, rest, body, env): s.p, s.r, s.b, s.e = params, rest, body, env
def show(v):
    if v is True: return "t"
    if v is None: return "nil"
    if isinstance(v, tuple): return "(%s . %s)" % (show(v[0]), show(v[1]))
    return str(v)
class Exit(Exception):
    def __init__(s, to, v): s.to, s.v = to, v
steps = 0
glob = {}
dyn = {}
catches = []        # those that an exit can go to now: [tag or object, valid]
def leaving(to, v):
    i = [c[0] is to for c in catches]       # what is newer is no place to go to any more
    k = max(j for j in range(len(i)) if i[j] and catches[j][1])
    for c in catches[k + 1:]: c[1] = False
    raise Exit(catches[k], v)
def place(to, f):   # do f, inside of a place to go to
    c = [to, True]; n = len(catches); catches.append(c)
    try: return f()
    except Exit as x:
        if x.to is c: return x.v
        raise
    finally: del catches[n:]
class Block: pass
def look(e, k):
    while e:
        if k in e[0]: return e[0][k]
        e = e[1]
def throwing(to, v):
    if not any(c[0] is to and c[1] for c in catches): err("<control-error>")
    leaving(to, v)
# conditions. H: the handlers, the newest first: (function, those around it), or (None, those around it, what ignore-errors goes to)
H = None
ABOVE = {"<undefined-function>": "<undefined-entity>", "<undefined-entity>": "<program-error>", "<domain-error>": "<program-error>", "<division-by-zero>": "<arithmetic-error>"}
class Cond:
    def __init__(s, k, o=None): s.k, s.o = k, o
def below(k, c): return k == c or c in ("<error>", "<serious-condition>", "<object>") or (k in ABOVE and below(ABOVE[k], c))
def under(h, f):
    global H
    was = H; H = h
    try: return f()
    finally: H = was
def signal(c):
    h = H
    while h and h[0] is None:
        if any(x[0] is h[2] and x[1] for x in catches): leaving(h[2], None)
        h = h[1]
    if not h: raise Bad
    return under(h[1], lambda: call(h[0], [c]))
def err(k, o=None): signal(Cond(k, o)); raise Bad
def names(e, l): return ({k: v for k, v in l}, e)
def call(f, w):
    if f is None or f is True: err("<undefined-function>")
    if not isinstance(f, Fn): err("<domain-error>", f)
    if len(w) < len(f.p) or (len(w) > len(f.p) and not f.r): err("<program-error>")
    n = dict(zip(f.p, w))
    if f.r:
        l = None
        for y in reversed(w[len(f.p):]): l = (y, l)
        n[f.r] = l
    return ev(("progn",) + f.b, (n, f.e))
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
    if o == "block":
        b = Block(); return place(b, lambda: ev(("progn",) + a[1:], names(e, [(("block", a[0]), b)])))
    if o == "ignore-errors":
        b = Block(); return place(b, lambda: under((None, H, b), lambda: ev(("progn",) + a, e)))
    if o == "with-handler":
        f = ev(a[0], e)
        if not isinstance(f, Fn): err("<domain-error>", f)
        return under((f, H), lambda: ev(("progn",) + a[1:], e))
    if o == "error": err("<simple-error>")
    if o == "cerror": c = Cond("<simple-error>"); return place(c, lambda: signal(c))
    if o == "signal-condition":
        c = ev(a[0], e); k = ev(a[1], e)
        if not isinstance(c, Cond): err("<domain-error>", c)
        if k is None: signal(c); raise Bad
        return place(c, lambda: signal(c))
    if o == "continue-condition":
        c = ev(a[0], e); v = ev(a[1], e)
        if not isinstance(c, Cond): err("<domain-error>", c)
        return throwing(c, v)
    if o == "domain-error-object":
        c = ev(a[0], e)
        if not isinstance(c, Cond) or c.k != "<domain-error>": err("<domain-error>", c)
        return c.o
    if o == "instancep":
        c = ev(a[0], e)
        if not isinstance(c, Cond): raise Bad
        return True if below(c.k, a[1][1]) else None
    if o == "return-from":
        b = look(e, ("block", a[0])); return throwing(b, ev(a[1], e))
    if o == "catch":
        c = ev(a[0], e); return place(TAGS[c], lambda: ev(("progn",) + a[1:], e))
    if o == "throw":
        c = ev(a[0], e); v = ev(a[1], e); return throwing(TAGS[c], v)
    if o == "tagbody":
        b = Block(); i = 0; f = names(e, [(("tag", y), (b, k)) for k, y in enumerate(a) if isinstance(y, str)])
        while i is not None:
            def run(i):
                for y in a[i:]:
                    if not isinstance(y, str): ev(y, f)
            i = place(b, lambda: run(i))
        return None
    if o == "go":
        b, k = look(e, ("tag", a[0])); return throwing(b, k)
    if o == "unwind-protect":
        try: v = ev(a[0], e)
        except Exit as x: ev(("progn",) + a[1:], e); raise
        ev(("progn",) + a[1:], e); return v
    if o == "dynamic": return dyn[a[0]]
    if o == "set-dynamic": v = ev(a[0], e); dyn[a[1]] = v; return v
    if o == "dynamic-let":
        w = [(v, ev(y, e)) for v, y in a[0]]; was = [(v, dyn[v]) for v, y in w]
        for v, y in w: dyn[v] = y
        try: return ev(("progn",) + a[1:], e)
        finally:
            for v, y in reversed(was): dyn[v] = y
    if o in ("flet", "labels"):
        n = ({}, e)
        for f in a[0]: n[0][("fun", f[0])] = Fn(list(f[1]), None, f[2:], n if o == "labels" else e)
        return ev(("progn",) + a[1:], n)
    if o == "case":
        v = ev(a[0], e)
        if isinstance(v, (tuple, Fn, Cond)): raise Bad
        for c in a[1:]:
            if c[0] is True or any(type(k) is type(v) and k == v for k in c[0]): return ev(("progn",) + c[1:], e)
        return None
    if o == "for":
        n = ({c[0]: ev(c[1], e) for c in a[0]}, e)
        while ev(a[1][0], n) is None:
            ev(("progn",) + a[2:], n); w = [(c[0], ev(c[2], n)) for c in a[0] if len(c) > 2]
            for v, y in w: n[0][v] = y
        return ev(("progn",) + a[1][1:], n)
    if o == "lambda":
        p = list(a[0]); r = None
        if "&rest" in p: r = p[-1]; p = p[:-2]
        return Fn(p, r, a[1:], e)
    if o == "funcall" or isinstance(o, tuple):
        if o == "funcall": f = ev(a[0], e); w = [ev(y, e) for y in a[1:]]
        else: f = ev(o, e); w = [ev(y, e) for y in a]
        return call(f, w)
    w = [ev(y, e) for y in a]
    f = look(e, ("fun", o))
    if f: return ev(("progn",) + f.b, (dict(zip(f.p, w)), f.e))
    if o in ("+", "-", "*", "<", ">", "<=", ">=", "=", "div", "mod"):
        def ok(y):
            if type(y) is not int: err("<domain-error>", y)
        ok(w[0])
        if o == "-" and len(w) == 1: return num(-w[0])
        ok(w[1])
        if o in "+-*":
            v = w[0]
            for y in w[1:]: ok(y); v = num(v + y if o == "+" else v - y if o == "-" else v * y)
            return v
        if o in ("div", "mod"):
            if not w[1]: err("<division-by-zero>")
            return num(w[0] // w[1] if o == "div" else w[0] % w[1])
        return True if {"<": w[0] < w[1], ">": w[0] > w[1], "<=": w[0] <= w[1], ">=": w[0] >= w[1], "=": w[0] == w[1]}[o] else None
    if o == "cons": return (w[0], w[1])
    if o in ("car", "cdr"):
        if not isinstance(w[0], tuple): err("<domain-error>", w[0])
        return w[0][o == "cdr"]
    if o in ("null", "not"): return True if w[0] is None else None
    if o == "consp": return True if isinstance(w[0], tuple) else None
    if o == "eq":
        if isinstance(w[0], (tuple, Fn, Cond)) or isinstance(w[1], (tuple, Fn, Cond)): raise Bad
        if any(type(y) is int and not LO <= y <= HI for y in w): raise Bad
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
        body = lambda l: " ".join(map(text, l))
        if x[0] == "dynamic-let": return "(dynamic-let (%s) %s)" % (" ".join("(%s %s)" % (v, text(y)) for v, y in x[1]), body(x[2:]))
        if x[0] in ("flet", "labels"): return "(%s (%s) %s)" % (x[0], " ".join("(%s (%s) %s)" % (f[0], " ".join(f[1]), body(f[2:])) for f in x[1]), body(x[2:]))
        if x[0] == "case": return "(case %s %s)" % (text(x[1]), " ".join("(%s %s)" % ("t" if c[0] is True else "(" + " ".join(map(show, c[0])) + ")", body(c[1:])) for c in x[2:]))
        if x[0] == "for": return "(for (%s) (%s) %s)" % (" ".join("(%s %s)" % (c[0], body(c[1:])) for c in x[1]), body(x[2]), body(x[3:]))
        if x[0] == "lambda": return "(lambda (%s) %s)" % (" ".join(x[1]), " ".join(map(text, x[2:])))
        if x[0] == "cond": return "(cond %s)" % " ".join("(" + " ".join(map(text, c)) + ")" for c in x[1:])
        return "(" + " ".join(map(text, x)) + ")"
    return str(x)
TAGS = {k: Block() for k in ("ta", "tb", "tc")}
exits = []          # what is around: ("return-from", name), ("go", tag): from there it is lexical
n = 0
def around(l, f):
    exits.extend(l)
    try: return f()
    finally: del exits[len(exits) - len(l):]
def leave(g):
    k = R.random()
    if k < .75 and exits:
        x = R.choice(exits[-5:])
        return (x[0], x[1], g()) if x[0] == "return-from" else x
    return ("throw", ("quote", R.choice(list(TAGS))), g())
def new():
    global n
    n += 1; return "v%d" % n
def const():
    k = R.random()
    if k < .6: return R.randrange(-9, 30)
    if k < .7: return R.choice([LO, HI, 40000, -70000, 2 ** 31 - 1, 10 ** 12, 128, -129, 255, 1000, -300])
    if k < .8: return None
    if k < .9: return True
    return ("quote", (R.randrange(9), (True, (R.randrange(9), None))))
def pick(vs): return R.choice(vs[-4:]) if R.random() < .6 else R.choice(vs)     # rather a new one
def gen(d, vs, fs):         # vs: the variables that are there; fs: those with functions, and how many arguments
    if d <= 0 or R.random() < .08: return pick(vs) if vs and R.random() < .75 else const()
    g = lambda: gen(d - 1 - (R.random() < .3), vs, fs)
    k = R.choice(["ar"] * 6 + ["cmp"] * 3 + ["if"] * 3 + ["let"] * 4 + ["let*"] * 2 + ["setq"] * 4 + ["and", "or", "cond", "progn", "while", "cons", "car", "null", "eq", "list", "call", "call", "clo", "clo", "clo", "count", "count", "count", "rest", "direct"] + ["block"] * 3 + ["catch"] * 2 + ["leave"] * 4 + ["tags", "protect", "protect", "dynlet", "dynlet", "dynamic", "dynamic", "setdyn", "flet", "labels", "case", "for", "fleave"] + ["ignore"] * 4 + ["handler"] * 5 + ["error"] * 5 + ["cerror"] * 4)
    some = lambda w=None, f=None: tuple(gen(d - 1, vs if w is None else w, fs if f is None else f) for i in range(R.randrange(1, 3)))
    if k == "leave": return ("if", g(), leave(g), g()) if R.random() < .7 else leave(g)
    if k == "block":
        b = "b%d" % R.randrange(9); return ("block", b) + around([("return-from", b)], some)
    if k == "ignore": return ("ignore-errors",) + some() + ((("error", '"x"'),) if R.random() < .2 else ())
    if k == "error": return R.choice([lambda: ("error", '"x"'), lambda: (R.choice(["car", "cdr"]), g()), lambda: ("div", g(), 0), lambda: ("+", g(), ("quote", (1, None))), lambda: ("funcall", g())])()
    if k == "cerror": return ("cerror", '"go on"', '"y"')
    if k == "handler":
        c, b = new(), "b%d" % R.randrange(9); w = vs + [c]
        def what():     # rather something with sense
            k = R.random()
            if k < .5: return ("continue-condition", c, gen(d - 2, w, fs))
            if k < .8: return ("return-from", b, R.choice([lambda: gen(d - 2, w, fs), lambda: ("list", 1, ("ignore-errors", ("domain-error-object", c)))])())
            if k < .9: return ("signal-condition", c, R.choice([None, True]))
            return leave(lambda: gen(d - 2, w, fs))
        test = ("instancep", c, ("class", R.choice(["<error>", "<domain-error>", "<arithmetic-error>", "<simple-error>", "<program-error>", "<control-error>"])))
        h = ("lambda", (c,)) + ((("setq", R.choice(vs), gen(d - 2, w, fs)),) if R.random() < .3 and vs else ()) + (("if", test, what(), what()),)
        return ("block", b, ("with-handler", h) + around([("return-from", b)], some))
    if k == "catch":
        c = R.choice(list(TAGS)); return ("catch", ("quote", c)) + around([("throw", ("quote", c), None)] * 0, some)
    if k == "tags":
        i, l = new(), [new() for j in range(R.randrange(1, 4))]; w = vs + [i]       # each go counts
        def item(): x = around([("go", y) for y in l], lambda: gen(d - 1, w, fs)); return x if isinstance(x, tuple) else ("setq", i, ("+", i, 1))
        y = sum(([z, ("setq", i, ("+", i, 1)), ("if", (">", i, 4), ("return-from", "bt", ("list", i) + tuple(vs[-2:])), None), item()] for z in l), [])
        return ("block", "bt", ("let", ((i, 0),), ("tagbody",) + tuple(y), i))
    if k == "protect": return ("unwind-protect", g(), *(("setq", R.choice(vs), g()) if R.random() < .6 and vs else g() for i in range(R.randrange(1, 3))))
    if k == "dynamic": return ("dynamic", R.choice(["d1", "d2"]))
    if k == "setdyn": return ("set-dynamic", g(), R.choice(["d1", "d2"]))
    if k == "dynlet": return ("dynamic-let", tuple((v, g()) for v in R.sample(["d1", "d2"], R.randrange(1, 3)))) + some() + ((("list", ("dynamic", "d1"), ("dynamic", "d2")),) if R.random() < .3 else ())
    if k in ("flet", "labels"):
        l = [("%s" % new(), [new() for i in range(R.randrange(3))]) for j in range(R.randrange(1, 3))]
        f = tuple((x, tuple(p)) + tuple(gen(d - 1, vs + p, fs) for i in range(R.randrange(1, 3))) for x, p in l)
        call = lambda: (lambda x: (x[0],) + tuple(g() for i in x[1]))(R.choice(l))
        if k == "labels":       # one that counts down, maybe in a place where that is a loop
            c, m, s = new(), new(), new(); w = vs + [m, s]; again = (c, ("-", m, 1), gen(d - 2, w, fs))
            f += ((c, (m, s), ("if", ("<", m, 1), s, R.choice([again, again, ("list", again, m), ("let", ((new(), s),), again), ("cond", (gen(d - 2, w, fs), again), (True, s))]))),); call0 = call
            call = lambda: (c, R.randrange(9), g()) if R.random() < .6 else call0()
        return (k, f) + tuple(call() if R.random() < .6 else ("list", call(), call()) for i in range(R.randrange(1, 3)))
    if k == "case":
        ks = R.sample(range(12), 9)
        return ("case", ("mod", g(), 9) if R.random() < .5 else g()) + tuple((tuple(ks.pop() for j in range(R.randrange(4) if len(ks) > 3 else 0)),) + some() for i in range(R.randrange(1, 4))) + (((True,) + some(),) if R.random() < .6 else ())
    if k == "for":
        i, a, b = new(), new(), new(); w = vs + [i, a, b]
        return ("for", ((i, 0, ("+", i, 1)), (a, g(), gen(d - 1, w, fs)), (b, g()) + ((gen(d - 1, w, fs),) if R.random() < .7 else ())), ((">=", i, R.randrange(4)), ("list", i, a, b))) + tuple(gen(d - 1, w, fs) for j in range(R.randrange(3)))
    if k == "fleave":       # a function that leaves, called from deeper
        f, p, b = new(), new(), "b%d" % R.randrange(9)
        x = around([("return-from", b)], lambda: ("let", ((f, ("lambda", (p,), ("if", gen(d - 2, vs + [p], fs), leave(lambda: ("list", p, 1)), p))),), ("list", ("funcall", f, g()), gen(d - 1, vs, fs + [(f, 1)]))))
        return ("block", b, x)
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
print("(defun same (a b) (cond ((eql a b) t) ((and (consp a) (consp b)) (and (same (car a) (car b)) (same (cdr a) (cdr b))))))")
for v in "d1", "d2": dyn[v] = 0; print("(defdynamic %s 0)" % v)
for v in G: glob[v] = 1; print("(defglobal %s 1)" % v)
def clean(v): return not isinstance(v, (Fn, Cond)) and (not isinstance(v, tuple) or (clean(v[0]) and clean(v[1])))
i = 0
while i < N:
    x = gen(R.randrange(3, 7), G, []); was = dict(glob); wasd = dict(dyn); steps = 0; catches.clear(); H = None
    if len(text(x)) > 900 or len(text(x)) < 12: continue
    try:
        v = ev(x, None)
        if not clean(v) or not all(map(clean, [*glob.values(), *dyn.values()])) or len(show(v)) > 100: raise Bad
    except (Bad, RecursionError): glob.clear(); glob.update(was); dyn.clear(); dyn.update(wasd); continue
    i += 1; fn = "f%d" % i if R.random() < .5 else None
    if fn: print("(defun %s () %s)\n(check %d (%s) '%s)" % (fn, text(x), i, fn, show(v)))
    else: print("(check %d %s '%s)" % (i, text(x), show(v)))
print("(print %d)" % N)

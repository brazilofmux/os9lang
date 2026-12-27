#!/usr/bin/env python3
"""randomseq.py SEED [LINES]: a program that makes and changes strings, vectors, arrays and lists, that are in one another, and on stderr what
it must print, as Python has it. %always N in front of the program makes the collector run all the time."""
import random, sys
R = random.Random(int(sys.argv[1])); N = int(sys.argv[2]) if len(sys.argv) > 2 else 60
class Str(list): pass
class Vec(list): pass
class Lst(list): pass
class Arr:
    def __init__(s, dims, d): s.dims, s.d = dims, d
class Chr(str): pass
class Sym(str): pass
class Err(Exception): pass
def show(v):
    if v is None or (isinstance(v, Lst) and not v): return "nil"
    if v is True: return "t"
    if isinstance(v, Chr): return "#\\" + {" ": "space"}.get(v, str(v))
    if isinstance(v, Str): return '"' + "".join("\\" + c if c in '"\\' else c for c in v) + '"'
    if isinstance(v, Vec): return "#(" + " ".join(map(show, v)) + ")"
    if isinstance(v, Lst): return "(" + " ".join(map(show, v)) + ")"
    if isinstance(v, Arr):
        it = iter(v.d)
        def part(d): return show(next(it)) if not d else "(" + " ".join(part(d[1:]) for i in range(d[0])) + ")"
        return "#%da" % len(v.dims) + part(v.dims)
    return str(v)
def eq(a, b):
    if isinstance(a, Lst) and not a: a = None
    if isinstance(b, Lst) and not b: b = None
    if type(a) is not type(b): return False
    if isinstance(a, Str): return "".join(a) == "".join(b)
    if isinstance(a, Arr): return a.dims == b.dims and all(map(eq, a.d, b.d))
    if isinstance(a, list): return len(a) == len(b) and all(map(eq, a, b))
    return a == b
def inside(v, x):       # is x in v somewhere?
    if v is x: return True
    return any(inside(y, x) for y in (v.d if isinstance(v, Arr) else v if isinstance(v, (Vec, Lst)) else ()))
def weight(v): return 1 + sum(map(weight, v.d if isinstance(v, Arr) else v if isinstance(v, list) else ()))
CH = "abcXYZ019 .()\"\\;|#~"
def leaf():
    k = R.random()
    if k < .4: return R.choice([R.randrange(-50, 200), 16383, 16384, -70000, 10 ** 12, 10 ** 30])
    if k < .7: return Chr(R.choice(CH))
    return R.choice([None, True, Sym("foo"), Sym("a-b")])
def lit(v): return show(v) if isinstance(v, (int, Chr)) or v is None else "'" + show(v)
V = {}; out = []
def emit(form, value): out.append(form); sys.stderr.write(show(value) + "\n")
def put(name, form, value): V[name] = value; emit("(setq %s %s)" % (name, form), value)
def item(target=None):          # something to store: a leaf or one of the variables' objects itself
    n = R.choice(list(V)) if V and R.random() < .35 else None
    if n and weight(V[n]) < 60 and (target is None or not inside(V[n], target)): return n, V[n]
    v = leaf(); return lit(v), v
names = ["v%d" % i for i in range(7)]
print("".join("(defglobal %s nil)" % n for n in names))
print("(defun geti (s i) (elt s i)) (defun geta (s i) (aref s i)) (defun seti (x s i) (set-elt x s i)) (defun seta (x s i) (setf (aref s i) x))")
print("(defun caught (f) (block b (with-handler (lambda (c) (return-from b (class-of c))) (funcall f))))")
def seqs(kinds=(Str, Vec, Lst)): return [n for n in V if isinstance(V[n], kinds)]
n = 0
def step():
    k = R.random(); t = R.choice(names)
    if k < .06: s = Str(R.choice(CH) for i in range(R.choice([0, 1, 3, 9, 70, 150]))); return put(t, show(s), s)
    if k < .12:
        m = R.choice([0, 1, 5, 40]); c = Chr(R.choice(CH)); return put(t, "(create-string %d %s)" % (m, show(c)), Str([c] * m))
    if k < .2:
        l = [item() for i in range(R.randrange(6))]; o = R.choice(["vector", "list"])
        return put(t, "(%s %s)" % (o, " ".join(x[0] for x in l)), (Vec if o == "vector" else Lst)(x[1] for x in l))
    if k < .25: m = R.choice([0, 1, 33, 90]); x = item(); return put(t, "(create-vector %d %s)" % (m, x[0]), Vec([x[1]] * m)) if m * weight(x[1]) < 400 else None
    if k < .3:
        d = [R.randrange(1, 4) for i in range(R.choice([0, 2, 2, 3]))]; x = item(); m = 1
        for i in d: m *= i
        if m * weight(x[1]) > 300: return
        return put(t, "(create-array '(%s) %s)" % (" ".join(map(str, d)), x[0]), Arr(d, [x[1]] * m))
    if k < .34:
        d = [R.randrange(1, 4) for i in range(2)]; a = Arr(d, [leaf() for i in range(d[0] * d[1])]); return put(t, "'" + show(a), a)
    q = seqs()
    if not q: return
    a = R.choice(q); s = V[a]
    if k < .5:                  # an element
        i = R.randrange(-1, len(s) + 1) if R.random() < .15 else R.randrange(len(s)) if s else 0
        if isinstance(s, Lst) and not s: return
        f = R.choice(["geti", "elt"] if isinstance(s, Lst) else ["geti", "geta", "elt", "aref", "geti", "geta"])
        if 0 <= i < len(s): return emit("(%s %s %d)" % (f, a, i), Chr(s[i]) if isinstance(s, Str) else s[i])
        return emit("(caught (lambda () (%s %s %d)))" % (f, a, i), Sym("#<class <%s>>" % ("domain-error" if i < 0 else "program-error")))
    if k < .68:                 # change one
        if not s: return
        i = R.randrange(len(s)); x = item(s); f = R.choice(["seti", "set-elt"] if isinstance(s, Lst) else ["seti", "seta", "set-elt", "set-aref"])
        if weight(s) + weight(x[1]) > 400: return
        if isinstance(s, Str) and not isinstance(x[1], Chr): return emit("(caught (lambda () (%s %s %s %d)))" % (f, x[0], a, i), Sym("#<class <domain-error>>"))
        s[i] = x[1]; emit("(progn (%s %s %s %d) %s)" % (f, x[0], a, i, a), s); return
    if k < .74: i = R.randrange(len(s) + 1); j = R.randrange(i, len(s) + 1); return put(t, "(subseq %s %d %d)" % (a, i, j), type(s)(s[i:j]))
    if k < .78:
        q = seqs(Str)
        if q: l = [R.choice(q) for i in range(R.randrange(4))]; r = Str(sum((V[x] for x in l), [])); return put(t, "(string-append %s)" % " ".join(l), r) if len(r) < 400 else None
    if k < .82:
        q = seqs(Str)
        if len(q) > 1:
            x, y = R.choice(q), R.choice(q); o = R.choice(["=", "/=", "<", ">", "<=", ">="]); b = {"=": lambda p, q: p == q, "/=": lambda p, q: p != q, "<": lambda p, q: p < q, ">": lambda p, q: p > q, "<=": lambda p, q: p <= q, ">=": lambda p, q: p >= q}[o]
            return emit("(string%s %s %s)" % (o, x, y), b("".join(V[x]), "".join(V[y])) or None)
    if k < .86:
        q = seqs(Str)
        if q:
            x = R.choice(q); h = "".join(V[x]); i = R.randrange(len(h) + 1); w = h[i:i + R.randrange(4)] if R.random() < .7 else "ab"; f = R.randrange(len(h) + 1); p = h.find(w, f)
            return emit("(string-index %s %s %d)" % (show(Str(w)), x, f), None if p < 0 else p)
    if k < .89:
        if isinstance(s, Str): to = R.choice([Vec, Lst]); r = to(Chr(c) for c in s)
        else: to = Lst if isinstance(s, Vec) else Vec; r = to(s)
        if isinstance(s, Lst) and not s: return
        return put(t, "(convert %s %s)" % (a, "<list>" if to is Lst else "<general-vector>"), r)
    if k < .92:
        x, y = R.choice(list(V)), R.choice(list(V)); return emit("(equal %s %s)" % (x, y), eq(V[x], V[y]) or None)
    if k < .96:
        q = seqs(Lst)
        if q:
            l = [R.choice(q) for i in range(R.randrange(1, 4))]; m = min(len(V[x]) for x in l); o = R.choice(["mapcar", "maplist", "mapcan"])
            if sum(weight(V[x]) for x in l) > 150: return
            ps = ["p%d" % i for i in range(len(l))]; f = "(lambda (%s) (list %s))" % (" ".join(ps), " ".join(ps))
            if o == "maplist": return emit("(maplist %s %s)" % (f, " ".join(l)), Lst(Lst(Lst(V[x][i:]) for x in l) for i in range(m)))
            r = [Lst(V[x][i] for x in l) for i in range(m)]
            return put(t, "(%s %s %s)" % (o, f, " ".join(l)), Lst(r) if o == "mapcar" else Lst(sum(r, [])))
    q = [x for x in seqs((Vec, Lst)) if V[x] is not None]
    if q:
        x = R.choice(q); d = V[x]; l = [R.choice(seqs()) for i in range(R.randrange(1, 3))]
        if any(inside(V[y], d) for y in l) or sum(weight(V[y]) for y in l) > 100: return
        m = min([len(d)] + [len(V[y]) for y in l]); get = lambda s, i: Chr(s[i]) if isinstance(s, Str) else s[i]
        r = [Vec(get(V[y], i) for y in l) for i in range(m)]; d[:m] = r
        return emit("(map-into %s #'vector %s)" % (x, " ".join(l)), d)
while n < N:
    m = len(out); step(); n += len(out) - m
for o in out: print("(print %s)" % o)

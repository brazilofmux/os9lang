#!/usr/bin/env python3
"""randomobj.py SEED: a program with classes and generic functions made at random, and on stderr what it must print: which methods run, in which
order, with which arguments, and what slots have, as Python has it by the rules of the standard."""
import random, sys
R = random.Random(int(sys.argv[1]))
out = []; exp = []
def say(form, value): out.append("(print %s)" % form); exp.append(value)
def lst(l): return "(" + " ".join(l) + ")" if l else "nil"
# classes: name -> (precedence list, slots: name -> [initargs, initform])
BUILT = {"<integer>": ["<integer>", "<number>", "<object>"], "<float>": ["<float>", "<number>", "<object>"], "<null>": ["<null>", "<symbol>", "<list>", "<object>"],
         "<symbol>": ["<symbol>", "<object>"], "<cons>": ["<cons>", "<list>", "<object>"], "<string>": ["<string>", "<basic-vector>", "<basic-array>", "<object>"],
         "<character>": ["<character>", "<object>"]}
VALUES = {"<integer>": ["7", "123456789"], "<float>": ["1.5"], "<null>": ["nil"], "<symbol>": ["'s"], "<cons>": ["'(1)"], "<string>": ['"str"'], "<character>": ["#\\c"]}
C = {}; direct = {}
def make(k):
    name = "<c%d>" % k; sup = []; seen = set()
    for s in R.sample(list(C), min(len(C), R.choice([0, 1, 1, 1, 2, 2, 3]))):
        own = [x for x in C[s][0] if x not in ("<standard-object>", "<object>")]
        if not seen & set(own): sup.append(s); seen |= set(own)
    prec = [name] + [x for s in sup for x in C[s][0] if x not in ("<standard-object>", "<object>")] + ["<standard-object>", "<object>"]
    slots = {}
    for s in reversed(sup):
        for n, (a, i) in C[s][1].items():
            o = slots.get(n, (set(), None)); slots[n] = (o[0] | a, i if i is not None else o[1])
    text = []; readers = []
    for n in R.sample(["a", "b", "c", "d"], R.randrange(3)):
        arg = R.choice([None, "i" + n, "j" + n, "shared"]); init = R.choice([None, str(R.randrange(100)), "(next)"])
        o = slots.get(n, (set(), None)); slots[n] = (o[0] | ({arg} if arg else set()), init if init is not None else o[1])
        text.append("(%s :accessor get-%s :boundp has-%s%s%s)" % (n, n, n, " :initarg " + arg if arg else "", " :initform " + init if init else ""))
    C[name] = (prec, slots, [t[1] for t in text])
    out.append("(defclass %s %s (%s))" % (name, "(" + " ".join(sup) + ")", " ".join(text)))
out.append("(defglobal counter 0) (defun next () (setq counter (+ counter 1)))")
out.append("(defglobal said nil) (defun say (x) (setq said (cons x said)))")
out.append("(defun caught (f) (block b (with-handler (lambda (c) (return-from b 'error)) (funcall f))))")
counter = 0
for n in "abcd": out.append("(defgeneric get-%s (x)) (defgeneric (setf get-%s) (v x)) (defgeneric has-%s (x))" % (n, n, n))
def prec(c): return C[c][0] if c in C else BUILT[c]
objs = {}
def create(k):
    global counter
    c = R.choice(list(C)); name = "o%d" % k; args = []
    for a in R.sample(["ia", "ib", "ja", "jc", "shared", "none"], R.randrange(4)): args.append((a, str(R.randrange(100, 200))))
    vals = {}; wait = []
    for n, (a, i) in C[c][1].items():
        g = {v for x, v in args if x in a}
        vals[n] = (g if g else None)
        if not g and i is not None: wait.append(n)
    if any(v and len(v) > 1 for v in vals.values()): return             # two for one slot: the standard does not say
    if sum(C[c][1][n][1] == "(next)" for n in wait) > 1: return         # nor in which order
    for n in wait:
        i = C[c][1][n][1]
        if i == "(next)": counter += 1; i = str(counter)
        vals[n] = {i}
    out.append("(defglobal %s (create (class %s)%s))" % (name, c, "".join(" '%s %s" % x for x in args)))
    objs[name] = (c, {n: next(iter(v)) if v else None for n, v in vals.items()})
def slots():
    if not objs: return
    o = R.choice(list(objs)); c, vals = objs[o]; n = R.choice("abcd")
    owns = any(n in C[x][2] for x in C[c][0] if x in C)     # a class above it, or itself, has said so
    if not owns: return R.random() < .1 and say("(caught (lambda () (get-%s %s)))" % (n, o), "error")
    k = R.random()
    if k < .3: v = str(R.randrange(1000)); vals[n] = v; return say("(setf (get-%s %s) %s)" % (n, o, v), v)
    if k < .5: return say("(has-%s %s)" % (n, o), "t" if vals[n] is not None else "nil")
    say("(caught (lambda () (get-%s %s)))" % (n, o), "error" if vals[n] is None else vals[n])
G = {}
def generic(k):
    name = "g%d" % k; n = R.choice([1, 1, 2, 2, 3]); rest = R.random() < .3; std = R.random() < .8
    G[name] = (n, rest, std, {})
    out.append("(defgeneric %s (%s%s)%s)" % (name, " ".join("xyz"[:n]), " &rest r" if rest else "", "" if std else " (:method-combination nil)"))
def method():
    g = R.choice(list(G)); n, rest, std, M = G[g]
    spec = tuple("<object>" if R.random() < .3 else R.choice(list(C) * 3 + list(BUILT) + ["<number>", "<list>", "<standard-object>"]) for i in range(n))
    q = R.choice(["", "", "", ":before", ":after", ":around"]) if std else ""
    how = R.choice(["", "next", "next", "if", "twice"]) if q in ("", ":around") else ""
    tag = "m%d" % len(out); M[q, spec] = (tag, how)
    params = " ".join(v if s == "<object>" and R.random() < .5 else "(%s %s)" % (v, s) for v, s in zip("xyz", spec)) + (" &rest r" if rest else "")
    body = "(say '%s) " % tag
    if R.random() < .3: body += "(setq x 'changed) "
    call = {"": "'%s", "next": "(cons '%s (call-next-method))", "if": "(cons '%s (if (next-method-p) (call-next-method) 'none))",
            "twice": "(let ((v (call-next-method))) (cons '%s (funcall #'call-next-method)))"}[how] % tag
    out.append("(defmethod %s %s (%s) %s%s%s)" % (g, q, params, body, "(say r) " if rest else "", call))
class Bad(Exception): pass
def run(g, classes, rest):
    n, hasrest, std, M = G[g]; said = []
    fit = [(q, s) for q, s in M if all(b in prec(a) for a, b in zip(classes, s))]
    fit.sort(key=lambda m: [prec(a).index(b) for a, b in zip(classes, m[1])])
    of = lambda q: [M[m] for m in fit if m[0] == q]
    if not of(""): return "error"
    def one(m, more):
        tag, how = m; said.append(tag)
        if hasrest: said.append(lst(rest))
        if how == "": return "" if False else tag
        if how == "if" and not more: return "(%s . none)" % tag
        if not more: raise Bad
        v = go(more)
        if how == "twice": v = go(more)
        return "(%s . %s)" % (tag, v)
    def go(todo):
        if todo[0] == "all":
            for m in of(":before"): one(m, [])
            v = go(todo[1:])
            for m in reversed(of(":after")): one(m, [])
            return v
        return one(todo[0], todo[1:])
    e = of(""); 
    if of(":before") or of(":after"): e = ["all"] + e
    try: v = go(of(":around") + e)
    except Bad: return "error"
    import re
    while True:                 # (a . (b . c)) prints as (a b . c)
        w = re.sub(r" \. \(([^()]*)\)", r" \1", v)
        if w == v: break
        v = w
    return "(%s %s)" % (v, " ".join(reversed(said)))
def call():
    g = R.choice(list(G)); n, hasrest, std, M = G[g]; args = []; classes = []
    for i in range(n):
        if objs and R.random() < .75: o = R.choice(list(objs)); args.append(o); classes.append(objs[o][0])
        else: c = R.choice(list(BUILT)); args.append(R.choice(VALUES[c])); classes.append(c)
    rest = [str(R.randrange(9)) for i in range(R.randrange(3))] if hasrest else []
    v = run(g, classes, rest)
    if v == "error" and R.random() < .95: return
    say("(caught (lambda () (setq said nil) (let ((v (%s %s))) (cons v said))))" % (g, " ".join(args + rest)), v)
for k in range(3): make(k)
for k in range(3): generic(k)
for k in range(4): create(k)
n = 3
while len(exp) < 40:
    k = R.random()
    if k < .06 and n < 12: make(n); n += 1
    elif k < .14: create(len(out))
    elif k < .4: method(); method()
    elif k < .6: slots()
    elif k < .62 and len(G) < 6: generic(len(G))
    else: call()
junk = "(defun junk (n) (while (> n 0) (vector n n n) (eval '(lambda (x) (list x x))) (setq n (- n 1))))"      # and what stays is moved
out = [junk] + [x for l in out for x in ([l, "(junk 3) (gc)"] if R.random() < .1 else [l])]
print("\n".join(out)); sys.stderr.write("\n".join(exp) + "\n")

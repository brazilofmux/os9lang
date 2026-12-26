"""procs.py FOLDER N [SEED]: N random programs of SUBs and FUNCTIONs: parameters, locals,
STATIC and SHARED variables and arrays of all types, elements that are copied in and out,
GOSUB; every 20th has several pages of code. What they print must come from another BASIC (tools/test.sh, EXTRA)."""
import random, sys, os
d, n, seed = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 1
T = "%&!#$"
for k in range(n):
    R = random.Random(seed * 1000 + k); c = R.choice; out = []
    big = k % 20 == 19; np = 40 if big else R.randint(3, 6); procs = []
    for i in range(np):                       # name, type or none, parameters: (type, array)
        isf = R.random() < .5
        procs.append((f"f{i}" + c(T) if isf else f"s{i}", isf, [(c(T), R.random() < .2) for _ in range(R.randint(0, 4))]))
    shar = {t: f"g{t}" for t in T}; sarr = {t: f"ga{t}" for t in T}
    def lit(t):
        if t == "$": return '"%s"' % "".join(c("abcxyz") for _ in range(R.randint(0, 4)))
        if t == "%": return str(R.randint(-9, 99))
        if t == "&": return str(R.randint(-70000, 70000)) + "&"
        return str(R.randint(-40, 400) / 8) + t
    class S:                                  # what can be used in a place
        def __init__(s, me, vars_, arrs, depth): s.me, s.v, s.a, s.depth, s.dim = me, vars_, arrs, depth, False
        def var(s, t): return c([x for x in s.v if x[-1] == t] or [shar[t] if s.me else "m" + t])
        def elem(s, t):
            a = c([x for x in s.a if x[-1] == t] or [sarr[t] if s.me else "ma" + t]); return f"{a}({R.randint(0, 2)})"
        def expr(s, t, d=2):
            r = R.random()
            if d <= 0 or r < .25: return lit(t)
            if r < .5: return s.var(t)
            if r < .65: return s.elem(t)
            if r < .8:
                q = s.call(t, d - 1)
                if q: return q
            if t == "$": return f"{s.expr(t, d - 1)} + {s.expr(t, d - 1)}" if R.random() < .6 else f"LEFT$({s.expr(t, d - 1)}, {R.randint(0, 3)})"
            if t in "%&": return f"({s.expr(t, d - 1)} \\ {R.randint(2, 9)} {c('+-')} {s.expr(t, d - 1)} \\ {R.randint(2, 5)})"
            return f"({s.expr(t, d - 1)} / {2 ** R.randint(1, 3)} {c('+-')} {s.expr(t, d - 1)} / 4)"
        def args(s, p, d):
            o = []
            for t, arr in p:
                if arr: o.append(c([x for x in s.a if x[-1] == t and (s.dim or x[0] != "l")] or [sarr[t] if s.me else "ma" + t]) + "()")
                else:
                    e = s.elem(t)             # (an array of 10 by use begins elsewhere)
                    o.append(c([s.var(t), e if s.dim or e[0] != "l" else s.var(t), s.expr(t, d), f"({s.var(t)})"]))
            return ", ".join(o)
        def call(s, t, d):                    # only of later procedures, so it ends
            f = [q for j, q in enumerate(procs) if q[1] and q[0][-1] == t and j > s.depth]
            if not f: return None
            q = c(f); return q[0] + (f"({s.args(q[2], d)})" if q[2] else "")
        def stat(s, d=2):
            r, t = R.random(), c(T)
            if r < .35: return f"{c([s.var, s.elem])(t)} = {s.expr(t)}"
            if r < .6: return f"PRINT {s.expr(t)}; {s.expr(c(T))}"
            if r < .8:
                f = [q for j, q in enumerate(procs) if not q[1] and j > s.depth]
                if f:
                    q = c(f); a = s.args(q[2], 1)
                    if R.random() < .5: return f"CALL {q[0]}" + (f"({a})" if a else "")
                    return f"{q[0]} {a}"
            if r < .9 and d: return f"IF {s.expr(t, 1)} {c(['<', '>=', '='])} {s.expr(t, 1)} THEN {s.stat(0)}"
            if d: return f"SWAP {s.var(t)}, {s.elem(t)}"
            return f"PRINT {s.expr(t)}"
    out.append("DIM SHARED " + ", ".join(list(shar.values()) + [f"{a}(2)" for a in sarr.values()]))
    two = R.random() < .5; out.append("b = 2: " + ("DIM " if two else "REDIM ") + ", ".join(f"ma{t}({c(['2', 'b']) if two else 2})" for t in T))
    m = S(None, ["m" + t for t in T] + list(shar.values()), ["ma" + t for t in T] + list(sarr.values()), -1)
    for t in T: out.append(f"m{t} = {lit(t)}: g{t} = {lit(t)}: ma{t}(1) = {lit(t)}: ga{t}(2) = {lit(t)}")
    for _ in range(9): out.append(m.stat())
    for t in T: out.append(f'PRINT m{t}; g{t}; ma{t}(0); ma{t}(1); ma{t}(2); ga{t}(0); ga{t}(1); ga{t}(2)')
    for i, (nm, isf, ps) in enumerate(procs):
        pn = [f"p{j}{t}" + ("()" if a else "") for j, (t, a) in enumerate(ps)]
        st = R.random() < .15
        out.append(("FUNCTION " if isf else "SUB ") + nm + (" (" + ", ".join(pn) + ")" if pn else "") + (" STATIC" if st else ""))
        v = [x for x in pn if x[-1] != ")"] + [f"l{t}" for t in T] + [f"t{t}" for t in T] + list(shar.values())
        a = [x[:-2] for x in pn if x[-1] == ")"] + [f"la{t}" for t in T] + list(sarr.values())
        out.append("  STATIC " + ", ".join(f"t{t}" for t in T))
        s = S(nm, v, a, i); s.dim = R.random() < .5
        if s.dim: out.append("  DIM " + ", ".join(f"la{t}(2)" for t in T))
        for _ in range(R.randint(2, 6) + 8 * big): out.append("  " + s.stat() if R.random() < .8 or not big else f"  l% = l% + 1: PRINT l%")
        if R.random() < .3: out += ["  GOSUB sub%d" % i, "  GOTO out%d" % i, "sub%d:" % i, "  " + s.stat(), "  RETURN", "out%d:" % i]
        if isf: out.append(f"  {nm} = {s.expr(nm[-1])}")
        out.append("END " + ("FUNCTION" if isf else "SUB"))
    open(f"{d}/q{seed}x{k}.bas", "w").write("\n".join(out) + "\n")

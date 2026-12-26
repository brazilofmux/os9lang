"""recs.py FOLDER N [SEED]: N random programs of records: TYPEs in TYPEs, arrays of them,
STRING * n, as variables, locals and parameters, assigned, swapped, copied in and out. What
they print must come from another BASIC (tools/test.sh, EXTRA)."""
import random, sys
d, n, seed = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 1
B = ("INTEGER", "LONG", "SINGLE", "DOUBLE", "STRING")
for k in range(n):
    R = random.Random(seed * 1000 + k); c = R.choice; out = []; types = []
    for i in range(R.randint(1, 4)):                 # name -> fields: (name, basic type or TYPE, length)
        f = []
        for j in range(R.randint(1, 5)):
            t = c(types)[0] if types and R.random() < .35 else c(B)
            f.append((f"f{j}", t, R.randint(1, 9) if t == "STRING" else 0))
        types.append((f"typ{i}", f))
        out += [f"TYPE typ{i}"] + [f"  {a} AS {t}" + (f" * {l}" if l else "") for a, t, l in f] + ["END TYPE"]
    T = dict(types)
    def leaves(t, pre=""):                           # all paths of a TYPE: path, type
        r = []
        for a, u, l in T[t]:
            r.append((pre + a, u, l))
            if u in T: r += leaves(u, pre + a + ".")
        return r
    names = list(T)
    def decls(p):                                    # variables, arrays: name, TYPE
        v = [(f"{p}{i}", c(names)) for i in range(R.randint(1, 3))]; a = [(f"{p}a{i}", c(names)) for i in range(R.randint(1, 2))]
        return v, a
    gv, ga = decls("g"); mv, ma = decls("m"); dyn = R.random() < .4
    out.append("DIM SHARED " + ", ".join([f"{v} AS {t}" for v, t in gv] + [f"{a}(3) AS {t}" for a, t in ga]))
    out.append("two = 2: " + ("REDIM " if dyn else "DIM ") + ", ".join(f"{a}({'two' if dyn else 2}) AS {t}" for a, t in ma))
    out.append("DIM " + ", ".join(f"{v} AS {t}" for v, t in mv) + ", fx AS STRING * 5"); out.append('x% = 3: x& = 70000: x! = 1.25: x# = 2.5: x$ = "start"')
    procs = [(f"s{i}", [c(names + list(B)) for _ in range(R.randint(1, 3))]) for i in range(3)]
    def lit(t):
        if t == "STRING": return '"%s"' % "".join(c("abcXYZ") for _ in range(R.randint(0, 8)))
        if t == "INTEGER": return str(R.randint(-99, 999))
        if t == "LONG": return str(R.randint(-90000, 90000)) + "&"
        return str(R.randint(-400, 400) / 8) + ("#" if t == "DOUBLE" else "!")
    def body(v, a, level, count):
        def base():
            if R.random() < .5: return c(v)
            q, t = c(a); return f"{q}({R.randint(0, 2)})", t
        def path(want):                              # something of the type wanted
            for _ in range(40):
                q, t = base()
                if t == want and R.random() < .3: return q
                o = [p for p, u, _ in leaves(t) if u == want]
                if o: return q + "." + c(o)
            return None
        S = dict(INTEGER="%", LONG="&", SINGLE="!", DOUBLE="#", STRING="$")
        def val(t):
            r = R.random()
            if r < .3: return lit(t)
            if r < .4: return "x" + S[t]
            return path(t) or lit(t)
        def expr(t):
            if R.random() < .5: return val(t)
            if t == "STRING": return c([f"{val(t)} + {val(t)}", f"LEFT$({val(t)}, 2) + {val(t)}", f"RTRIM$({val(t)})"])
            return f"{val(t)} / 4 + {val(t)} / 8"
        o = []
        while len(o) < count:
            r = R.random(); t = c(B)
            if r < .3:
                p = path(t)
                if p: o.append(f"{p} = {expr(t)}")
            elif r < .5:
                u = c(names); p, q = path(u), path(u)
                if p and q: o.append(c([f"{p} = {q}", f"SWAP {p}, {q}" if level == 0 else f"{q} = {p}", f"{p} = {q}", f"LSET {p} = {q}"]))
            elif r < .7: o.append(f"PRINT {expr(t)}; {expr(c(B))}" + ('; "|"' if t == "STRING" else ""))
            elif r < .75:
                p = path(t)
                if p: o.append(f"PRINT LEN({p}); LEN({base()[0]})")
            elif r < .8:
                p = path("STRING")
                if p: o.append(c([f"RSET {p} = {val('STRING')}", f"MID$({p}, 1) = {lit('STRING')}", f"fx = {p}: PRINT fx; {p} = fx"]))
            elif r < .85:
                p, q = path(t), path(t)
                if p and q and t != "STRING": o.append(f"SWAP {p}, {q}")
            elif level < 3:
                nm, ps = c(procs[level:]); g = [path(u) if u in T or R.random() < .8 else expr(u) for u in ps]
                if all(g): o.append(f"{nm} " + ", ".join(g))
        return o
    out += body(mv + gv, ma + ga, 0, 22)
    for v, t in mv + gv + [(f"{a}({i})", t) for a, t in ma + ga for i in range(3)]:
        o = [f"{v}.{p}" for p, u, _ in leaves(t) if u not in T]
        out += ["PRINT " + "; ".join(o[j:j + 8]) for j in range(0, len(o), 8)]
    for i, (nm, ps) in enumerate(procs):
        lv, la = decls("l"); pv = [(f"p{i}{j}", u) for j, u in enumerate(ps)]
        out.append(f"SUB {nm} (" + ", ".join(f"{p} AS {u}" for p, u in pv) + ")")
        out.append("  " + ("STATIC " if R.random() < .3 else "DIM ") + ", ".join(f"{v} AS {t}" for v, t in lv))
        out.append("  DIM fx AS STRING * 3, " + ", ".join(f"{a}(2) AS {t}" for a, t in la))
        for p, u in pv:
            if u in B: out.append(f"  PRINT {p};")
        out += ["  " + s for s in body(lv + gv + [q for q in pv if q[1] in T], la + ga, i + 1, R.randint(4, 9))]
        for p, u in pv:
            if u in B: out.append(f"  {p} = {p} " + ('+ "p"' if u == "STRING" else "/ 2"))
        out.append("END SUB")
    open(f"{d}/t{seed}x{k}.bas", "w").write("\n".join(out) + "\n")

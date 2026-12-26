"""errs.py FOLDER N [SEED]: N random programs whose statements fail, in the main program, in
SUBs and FUNCTIONs and in DEF FNs, and go on by RESUME, RESUME NEXT and RESUME label; every
10th has several pages of code. What they print must come from another BASIC."""
import random, sys
d, n, seed = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 1
for k in range(n):
    R = random.Random(seed * 1000 + k); c = R.choice; big = k % 10 == 9; out = []; lab = [0]; line = [0]
    np = 12 if big else R.randint(2, 5)
    procs = [(f"s{i}" if R.random() < .5 else f"f{i}" + c(["", "$", "%"])) for i in range(np)]
    fns = [p for p in procs if p[0] == "f"]; subs = [p for p in procs if p[0] == "s"]
    def num(up):                                      # some of them fail
        r = R.random(); v = c(["a", "b", "z", "i%", "g(1)", "g(2)"])
        if r < .35: return str(R.randint(0, 9))
        if r < .6: return v
        if r < .68: return f"{num(up)} / {c(['z', 'z', '2', 'one'])}"
        if r < .74: return f"g({c(['1', 'i%', '9', 'b'])})"
        if r < .78: return f"SQR({c(['4', '-1', 'a'])})"
        if r < .82: return f"LEN({st(up)})"
        if r < .86: return f"FNq({v})"
        fs = [f for f in up if f[0] == "f" and f[-1] != "$"]
        if fs: return f"{c(fs)}({c(['a', 'z', 'b', '(g(1))'])}, {ar()})"
        return f"({v} + {R.randint(1, 5)})"
    def st(up):
        r = R.random()
        if r < .4: return '"%s"' % c(["ab", "xyz", "", "Q"])
        if r < .65: return c(["s$", "t$(1)", "t$(2)", "u$"])
        if r < .72: return f"LEFT$(s$, {c(['1', '2', '-1', 'z'])})"
        if r < .77: return f"t$({c(['0', 'i%', '7'])})"
        if r < .82: return f"MID$(s$, {c(['1', '2', 'z'])}, 2)"
        fs = [f for f in up if f[-1] == "$"]
        if fs: return f"{c(fs)}({c(['a', 'z', '3'])}, {ar()})"
        return f"{st(())} + {st(())}"
    def ar(): return c(['s$', 'u$', '"" + ' + st(())])     # an element would be copied back, or not, by RESUME label
    def label(): lab[0] += 1; return f"l{lab[0]}"
    def body(up, count, main, deep=0):
        o = []
        for _ in range(count):
            r = R.random(); pre = ""
            if main and not deep and R.random() < .2: line[0] += 10; pre = f"{line[0]} "
            if r < .22: t = f"{c(['a', 'b', 'g(1)', 'g(i%)', 'i%'])} = {num(up)}"
            elif r < .36: t = f"{c(['s$', 'u$', 't$(1)', 't$(i%)'])} = {st(up)}"
            elif r < .5: t = f"PRINT {num(up)}; {st(up)}; \"|\""
            elif r < .56: t = f"IF {num(up)} > {num(up)} THEN PRINT {num(up)} ELSE PRINT {st(up)}: a = a + 1"
            elif r < .6: t = f"ERROR {c(['200', '9', '0', '77'])}"
            elif r < .64: t = f"PRINT \"p\": b = {num(up)}: PRINT \"q\"; b"
            elif r < .7 and up:
                p = [q for q in up if q[0] == "s"]
                if not p: continue
                t = f"{c(p)} {c(['a', 'z', '0 + ' + num(())])}, {ar()}"
            elif r < .76 and main and not deep: t = f"READ {c(['a', 'i%', 's$', 'i%, a', 'l&'])}"
            elif deep < 2:
                v = "jkmn"[deep] + ("" if main else "p"); b = lambda: body(up, R.randint(1, 3), main, deep + 1)
                o += c([lambda: [f"FOR {v} = 1 TO {c(['2', '3', num(())])}: IF {v} > 4 THEN EXIT FOR"] + b() + [f"NEXT {v}"],
                        lambda: [f"IF {num(up)} > {num(up)} THEN"] + b() + [f"ELSEIF {num(up)} THEN"] + b() + ["ELSE"] + b() + ["END IF"],
                        lambda: [f"SELECT CASE {num(())}", f"CASE {num(())}"] + b() + [f"CASE IS > {num(())}, {num(())}"] + b() + ["CASE ELSE"] + b() + ["END SELECT"],
                        lambda: [f"SELECT CASE {st(())}", f"CASE {st(())}, \"ab\""] + b() + ["END SELECT"]])()
                continue
            else: continue
            o.append(pre + t)
        return o
    out += ["DIM SHARED a, b, z, one, i%, s$, u$, g(3), t$(3), tries, l&, stops", "DEF FNq (x) = x / 2 + 1", "one = 1: i% = 2: a = 3: s$ = \"start\"", "ON ERROR GOTO h"]
    for part in range(9 if big else 3):
        b = body(procs, 12, True); out += b + [f"a = {part}: b = 2: z = 0: i% = 1", f"c{part}: PRINT \"part\"; {part}; ERR; ERL"]
    out += ["ON ERROR GOTO 0", "PRINT a; b; z; i%; s$; u$; g(1); g(2); t$(1); t$(2); l&", "END",
            "DATA 1, 2, x, 40000, 5, \"quoted\", 7, 1e30, 9, 10, 11, 12, 13"]
    out += ["h: tries = tries + 1: PRINT \"<\"; ERR; ERL; \">\";", "IF tries > 400 THEN PRINT \"enough\": END", "stops = stops + 1"]
    if fns: out.append(f"IF ERR = 200 THEN w = tw({c(['a', '3', 'z + 1'])}): PRINT w;")
    out += [f"IF ERR = 77 THEN RESUME c{R.randint(1, 2)}" if R.random() < .5 else "'", "IF ERR = 11 AND z = 0 AND stops > 3 THEN stops = 0: z = 1: RESUME", "RESUME NEXT"]
    for i, p in enumerate(procs):
        f = p[0] == "f"; nm = f"{p} (x, y$)"
        out.append(("FUNCTION " if f else "SUB ") + nm); out.append("DIM lo(2), lt$(x + 1)" if R.random() < .4 else "DIM lo(2)")
        out += ["  lo(1) = x: PRINT \"in " + p[:2] + "\"; x; y$; lo(1)"]
        out += ["  " + s for s in body(procs[i + 1:], R.randint(3, 25 if big else 7), False)]
        if R.random() < .6: out += ["  GOSUB su", "  PRINT \"out\"", "  EXIT " + ("FUNCTION" if f else "SUB"), "su: PRINT \"su\"; lo(1)".replace("su:", f"su{i}:")] + ["  " + s for s in body(procs[i + 1:], 2, False)] + ["RETURN"]; out = [q.replace("GOSUB su", f"GOSUB su{i}") if q == "  GOSUB su" else q for q in out]
        else: out.append("  x = x + 1: y$ = y$ + \"+\"")
        if f: out.append(f"  {p} = {st(()) if p[-1] == '$' else num(())}")
        out.append("END " + ("FUNCTION" if f else "SUB"))
    out += ["FUNCTION tw (v)", "tw = v * 2", "END FUNCTION"]
    open(f"{d}/e{seed}x{k}.bas", "w").write("\n".join(o for o in out if len(o) < 250) + "\n")

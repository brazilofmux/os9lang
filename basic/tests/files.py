#!/usr/bin/env python3
"""files.py FOLDER N SEED: random programs with files, to be compared with another BASIC:
texts, records, records by FIELD, bytes; also what is an error. They do not look at bytes
that were never written, nor at how a number is laid out (here the first byte is the high
one), nor print from a function while PRINT # works out its items, nor at WIDTH #."""
import random, sys, os
out, n, seed = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
os.makedirs(out, exist_ok=True)
for k in range(n):
    R = random.Random(seed * 1000 + k); c, i = R.choice, R.randint
    L = []; w = L.append
    names = [f"{a}{k}" for a in ("ta", "tb", "tc")]; mode = {}                 # file number -> (kind, name)
    size = {}                                             # records or bytes written
    def nums(): return c(["1", "-7", "32767", "x", "i%", "l&", "2.5", "100000", "x * 3", "f(x)", "LEN(s$)", "d#"])
    def strs(): return c(['""', '"a"', '"b c"', '"q,r"', "s$", "t$", 's$ + "z"', "STRING$(%d, 65)" % i(1, 40), "STR$(i%)", "g$(i%)", '"  lead"', '"tail  "', "MID$(s$, 2)"])
    def new(kinds):
        q = i(1, 5)
        if q in mode and R.random() < .8: w(f"CLOSE #{q}"); del mode[q]
        kind = c(kinds)
        nm = c(names) + kind[0].lower()
        if q in mode or any(v[1] == nm for v in mode.values()):
            if any(v[1] == nm for v in mode.values()) and q not in mode and kind != "T": return
            if R.random() < .5: return
        if kind == "T":
            m = c(["OUTPUT", "OUTPUT", "APPEND", "INPUT", "INPUT"])
            busy = q in mode or any(v[1] == nm for v in mode.values()) and m != "INPUT"
            if m == "INPUT" and any(v[1] == nm for v in mode.values()): return
            w(f'OPEN "{nm}" FOR {m} AS #{q}' if R.random() < .8 else f'OPEN "{m[0]}", #{q}, "{nm}"')
            if busy: return
            if m == "INPUT" and nm not in size: return
            size.setdefault(nm, 0); mode[q] = (m[0], nm)
        elif kind == "B":
            w(f'OPEN "{nm}" FOR BINARY AS #{q}')
            if q not in mode: mode[q] = ("B", nm); size.setdefault(nm, 0)
        else:
            w(f'OPEN "{nm}" {c(["FOR RANDOM ", ""])}AS #{q} LEN = {24 if kind == "F" else 30}')
            if q not in mode:
                mode[q] = (kind, nm); size.setdefault(nm, 0)
                if kind == "F":
                    w(f"FIELD #{q}, 10 AS k{q}$, 4 AS n{q}$, 10 AS r{q}$")
                    if R.random() < .3: w(f"FIELD #{q}, 24 AS w{q}$")
    def item(): return c([nums(), nums(), strs(), strs(), f"TAB({i(1, 60)})", f"SPC({i(0, 9)})"])
    def step():
        if not mode or R.random() < .15: return new("TTTRFB")
        q = c(list(mode)); kind, nm = mode[q]; r = R.random()
        if r < .04: w(f"CLOSE #{q}"); del mode[q]; return
        if r < .1: w(f"PRINT LOF({q}); LOC({q}); SEEK({q})"); return
        if r < .14: w(f"PRINT EOF({q})"); return
        if r < .17: w(c([f"PRINT #{i(1, 7)}, {nums()}", f"INPUT #{i(1, 7)}, z$", f"PRINT FREEFILE", f"PRINT FILEATTR({q}, 1)"])); return
        if kind in "OA":
            if R.random() < .25: w(f"WRITE #{q}, " + ", ".join(c([nums(), strs()]) for _ in range(i(1, 4))))
            else:
                t = "".join(item() + c([";", ";", ","]) for _ in range(i(1, 5)))
                if R.random() < .7: t = t.rstrip(";,")
                w(f"PRINT #{q}, {t}")
        elif kind == "I":
            e = f"IF NOT EOF({q}) THEN " if R.random() < .8 else ""
            w(e + c([f"LINE INPUT #{q}, t$: PRINT t$; \"|\"", f"INPUT #{q}, t$: PRINT t$; \"|\"", f"INPUT #{q}, x: PRINT x", f"INPUT #{q}, i%, s$: PRINT i%; s$; \"|\"",
                     f"PRINT INPUT$({i(1, 9)}, {q}); \"|\"", f"INPUT #{q}, g$(2), l&: PRINT g$(2); l&", f"INPUT #{q}, d#: PRINT d#", f"SEEK #{q}, {i(1, 200)}"]))
        elif kind == "R":                                # each record is one string, or all of a rec
            m = size[nm]
            if R.random() < .5:
                at = i(1, m + 1); size[nm] = max(m, at); w(f"rr.a = {c(['x', 'i%', '7'])}: rr.b = {strs()}: rr.d = d#: PUT #{q}, {at}, rr")
            elif m: w(f"GET #{q}, {c([i(1, m), i(1, m + 3)])}, rr: PRINT rr.a; rr.b; \"|\"; rr.d")
            else: w(f"PUT #{q}, {c([0, -1, 1])}, big: PRINT LOC({q})")
        elif kind == "F":
            m = size[nm]; r = R.random()
            if r < .5:
                w(f"LSET k{q}$ = {strs()}: RSET n{q}$ = LTRIM$(STR$(i%)): LSET r{q}$ = {strs()}")
                at = i(1, m + 1); size[nm] = max(m, at); w(f"PUT #{q}, {at}")
            elif r < .85 and m: w(f"GET #{q}, {i(1, m)}: PRINT k{q}$; \"|\"; n{q}$; \"|\"; r{q}$; \"|\"")
            elif r < .9: w(f"t$ = k{q}$: s$ = r{q}$ + n{q}$: PRINT LEN(s$)")
            elif r < .95: w(f"MID$(k{q}$, 2) = \"##\": PRINT k{q}$; \"|\"; r{q}$; \"|\"")
            else: w(f"GET #{q}, 1, x")
        elif kind == "B":
            m = size[nm]; r = R.random()
            if r < .5:
                v, z = c([("i%", 2), ("l&", 4), ("x", 4), ("d#", 8), ("fx", 6), ("rr", 30)])
                w(f"PUT #{q}, {m + 1}, {v}"); w(f"{v if v != 'rr' else 'rr.a'} = {c(['0', '5']) if v != 'fx' else strs()}: GET #{q}, {m + 1}, {v}: PRINT {v if v != 'rr' else 'rr.b'}"); size[nm] = m + z
            elif r < .7:
                w(f"t$ = \"{'abcdefgh'[:i(1, 8)]}\": PUT #{q}, {m + 1}, t$: t$ = SPACE$(LEN(t$)): GET #{q}, {m + 1}, t$: PRINT t$: PUT #{q}, {m + 1}, fx"); size[nm] = m + 6
                w(f"PUT #{q}, {m + 7}, d#"); size[nm] = m + 14
            else: w(f"SEEK #{q}, {i(1, m + 1)}: PRINT LEN(INPUT$({i(1, 20)}, {q})); EOF({q}); LOC({q})")
    for _ in range(i(25, 60)):
        if R.random() < .2: w(c([f"i% = {i(1, 3)}", f"x = {i(-9, 99)} / 4", f"l& = {i(-90000, 90000)}", f"d# = {i(1, 99)} / 7", f"s$ = {strs()}", f"g$({i(1, 3)}) = {strs()}", "SWAP s$, t$"]))
        step()
    w("CLOSE")
    for nm in names:
        w(f'show "{nm}t"'); size.setdefault(nm + "t", 0)
    for v in sorted(size): w(f'KILL "{v}"')
    w("ON ERROR GOTO 0"); w("END")
    text = ["DEFINT Z", "TYPE rec", "a AS SINGLE", "b AS STRING * 18", "d AS DOUBLE", "END TYPE", "TYPE large", "a AS STRING * 40", "END TYPE",
            "DIM SHARED g$(5)", "DIM rr AS rec, big AS large, fx AS STRING * 6, i%, x, l&, d#, s$, t$", 'i% = 1: x = 1.5: s$ = "start"', "ON ERROR GOTO h"] + L + \
        ['h: tries = tries + 1: PRINT "<"; ERR; ">"; : IF tries > 300 THEN END', "RESUME NEXT", "FUNCTION f (x)", "f = x * 2: g$(1) = g$(1) + \"f\"", "END FUNCTION",
         "SUB show (n$)", 'OPEN n$ FOR APPEND AS #9: PRINT n$; LOF(9): CLOSE #9', "OPEN n$ FOR INPUT AS #9", 'WHILE NOT EOF(9): LINE INPUT #9, t$: PRINT "["; t$; "]": WEND', "CLOSE #9", "END SUB"]
    open(f"{out}/fr{seed}x{k}.bas", "w").write("\n".join(text) + "\n")

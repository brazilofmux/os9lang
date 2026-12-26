#!/usr/bin/env python3
"""edits.py SEED SESSIONS FILE.bas... -- types programs into basic's compiler, changes lines at random, and RUNs.
Each RUN must make the program that compiling all lines makes, but for where variables are, and
must find mistakes when bc finds some, the same ones when all is compiled.  Uses build/lines, bc."""
import collections, os, random, re, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from number import number
B = HERE + "/../build/"; stats = collections.Counter()
names = {int(n): x for x, n in reversed(re.findall(r"^\s+x(\w+) = (\d+);", open(B + "optab.pas.const").read(), re.M))}
SPEC = {int(n): (names[int(n)], ops.strip()) for n, ops in re.findall(r"spec\[(\d+)\] := '(.{4})'", open(B + "optable.pas").read())}

ENTER = bytes([2 * next(k for k, v in SPEC.items() if v[0] == "rt"),
               int(re.search(r"^\s+renter = (\d+);", open(B + "optab.pas.const").read(), re.M)[1])])

def session(rnd, prog):
    """commands, and the text at each RUN"""
    text = {}; out = []; runs = []; undo = []
    words = [t for _, t in prog]; names = re.findall(r"[A-Za-z][A-Za-z0-9]*[$%!#&]?", " ".join(words))
    def put(n, t):
        out.append(f"{n} {t}" if t else str(n))
        if t: text[n] = t
        else: text.pop(n, None)
    def run(): out.append("RUN"); runs.append(dict(text))
    order = list(prog)
    if rnd.random() < .3: rnd.shuffle(order)
    for n, t in order: put(n, t)
    run()
    for _ in range(rnd.randint(4, 25)):
        ks = sorted(text)
        if not ks: break
        k = rnd.choice(ks); old = text[k]; what = rnd.random()
        if undo and rnd.random() < .45: put(*undo.pop())
        elif what < .2: undo.append((k, old)); put(k, "")
        elif what < .3: put(k, old)
        elif what < .4: undo.append((k, old)); put(k, rnd.choice(words))
        elif what < .6:
            free = [n for n in (k + 1, k + 3, k - 1) if 0 <= n <= 65529 and n not in text]
            if free: n = rnd.choice(free); undo.append((n, "")); put(n, rnd.choice(words))
        elif what < .8:
            t = list(re.finditer(r"[A-Za-z][A-Za-z0-9]*[$%!#&]?|\d+", old))
            if t:
                m = rnd.choice(t); w = rnd.choice(names or ["X"]) if m[0][0].isalpha() else str(rnd.choice([0, 1, 2, 300, rnd.choice(ks)]))
                undo.append((k, old)); put(k, old[:m.start()] + w + old[m.end():])
        elif what < .9:
            t = rnd.choice(["DIM Z(5)", "PRINT Z(1)", "DEFINT A-C", "FOR I=1 TO 2", "NEXT", "NEXT I", "ON ERROR GOTO 0", "WHILE X", "WEND", "DO", "LOOP", "EXIT FOR",
                            "CONST Q=5", "Q=1", "PRINT Q", "DIM Z(2,3)", "Z(1,1)=2", "DATA 1,2", "RESTORE", "IF X THEN", "ELSE", "END IF", "DIM X AS LONG", "DEF FNZ(X)=X+1",
                            "PRINT FNZ(2)", "zz:", "GOTO zz", "SELECT CASE X", "CASE 1", "END SELECT", "SUB S1", "END SUB", "OPTION BASE 1", "PRINT ERL", "X$=", "A%=B%+1", "DIM SHARED X%"])
            n = k + rnd.choice([0, 1, 2]); undo.append((n, text.get(n, ""))); put(n, t)
        else: undo.append((k, old)); put(k, old[:rnd.randint(1, len(old))])
        if rnd.random() < .5: run()
    run(); return out, runs

def frames(b):
    i = 0; out = []
    while i < len(b):
        k = b[i:i+1]; i += 1
        if k == b"E": out.append(("E",)); continue
        n = int.from_bytes(b[i:i+3], "big"); lines = int.from_bytes(b[i+3:i+5], "big"); np = b[i+5]; i += 6
        ends = [int.from_bytes(b[i+2*j:i+2*j+2], "big") for j in range(np)]; i += 2 * np
        out.append((k.islower(), b[i:i+n], b[i+n:i+n+5*lines], ends, "joined" if k in b"Pp" else "all compiled")); i += n + 5 * lines
    return out

def same(a, b, ta, tb):
    """'' if the programs are the same but for addresses, else what is not"""
    if a[2] != b[2]: return "lines"
    if a[3] != b[3]: return "pages"
    if len(a[1]) != len(b[1]): return "length"
    x, y = a[1], b[1]
    if x[10:20] != y[10:20] or x[23:26] != y[23:26]: return "header"
    to, fro = {}, {}; starts = collections.defaultdict(list)
    for j in range(0, len(a[2]), 5): starts[a[2][j]].append(int.from_bytes(a[2][j+1:j+3], "big"))
    begins = set(); goals = []; pages = len(a[3]); w = lambda s, o: int.from_bytes(s[o:o+2], "big")
    for p in range(pages):
        base = 26 + p * 7680; o = 0; end = a[3][p]; st = sorted(set(starts[p])) + [end]
        o = base
        if p == 0: o += 7
        for s0, s1 in zip(st, st[1:]):
            if x[o:base+s0] != y[o:base+s0]: return f"between lines, page {p} at {o-base}"
            o = base + s0
            while o < base + s1:
                if x[o+2:o+4] == ENTER:     # a procedure begins with its frame's size
                    if x[o:o+4] != y[o:o+4]: return "frame"
                    begins.update([(p, o - base), (p, o + 2 - base)]); o += 4; continue
                if x[o] != y[o]: return f"instruction, page {p} at {o-base}: {SPEC.get(x[o]//2)} {SPEC.get(y[o]//2)}"
                name, ops = SPEC[x[o] // 2]; begins.add((p, o - base)); o += 1
                for t in ops:
                    if t in "brup":
                        n = 3 if t == "p" else 1
                        if x[o:o+n] != y[o:o+n]: return f"operand of {name}"
                        o += n
                    elif t == "s":
                        n = 1 + x[o]
                        if x[o:o+n] != y[o:o+n]: return "string"
                        o += n
                    else:
                        u, v = w(x, o), w(y, o); o += 2
                        if u != v or u in to or v in fro:
                            if t == "R": 
                                if u != v: return f"branch, page {p} at {o-base-2}"
                                continue
                            if t == "w" and u == v: continue      # (a constant)
                            # what a statement keeps values in for itself depends on what was typed first
                            if (u in ta) != (v in tb): return f"address in {name}: {u:x} {v:x}, one is a statement's own"
                            if u in ta: continue
                            if to.setdefault(u, v) != v or fro.setdefault(v, u) != u: return f"address in {name}, page {p} at {o-base-2}: {u:x} {v:x}, was {to.get(u,0):x}"
                        elif t in "gh" and u not in ta: to[u] = v; fro[v] = u
        if a[0] != b[0]: return "ON ERROR"
        if a[0]:                # a table of statements
            t = w(x, base + 7678)
            if t != w(y, base + 7678): return f"statements, page {p}"
            o = base + t; last = -1; begins.add((p, end)); at = set()
            while True:
                e = w(x, o); n = 2 + 3 * (e >> 15) + 2 * (e >> 14 & 1) + 3 * (e >> 13 & 1)
                if e == 0xFFFF: n = 2
                if x[o:o+n] != y[o:o+n]: return f"statements, page {p} at {o-base-t}"
                if e != 0xFFFF:         # (both are made by the same code: is it right at all?)
                    k = e & 0x1FFF; q = o + 2
                    if k < last: return f"statements, page {p}: {k} after {last}"
                    last = k; at.add(k); goals.append((p, k))
                    if e >> 15: goals.append((x[q], w(x, q + 1))); q += 3
                    if e >> 14 & 1: q += 2
                    if e >> 13 & 1: goals.append((x[q], w(x, q + 1)))
                o += n
                if e == 0xFFFF: break
            for k in starts[p]:
                if k not in at: return f"statements, page {p}: no line at {k}"
    for q, k in goals:
        if q != 255 and k and (q, k) not in begins: return f"statements: {q} {k} is no instruction"
    p, o = x[23], w(x, 24)
    while p != 255:
        o += 26 + p * 7680; n = x[o]
        if n == 255 and x[o+2:o+4] and x[o+1] in (255, p + 1):
            if x[o:o+4] != y[o:o+4]: return "DATA goes on"
            p, o = x[o+1], w(x, o + 2)
        else:
            if x[o:o+n+1] != y[o:o+n+1]: return "DATA"
            o += n + 1 - 26 - p * 7680
    return ""

def lines(cmds, d):
    try: p = subprocess.run([B + "lines", d + "/x", d + "/d"], input="\n".join(cmds).encode("latin1") + b"\n", capture_output=True, timeout=20)
    except subprocess.TimeoutExpired: raise RuntimeError("it hangs")
    if p.returncode or p.stderr: raise RuntimeError((p.stdout[-200:] + p.stderr[:300]).decode("latin1"))
    said = p.stdout.decode("latin1"); own = set(); out = []; f = frames(open(d + "/x", "rb").read())
    for l in re.findall(r"^~(.*)", said, re.M):       # from here only: places for a statement's own values
        if l == " run": out.append(set(own))
        elif not l: own = set()
        else: a, n = map(int, l.split()); own.update(range(a % 65536, a % 65536 + n))
    return re.sub(r"(?m)^~.*\n", "", said), [x + (o,) for x, o in zip(f, out)]

def check(seed, f):
    rnd = random.Random(seed)
    try: prog = number(open(f, encoding="latin1").read())[0]
    except ValueError: return "skip"
    if not prog or len(prog) > 400: return "skip"
    cmds, runs = session(rnd, prog)
    with tempfile.TemporaryDirectory() as d:
        try: _, got = lines(cmds, d); said, want = lines(["ALWAYS"] + cmds, d)
        except RuntimeError as e: return f"crash: {e}"
        if len(got) != len(runs) or len(want) != len(runs): return f"{len(got)} {len(want)} runs of {len(runs)}"
        for i, (g, w, t) in enumerate(zip(got, want, runs)):
            stats["runs"] += 1; stats[g[4] if g[0] != "E" else "mistakes"] += 1
            if (g[0] == "E") != (w[0] == "E"): return f"run {i}: {g[0]} {w[0]}"
            if g[0] != "E":
                e = same(g, w, g[-1], w[-1])
                if e: return f"run {i}: {e}"
            ks = sorted(t); u = "label not defined"; open(d + "/b.bas", "w", encoding="latin1").write("".join(f"{k} {t[k]}\n" for k in ks))
            p = subprocess.run([B + "bc", d + "/b.bas", d + "/p", d + "/q"], capture_output=True).stdout.decode("latin1")
            bcerr = re.findall(r"^bc: line (\d+): (.*)", p, re.M)
            if bool(bcerr) != (w[0] == "E"): return f"run {i}: bc says {bcerr[:2]}, basic {w[0]}"
        if bcerr:
            m = re.search(r"(\d+) error\(s\)\n$", said); ls = said.split("\n")
            mine = [re.match(r"line (\d+): (.*)", l).groups() for l in ls[-2-int(m[1]):-2]] if m else []
            his = [(str(ks[min(int(a), len(ks)) - 1]), b) for a, b in bcerr]; inner = u in [b for _, b in his + mine]
            if any(b != u for _, b in his): his = [z for z in his if z[1] != u]
            if any(b != u for _, b in mine): mine = [z for z in mine if z[1] != u]
            # a jump into a SUB is found later than by bc: then the rest differs
            if sorted(mine) != sorted(his) and not (inner and re.search(r"(?mi)\b(SUB|FUNCTION|DEF)\b", "\n".join(t.values()))): return f"messages: bc {his[:3]} basic {mine[:3]} ALL {sorted(set(his) ^ set(mine))[:4]}"
    return ""

if __name__ == "__main__":
    if sys.argv[1] == "make":           # for tools/linetest.sh: SEED FOLDER FILE.bas: a session's commands
        rnd = random.Random(int(sys.argv[2])); k = 0
        for f in sys.argv[4:]:
            try: prog = number(open(f, encoding="latin1").read())[0]
            except ValueError: continue
            if 3 < len(prog) < 120: k += 1; open(f"{sys.argv[3]}/i{k}", "w", encoding="latin1").write("\n".join(session(rnd, prog)[0]) + "\n")
        sys.exit()
    if sys.argv[1] == "cmp":            # HERE THERE: what both wrote; places that nothing uses can differ
        g, w = (frames(open(f, "rb").read()) for f in sys.argv[2:4])
        if len(g) != len(w): sys.exit(f"{len(g)} runs of {len(w)}")
        for i, (a, b) in enumerate(zip(g, w)):
            e = a[0] != b[0] or a[0] != "E" and (a[4] != b[4] or same(a, b, set(), set()))
            if e: sys.exit(f"run {i}: {e}")
        print(len(g), sum(a[0] != "E" for a in g)); sys.exit()
    seed, n, files = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3:]
    for k in range(n):
        f = files[(seed * 7919 + k) % len(files)]; e = check(seed * 100000 + k, f)
        stats["sessions"] += e != "skip"; stats["skipped"] += e == "skip"
        if e and e != "skip": stats["BAD"] += 1; print(f"BAD {seed * 100000 + k} {f}: {e}"[:900])
    print(dict(stats))

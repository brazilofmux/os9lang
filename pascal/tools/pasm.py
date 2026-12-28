#!/usr/bin/env python3
"""pasm.py [-l] [-c CALLS] IN OUT    assemble p7's P-code text into a program for
                            prun; -l lists the routines, CALLS (lines: how
                            often, caller, called) says which to keep together
   pasm.py --inc FILE       write the engine's jump tables, for lwasm
   pasm.py --lib FILE       write lib/math.pas's routines as the assemblers want them
   pasm.py --pas FILE       write the tables for src/asm/pasm.pas
-m keeps constants that are the same once (the assembler on the CoCo does not).
With -B before all that, it is for BASIC: its instructions and errors are in
basic/engine, its files begin with bcP3, and it has none of the libraries. After
offset 21 comes: 22 the parts of brunlib that it needs (bit 0: always; 1: dbls.asm,
2: files.asm, 3: extra.asm, 4: graph.asm, 5: graph2.asm)  23 DATA's page and offset (page 255: none).
With -C before all that, it is for C: c/engine/, and its files begin with ccP5.
   pasm.py -C [-l] FILE... OUT    what c1 wrote for each file, and libraries (*.lib): several
                            such in one file, of which only what is used goes in
   pasm.py -B P Q OUT       P and Q are what bc writes: the program, and its SUBs
   pasm.py -B --text P Q    print them as text
   pasm.py -B --codes FILE  write the numbers of BASIC's instructions, for bc
   pasm.py -B --lib FILE    write brunlib: its parts, 7.5K each, from basic/build

src/asm/pasm.pas does the same on the CoCo, and must make the same file.

A function of lib/math.pas goes in when the program uses it (sin is rtsin
there), with those it calls; a call of its scale or expo is the engine's own.
It picks each instruction's shortest form, packs the routines into 7.5K pages
and gives static storage its addresses. A routine too big for a page is cut
into pieces, where the fewest branches cross; a "far" goes on in the next, and
a branch to another piece goes by way of a far in its own. A string constant
that the next instructions use up goes in the code, not in the data, if it is
from the same routine. The file:
   0  "p7P3"            4  where the data goes    6  its length
   8  the end of the storage after it            10  pages
  11  the program's page and offset (3 bytes)    14  the line table's place in
  the file (4 bytes)   18  its entries   20  the memory it needs   22  the data, the pages, the
  line table: page, offset, line (1, 2, 2 bytes); the run-time errors, a line each"""
import itertools, math, os, re, struct, sys
from fractions import Fraction
HERE = os.path.dirname(os.path.abspath(__file__))
BASIC = sys.argv[1:2] == ["-B"]
C = sys.argv[1:2] == ["-C"]
if BASIC or C: del sys.argv[1]
MERGE = "-m" in sys.argv[1:]
if MERGE: sys.argv.remove("-m")
ENGINE = HERE + ("/../../basic/engine/" if BASIC else "/../../c/engine/" if C else "/../engine/")
DATA0, PAGE, HLEN = 0x580 if BASIC else 0x500, 7680, 26 if BASIC else 22      # a page must fit at $E000, below $FE00

ops, rts, rrs, lops, cur = [], [], [], [], None
PART = {"funcs": 0, "strs": 0, "dbls": 1, "files": 2, "extra": 3, "graph": 4, "graph2": 5, "music": 6}      # where they are in brunlib
LIBVER, LIB1 = 6, 3            # its first word, and the number of its first routine
RTSIZE = {}                    # C: how much the arguments of a native routine take
mods = {}                      # BASIC: the parts of its native code, and their routines
for l in open(ENGINE + "pcode.txt"):
    f = l.split("#")[0].split()
    if not f: continue
    if f[0][0] == "%": cur = mods.setdefault(f[1], []) if len(f) > 1 else dict(rt=rts, rr=rrs, lop=lops)[f[0][1:]]
    elif cur is not None:
        cur.append(f[0])
        if len(f) > 1: RTSIZE[f[0]] = int(f[1])
    else: ops.append((f[0], f[1:]))
OP = {n: (2 * i, a) for i, (n, a) in enumerate(ops)}
if C:                          # each jump has a second form, with 0 and then a word
    for n, (k, t) in list(OP.items()):
        if t[-1:] == ["r"]: OP[n + "z"] = (k, t[:-1] + ["z"])
assert not set(lops) & set(OP), set(lops) & set(OP)
SIZE = dict(b=1, u=1, w=2, r=1, R=2, p=3, z=3)
def isize(form):
    """bytes in an instruction"""
    if form[0] == "stm": return 0
    return 1 + sum(1 + len(v) if k == "s" else SIZE[k] for v, k in zip(form[1], OP[form[0]][1]))
assert len(ops) <= 128, len(ops)
# BASIC with ON ERROR: "stm" says that a statement begins there; a = [where RESUME goes if not
# there, where RESUME NEXT goes if not to the next one, or "none": no statement, ERL].
# See basic/engine/strs.asm for the table that is made of them, at the end of each page
OP["stm"] = (None, [])

# as in p7's own run-time, by number
ERRORS = """error
no case constant matches the selector
mod by a divisor that is not positive
division by zero
index out of range
value out of range
nil pointer dereferenced
dispose of nil
set element out of range
out of memory
ln of a number not greater than zero
sqrt of a negative number
round of a number too large
file not open for writing
file not open for reading
read past the end of a file
cannot open the file
a digit was expected
integer too large
integer overflow
trunc of a number too large
put with the file buffer undefined
field width less than 1
fraction digits less than 1
reset of a file never written
stack overflow
real overflow
real too large
""".replace("\n", "\r").encode()

if BASIC or C:
    byn = dict(l.rstrip().split(" ", 1) for l in open(ENGINE + "errors.txt") if l[0] != "#")
    ERRORS = "".join(byn.get(str(n), byn["0"]) + "\r" for n in range(max(map(int, byn)) + 1)).encode()

# what may come between a string's address and its use, and the uses
PUSH = ("c0", "c1", "conb", "conw", "lal", "lalw", "ldl", "ldlw", "ldg")
LAST = [rts.index(n) for n in (("_exit",) if C else ("done", "halt")) if n in rts]
USERS = [("rt", [rts.index(n)]) for n in ("wrs", "scmp", "prs") if n in rts]

def die(n, msg): sys.exit(f"pasm: line {n}: {msg}")

def b(v): return -128 <= v <= 127
def u(v): return 0 <= v <= 255

NATIVE = {n: k for k in mods for n in mods[k]}
native = lambda n: LIB1 + list(NATIVE).index(n)

# mnemonic -> its forms, the shortest first: (instruction, may it be used, operands)
def forms(m, a):
    v = a[0] if a and isinstance(a[0], int) else None
    if m == "con":
        if v in (0, 1): return [("c%d" % v, [])]
        return [("conb", a)] if u(v) else [("conw", a)]
    if m in ("lag", "lap"): return [("conw", a)]
    if C:
        if m == "incl" and a[1] == 1: return [("inl", a[:1])]
        if m == "adp": return [("adiw", a)]
        if m in ("ret", "retf", "retl"): return [(m, a)]
        if m == "sao" and v == 0: return [("sai", [])]
        if m in lops: return [("lop", [3 * lops.index(m)])]
        if m + "z" in OP: return [(m, a), (m + "z", a)]
    if m in ("adi", "adp"): return [(m + "w", a)]
    if m in ("ldl", "stl", "lal"): return [(m if b(v) else m + "w", a)]
    if m == "ldo": return [("ldi", [])] if v == 0 else [("ldo", a)]
    if m == "sto": return [("sti", [])] if v == 0 else [("sto", a)]
    if m == "idx":
        lo, hi, n = a; c = hi - lo + 1
        if c > 65535: c = 65535
        if n in (1, 2): return [("idx%d" % n, [lo, c])]
        return [("idxn", [lo, c, n])] if u(c) and u(n) else [("idxw", [lo, c, n])]
    if m in ("jmp", "jf", "jfk", "jtk"): return [(m, a), (m + "w", a)]
    if m in ("caseq", "nxtul", "nxtdl"): return [(m + "w", a)]
    if m in ("ret", "retf"): return [(m if b(v) else m + "w", a)]
    if m == "retr": return [(m if u(v) else m + "w", a)]
    return [(m, a)]

class Ins:
    __slots__ = "n line m a forms k off size".split()

def plus(g, k):
    """a symbol, or one with an offset, k further on"""
    if isinstance(g, tuple): g, j = g; k += j
    return (g, k)

CMP = ("eq", "ne", "lt", "le", "gt", "ge")
def sym(v): return isinstance(v, tuple) or isinstance(v, str) and v[0] in "G"

def fuse(t):
    """one or two instructions that do what the last few in t do: how many
    those are, and the new ones; or None"""
    (m, a), n = t[-1], len(t)
    p, pa = t[-2] if n > 1 else ("", [])
    q, qa = t[-3] if n > 2 else ("", [])
    word = lambda v: isinstance(v, int) and -32768 <= v <= 32767
    if m == "jf":
        if p in CMP and q == "con": return 3, [("ji" + p, qa + a)]
        if p in CMP: return 2, [("j" + p, a)]
    if m in ("add", "sub"):
        if p == "ldl" and b(pa[0]): return 2, [(m + "l", pa)]
        if p == "ldg": return 2, [(m + "g", pa)]
    if m in ("stl", "stg"):
        v, near = m[2], m == "stg" or b(a[0])
        if p == "adi" and q == "ld" + v and qa == a and near: return 3, [("inc" + v, a + pa)]
        if p == "con" and near: return 2, [("si" + v, a + pa)]
        if p == "ld" + v and near and (v == "g" or b(pa[0])): return 2, [("mv" + v, pa + a)]
    if m in ("ldl", "ldg") and p == "st" + m[2] and pa == a and (m == "ldg" or b(a[0])): return 2, [("te" + m[2], a)]
    if m == "addp":
        if p == "lag": return 2, [("adp", pa)]
        if p == "lal": return 2, [("adl", pa)]
        if p == "lax": return 2, [("adx", pa)]
    if m == "adp" and p == "idx" and sym(a[0]) and pa[2] in (1, 2):
        return 2, [("ixg%d" % pa[2], [pa[0], min(pa[1] - pa[0] + 1, 65535), a[0]])]
    if m == "ldo" and a[0] or m == "adp" and isinstance(a[0], int):
        k, rest = a[0], [("ldo", [0])] if m == "ldo" else []
        if p == "adp": v = pa[0]; return 2, [(p, [v + k if isinstance(v, int) else plus(v, k)])] + rest
        if p in ("adl", "adx") and word(pa[-1] + k): return 2, [(p, pa[:-1] + [pa[-1] + k])] + rest
        if p in ("ixg1", "ixg2"): return 2, [(p, pa[:2] + [plus(pa[2], k)])] + rest
    if m == "ldo" and not a[0] and p == "adp": return 2, [("ldag", pa)]
    if m == "sto" and p == "con": return 2, [("stic", a + pa)]
    return None

BACK = dict(eq="ne", ne="eq", lt="ge", le="gt", gt="le", ge="lt", ltu="geu", leu="gtu", gtu="leu", geu="ltu")
TWICE = dict(eq="eq", ne="ne", lt="gt", le="ge", gt="lt", ge="le")
def fusec(t):
    """the same for C"""
    (m, a), n = t[-1], len(t)
    p, pa = t[-2] if n > 1 else ("", [])
    q, qa = t[-3] if n > 2 else ("", [])
    word = lambda v: isinstance(v, int) and -32768 <= v <= 32767
    if m in ("jf", "jt"):
        if p == "not": return 2, [("jt" if m == "jf" else "jf", a)]
        if p in BACK:
            c = p if m == "jf" else BACK[p]
            if q == "con" and word(qa[0]) and c in CMP: return 3, [("ji" + c, qa + a)]
            return 2, [("j" + c, a)]
    if m[:2] == "ji" and m[2:] in CMP:
        if p == "ldl" and b(pa[0]): return 2, [("jl" + m[2:], pa + a)]
        if a[0] == 0 and m[2:] in ("eq", "ne"): return 1, [("jt" if m == "jieq" else "jf", a[1:])]
    if m == "addp":
        if p == "ldl" and b(pa[0]): return 2, [("addl", pa)]
        if p == "lal": return 2, [("adl", pa)]
        if p == "con": return 2, [("adi", pa)]
        if p == "lag": return 2, [("adp", pa)]
    if m == "sub":
        if p == "ldl" and b(pa[0]): return 2, [("subl", pa)]
        if p == "con" and pa[0] != -32768: return 2, [("adi", [-pa[0]])]
    if m == "and" and p == "con": return 2, [("andi", pa)]
    if m in ("adi", "adp") and p in ("adi", "adp", "lag", "adl", "ixg2"):
        if m == "adi" and p == "adi": return 2, [("adi", [(pa[0] + a[0] + 32768) % 65536 - 32768])]
        if m == "adi" and p == "adl": return 2, [(p, [pa[0] + a[0]])] if word(pa[0] + a[0]) else None
        if m == "adi": return 2, [(p, [plus(pa[0], a[0])])]
        if p == "adi": return 2, [("adp", [plus(a[0], pa[0])])]
    if m == "adi" and a[0] == 0 and n > 1: return 2, [(p, pa)]
    if m in ("stl", "stg"):
        v, near = m[2], m == "stg" or b(a[0])
        if p == "adi" and q == "ld" + v and qa == a and near: return 3, [("inc" + v, a + pa)]
        if p == "con" and near: return 2, [("si" + v, a + pa)]
        if p == "addl" and v == "l" and q == "ldl" and near and b(qa[0]) and a in (pa, qa): return 3, [("avl", (qa if a == pa else pa) + a)]
        if p == "ldl" and v == "l" and near and b(pa[0]): return 2, [("mvl", pa + a)]
    if m in ("ldl", "ldg") and p == "st" + m[2] and pa == a and (m == "ldg" or b(a[0])): return 2, [("te" + m[2], a)]
    if m == "adp" and p == "lsl1": return 2, [("ixg2", a)]
    if q == "ldl" and b(qa[0]):
        if p == "adp" and m in ("ldc", "sac"): return 3, [("lxc" if m == "ldc" else "sxc", qa + pa)]
        if p == "ixg2" and m in ("ldi", "sai"): return 3, [("lx2" if m == "ldi" else "sx2", qa + pa)]
        if p == "incl" and pa[0] == qa[0]:
            if pa[1] == 1 and m in ("ldc", "sac"): return 3, [("ldcp" if m == "ldc" else "stcp", qa)]
            if pa[1] == 2 and m == "ldi": return 3, [("ldip", qa)]
    if m in ("ldc", "ldi", "ldo") and p == "ldl" and b(pa[0]): return 2, [({"ldc": "ldcv", "ldi": "ldpv", "ldo": "ldov"}[m], pa + a)]
    if m in ("sxc", "sx2") and p == "con" and pa[0] == 0: return 2, [("z" + m[1:], a)]
    if m in ("ldi", "sai") and p == "adi" and u(pa[0]): return 2, [("ldo" if m == "ldi" else "sao", pa)]
    return None
if C: fuse = fusec

JUMPS = ("jt", "jmp", "jf", "jfk", "jtk", "forup", "fordn", "caseq", "nxtul", "nxtdl", "nxtug", "nxtdg", "gosub", "nxti", "nxtl", "nxtf")
ENDS = ("jmp", "ret", "retf", "retl", "retr", "goto", "err", "retsub")

def follower(ins, k):
    """the next statement after the one at k (the program's end has none, and no errors)"""
    return next((j for j in range(k + 1, len(ins)) if ins[j].m == "stm"), k)

def simplify(p, outside):
    """routine p without what cannot be reached: conditions that are constant
    are decided, and a jump to a jump goes where that one does. outside has the
    labels that gotos in other routines go to"""
    ins, at = p["ins"], p["labels"]
    fresh = 0
    def label(k):                             # a label at instruction k
        nonlocal fresh
        for l, j in at.items():
            if j == k: return l
        fresh += 1; l = f"{p['name']}:{fresh}"; at[l] = k; return l
    def follow(k, c, near=40):
        """from k, with constant c on top (None: no matter): where it ends, and what
        is on top there: a constant still, or None when it has been used"""
        while near and k < len(ins):
            near -= 1; m, a = ins[k].m, ins[k].a
            if m == "jmp": k = at[a[0]]
            elif c is None: break
            elif m == "jf": k, c = (k + 1 if c else at[a[0]]), None
            elif m == "jt": k, c = (at[a[0]] if c else k + 1), None
            elif m == "jfk": k, c = (k + 1, None) if c else (at[a[0]], c)
            elif m == "jtk": k, c = (at[a[0]], c) if c else (k + 1, None)
            elif m == "not" and c in (0, 1): k, c = k + 1, 1 - c
            else: break
        return k, c
    again = True
    while again:
        again = False
        # conditions and jumps
        for k in range(len(ins)):
            x = ins[k]; m, a = x.m, x.a
            if m == "con" and isinstance(a[0], int):
                j, c = follow(k + 1, a[0])
                if c is None and j != k + 1: x.m, x.a = "jmp", [label(j)]; again = True
            elif m in ("jmp", "jf", "jt"):
                j, _ = follow(at[a[0]], None)
                if j != at[a[0]]: x.a = [label(j)]; again = True
            elif m in ("jfk", "jtk"):         # on arrival the top is 0, or 1
                j, c = follow(at[a[0]], int(m == "jtk"))
                if c is not None:
                    if j != at[a[0]] and c == int(m == "jtk"): x.a = [label(j)]; again = True
                elif m == "jfk": x.m, x.a = "jf", [label(j)]; again = True
        # what can be reached
        seen, todo = set(), [0] + [at[l] for l in at if l in outside]
        while todo:
            k = todo.pop()
            while k < len(ins) and k not in seen:
                seen.add(k); x = ins[k]
                if x.m in JUMPS: todo.append(at[x.a[-1]])
                if x.m == "stm":
                    if x.a[0]: todo.append(at[x.a[0]])
                    if x.a[1] != "none": todo.append(at[x.a[1]] if x.a[1] else follower(ins, k))
                if x.m in ENDS or x.m == "rt" and x.a[0] in LAST: break
                k += 1
        drop = {k for k in range(len(ins)) if k not in seen}
        for k in seen:                        # a jump to the next one
            if ins[k].m == "jmp" and all(j in drop for j in range(k + 1, at[ins[k].a[0]])) and at[ins[k].a[0]] > k: drop.add(k)
        if drop:
            again = True; new, n = [0] * (len(ins) + 1), 0
            for k in range(len(ins)): new[k] = n; n += k not in drop
            new[len(ins)] = n
            ins[:] = [x for k, x in enumerate(ins) if k not in drop]
        else: new = range(len(ins) + 1)
        refs = {x.a[-1] for x in ins if x.m in JUMPS} | outside | {l for x in ins if x.m == "stm" for l in x.a[:2]}
        for l in list(at):
            if l in refs: at[l] = new[at[l]]
            else: del at[l]

def shorten(p):
    """routine p's instructions, fused where no label is in between"""
    at = {}
    for l, k in p["labels"].items(): at.setdefault(k, []).append(l)
    out, floor = [], 0
    for k, x in enumerate(p["ins"]):
        if k in at:
            floor = len(out)
            for l in at[k]: p["labels"][l] = floor
        out.append(x)
        todo = []
        while True:
            f = fuse([(i.m, i.a) for i in out[max(floor, len(out) - 3):]])
            if f:
                n, new = f; first = out[-n]; del out[-n:]
                todo = [(m, a, first) for m, a in new] + todo
            if not todo: break
            m, a, first = todo.pop(0)
            i = Ins(); i.n, i.line, i.m, i.a = first.n, first.line, m, a; out.append(i)
    for l in at.get(len(p["ins"]), []): p["labels"][l] = len(out)
    if C:                                     # two variables at once, where nothing better was found
        k = 0; to = set(p["labels"].values())
        while k + 1 < len(out):
            x, y = out[k:k + 2]
            if x.m == y.m == "ldl" and k + 1 not in to and b(x.a[0]) and b(y.a[0]):
                x.m, x.a = "ldl2", x.a + y.a; del out[k + 1]
                z = out[k + 1] if k + 1 < len(out) else x
                if z.m in ("jlt", "jle", "jgt", "jge") and k + 2 not in to: x.m, x.a = "jv" + z.m[1:], x.a + z.a; del out[k + 1]; gone = 2
                else: gone = 1
                for l, j in p["labels"].items(): p["labels"][l] = j - gone * (j > k)
                to = set(p["labels"].values())
            k += 1
        k = 0
        while k + 1 < len(out):                # a loop's first test, after i = a constant
            x, y = out[k:k + 2]
            if x.m == "sil" and y.m[:2] == "jl" and y.a[0] == x.a[0] and k + 1 not in to:
                v, c = x.a[1], y.a[1]
                if dict(eq=v == c, ne=v != c, lt=v < c, le=v <= c, gt=v > c, ge=v >= c)[y.m[2:]]:
                    del out[k + 1]
                    for l, j in p["labels"].items(): p["labels"][l] = j - (j > k)
                    to = set(p["labels"].values())
            k += 1
        k = 0
        while k + 1 < len(out):                # i++, and its loop's end
            x, y = out[k:k + 2]
            if x.m == "incl" and x.a[1] == 1 and k + 1 not in to and y.m in ("jlgt", "jlge", "jvgt", "jvge") and y.a[0] == x.a[0]:
                x.m, x.a = "n" + y.m[1:], y.a; del out[k + 1]
                for l, j in p["labels"].items(): p["labels"][l] = j - (j > k)
                to = set(p["labels"].values())
            k += 1
    p["ins"] = out
    for i in out: i.k, i.forms = 0, forms(i.m, i.a)

MATH, LIB0 = ("sin", "cos", "exp", "ln", "atan"), 20000     # lib numbers begin after LIB0

def mathlib(out):
    """from build/math.p: its routines, each after those that call it and with
    constants of its own, so that one reading finds all that a program needs.
    P20001 to P20005 are MATH's"""
    procs, data, names, cur = {}, {}, {}, None
    for l in open(HERE + "/../build/math.p"):
        l = l.rstrip(); f = l.split(None, 1)
        if not f or l[0] == "*" or f[0] in ("line", "bss"): continue
        if f[0] == "proc": p, nm = f[1].split(","); cur = procs[p] = []; names[p] = nm
        if f[0] == "data": d = f[1]; continue
        if f[0] in ("byte", "real"): data[d] = l; continue
        cur.append(l)
    calls = lambda p: [m[1] for l in procs[p] if (m := re.match(r"\s+(?:call|callx \d+,)\s*(P\d+)$", l)) and names[m[1]] not in ("scale", "expo")]
    order, todo = [], [next(p for p in names if names[p] == "rt" + n) for n in MATH]
    num = {p: LIB0 + 1 + k for k, p in enumerate(todo)}; left = set(todo)
    for p in todo:
        for q in calls(p):
            if q not in left: left.add(q); todo.append(q)
    while left:
        p = next(p for p in todo if p in left and not any(p in calls(q) for q in left)); left.remove(p); order.append(p)
    n = LIB0 + 10
    def new(): nonlocal n; n += 1; return n
    for p in order: num.setdefault(p, new())
    with open(out, "w") as o:
        for p in order:
            ren, first = {}, True
            for l in procs[p]:
                m = re.match(r"\s+(call|callx \d+,)\s*(P\d+)$", l)
                if m: l = " rt " + names[m[2]] if names[m[2]] in ("scale", "expo") else f" call P{num[m[2]]}"
                elif "proc" in l: l = f" proc P{num[p]},{names[p]}"
                else:
                    for g in re.findall(r"\bG\d+\b", l):
                        if g not in ren: ren[g] = f"G{new()}"; o.write(f" data {ren[g]}\n{data[g].replace('        ', ' ')}\n")
                    for g in re.findall(r"\bL\d+\b", l): ren.setdefault(g, f"L{new()}")
                    l = re.sub(r"\b[LG]\d+\b", lambda k: ren[k[0]], l)
                o.write(re.sub("^ +", " ", l) + "\n")

def target(q, l): return q["labels"][l] if l in q["labels"] else q["via"][q["place"][l]]

def layout(q):
    """all branches short, then those that must be long"""
    while True:
        off = q["head"]
        for i in q["ins"]:
            i.off = off
            i.size = isize(i.forms[i.k])
            off += i.size
        q["size"], q["at"] = off, [i.off for i in q["ins"]] + [off]
        again = False
        for i in q["ins"]:
            nm, a = i.forms[i.k]; t = OP[nm][1]
            if t and t[-1] == "r":
                far = q["at"][target(q, a[-1])] - (i.off + i.size - 1)
                if not b(far) or C and not far: i.k += 1; again = True
        if not again: return q

def entries(ins, k, i, j):
    """how many bytes instruction k needs in the table of statements, at the most, in a piece
    of a routine from i on to j"""
    if ins[k].m != "stm": return 0
    a = ins[k].a; last = not any(ins[q].m == "stm" for q in range(k + 1, j))
    return 2 + 3 * bool(a[0]) + 3 * bool(a[1] or last) + 2 * bool(a[2])

def cut(p, marked):
    ins, at = p["ins"], p["labels"]; LIMIT = PAGE - (11 if marked else 0)
    def part(i, j, last):
        q = dict(name=p["name"], src=p.get("src", 0), frame=p["frame"], head=0 if i else 2, via={}, place=at, ins=ins[i:j],
                 labels={l: k - i for l, k in at.items() if i <= k < j or last and k == j})
        def far(l, line):
            x = Ins(); x.n, x.line, x.m, x.k, x.forms = 0, line, "far", 0, [("far", [l])]; q["ins"].append(x)
        if not last:
            l = f"{p['name']}/{j}"; at[l] = j; q["via"][j] = len(q["ins"]); far(l, 0)
        for x in ins[i:j]:
            l = br(x)
            if l and l not in q["labels"] and at[l] not in q["via"]:
                q["via"][at[l]] = len(q["ins"]); far(l, 0)
        q["tab"] = 7 + sum(entries(ins, k, i, j) for k in range(i, j)) if marked else 0
        if not last: q["on"] = f"{p['name']}/{j}"
        return layout(q)
    def br(x): return x.forms[-1][1][-1] if OP[x.forms[-1][0]][1][-1:] in (["R"], ["z"]) else None
    if sum(isize(x.forms[-1]) + 10 * (x.m == "stm") for x in ins) + 2 <= LIMIT:
        p["first"] = part(0, len(ins), True); return [p["first"]]
    cross = [0] * (len(ins) + 1)              # the branches over each place
    for k, x in enumerate(ins):
        if br(x):
            t = at[br(x)]; cross[min(k, t) + 1] += 1; cross[max(k, t) + 1] -= 1
    for k in range(len(ins)): cross[k + 1] += cross[k]
    for k, x in enumerate(ins):               # a string and what uses it stay together
        if x.forms[0][0] == "lac":
            while True:
                k += 1; cross[k] = 1 << 30
                if ins[k].forms[0][0] in ("rt", "mov"): break
    out, i = [], 0
    while i < len(ins):
        size, outside, sizes = 2 + 4, set(), []       # as if all branches were long
        for j in range(i, len(ins)):
            x = ins[j]; size += isize(x.forms[-1]) + 10 * (x.m == "stm")
            if br(x) and not i <= at[br(x)] <= j: outside.add(at[br(x)])
            if size + 4 * len(outside) > LIMIT: break
            sizes.append(size)
        else: j = len(ins)
        if j < len(ins):
            ok = [k for k in range(i + 1, j + 1) if sizes[k - i - 1] > PAGE * 3 // 4]
            if not ok: sys.exit(f"pasm: routine {p['name']} cannot be cut into pages")
            if BASIC: ok = [k for k in ok if (ins[k].m == "stm" and ins[k].a[1] != "none" and ins[k].line == ins[min(k + 1, len(ins) - 1)].line if marked else ins[k].line != ins[k - 1].line)]     # where nothing waits on the stack
            if not ok: sys.exit(f"pasm: a line is too long for a page")
            j = min(ok, key=lambda k: (cross[k], -k))
        out.append(part(i, j, j == len(ins))); i = j
    for q in out: assert q["size"] + q["tab"] <= PAGE
    p["first"] = out[0]; return out

def together(pieces, calls):
    """the pieces in an order that puts routines that call each other often in
    one page.  calls: a file of lines: how often, caller, called; or "page"
    and the routines of one, which basic/tools/pages.sh finds"""
    parts = {}
    for q in pieces: parts.setdefault(q["name"], []).append(q)
    text = open(calls).read().split("\n")
    if text[0].startswith("page "):
        out = []
        for k, l in enumerate(l for l in text if l):
            for n in l.split()[1:]:
                for q in parts.pop(n, []): q["want"] = k; out.append(q)
        if C: return out + [q for q in pieces if q["name"] in parts]
        return out + [q for g in parts.values() for q in g]
    group = {n: [n] for n in parts}
    size = lambda g: sum(q["size"] for n in g for q in parts[n])
    for l in text[:-1]:
        _, a, b_ = l.split(); a, b_ = group.get(a), group.get(b_)
        if a is None or b_ is None or a is b_ or size(a) + size(b_) > PAGE: continue
        a += b_
        for n in b_: group[n] = a
    groups = []
    for g in group.values():
        if not any(g is h for h in groups): groups.append(g)
    groups.sort(key=size, reverse=True)
    bins = []                       # whole groups to a page, the first with room
    for g in groups:
        for h in bins:
            if size(h) + size(g) <= PAGE: h += g; break
        else: bins.append(list(g))
    return [q for h in bins for n in h for q in parts[n]]

def depth(procs, top):
    """the stack that the longest chain of calls takes, a routine once in it"""
    done, busy, around = {}, set(), set()
    def go(q):
        if q in busy: around.add(q)
        if q in done or q in busy: return done.get(q, 0)
        busy.add(q); d = 0
        for i in procs[q]["ins"]:
            if i.m in ("call", "callx"): d = max(d, go(i.a[0 if C else -1]))
        busy.discard(q); done[q] = d + procs[q]["frame"] + 24
        return done[q]
    sys.setrecursionlimit(10000)
    d = go(top)
    return d, bool(around)

def brunlib(out):
    """the native code. A part is jumps to the engine, its routines' places, the code. The
    first page begins with a table: the version, where funcs.asm's and strs.asm's parts
    are, and each routine: its place, + $8000 in dbls.asm, $C000 in files.asm, $E000 in
    extra.asm. pcode.txt has them in order, and a program knows only a routine's number
    there: a new one must be the last"""
    links = 3 * sum("jmp" in l and l[0] != "x" for l in open(ENGINE + "links.asm"))
    part = {k: open(HERE + "/../../basic/build/" + k, "rb").read() for k in mods}
    part["funcs"] = part["funcs"][:-links]      # strs.asm's are behind it, and serve both
    n = LIB1 + len(NATIVE) + 5; at = dict(funcs=2 * n, strs=2 * n + len(part["funcs"]), dbls=0x8000, files=0xC000, extra=0xE000)
    table = [LIBVER, at["strs"], at["strs"]]
    place = lambda i: at["strs"] + int.from_bytes(part["strs"][links + 2 * (len(mods["strs"]) + i):][:2], "big")
    for k in mods:
        if k in ("graph", "graph2", "music"): table.append(place(3 + (k == "music")))          # (one, in strs.asm: it goes there)
        else:
            for i in range(len(mods[k])): table.append(at[k] + int.from_bytes(part[k][(k != "funcs") * links + 2 * i:][:2], "big"))
    # not for programs: where an error's line is found, the pauses for basic, and memory for far.asm
    for i in (0, 1, 2, 5, 6): table.append(place(i))
    pages = [b"".join(t.to_bytes(2, "big") for t in table) + part["funcs"] + part["strs"], part["dbls"], part["files"], part["extra"], part["graph"], part["graph2"], part["music"]]
    pages[3] = pages[3].ljust(PAGE - 1536, b"\0") + ERRORS         # for basic, a line each
    for k, p in enumerate(pages):
        if len(p) > PAGE: sys.exit(f"pasm: part {k} of brunlib is too large: {len(p)} bytes")
    open(out, "wb").write(b"".join(p.ljust(PAGE, b"\0") for p in pages))
    print("brunlib:", *(PAGE - len(p) for p in pages), "bytes free in its parts")

def brunlib9(out):
    """the same for a 6809, from basic/build/9. The code is larger, so there are ten pages: funcs.asm and what brun has no place for are in the 8th,
    DOUBLE's functions in the 9th, DRAW and PALETTE USING in the 10th; a routine's place in the table is + $2000 in the 8th, + $4000 in the 9th"""
    links = 3 * sum("jmp" in l and l[0] != "x" for l in open(ENGINE + "links.asm"))
    names = "strs dbls files extra graph graph2 music funcs dfun graph3".split()
    part = {k: open(HERE + "/../../basic/build/9/" + k, "rb").read() for k in names}
    word = lambda k, i: int.from_bytes(part[k][links + 2 * i:][:2], "big")
    n = 2 * (LIB1 + len(NATIVE) + 5); table = [LIBVER | 0x900, n, n]; aux = 5           # (what brun wants of the 8th is first there)
    place = lambda i: n + word("strs", len(mods["strs"]) + i)
    for k in mods:
        if k in ("graph", "graph2", "music"): table.append(place(3 + (k == "music")))
        elif k == "strs": table += [n + word(k, i) for i in range(len(mods[k]))]
        elif k == "funcs": table += [0x2000 + word(k, aux + i) for i in range(len(mods[k]))]
        elif k == "dbls": table += [0x8000 + word(k, i) if word(k, i) else 0x4000 + word("dfun", i) for i in range(len(mods[k]))]
        else: table += [{"files": 0xC000, "extra": 0xE000}[k] + word(k, i) for i in range(len(mods[k]))]
    table += [0] + [place(i) for i in (1, 2, 5, 6)]
    part["strs"] = b"".join(t.to_bytes(2, "big") for t in table) + part["strs"]; part["extra"] = part["extra"].ljust(PAGE - 1536, b"\0") + ERRORS
    for k in names:
        if len(part[k]) > PAGE: sys.exit(f"pasm: {k} of brunlib for a 6809 is too large: {len(part[k])} bytes")
    open(out, "wb").write(b"".join(part[k].ljust(PAGE, b"\0") for k in names))
    print("brunlib for a 6809:", *(PAGE - len(part[k]) for k in names), "bytes free in its parts")

def number(s):
    """BASIC's, exactly: also &H and &O, LONGs of 32 bits"""
    neg = s[0] == "-"; s = s.lstrip("-")
    if s[0] == "&":
        v = int(s[2:], 16) if s[1] == "H" else int(s.lstrip("&O") or "0", 8)
        if v >= 1 << 31: v -= 1 << 32
    else: v = Fraction(s)
    return -v if neg else v

def words(m, s, n):
    """a constant's words, the last on the stack first. A DOUBLE has 10 bytes there:
    sign and exponent, and 64 bits"""
    try:
        v = number(s)
        if m == "conl":
            v = round(v)
            if not -1 << 31 <= v < 1 << 31: raise ValueError
            return [v & 65535, v >> 16 & 65535]
        if m == "conds": v = struct.unpack(">f", struct.pack(">f", float(v)))[0]
        v = float(v)
    except (ValueError, OverflowError, IndexError): die(n, "number too large: " + s)
    if not v: return [0] * 5
    f, e = math.frexp(abs(v)); f = int(f * 2 ** 53) << 11
    return [f >> k & 65535 for k in (0, 16, 32, 48)] + [e - 1 + 0x3FFF | (32768 if v < 0 else 0)]

def chunks(dat):
    """DATA's items in pieces of up to 1.5K, and where each is: piece, place"""
    out, where = [bytearray()], []
    for d in dat:
        if len(out[-1]) + len(d) > 1500: out.append(bytearray())
        where.append((len(out) - 1, len(out[-1]))); out[-1] += bytes([len(d)]) + d
    where.append((len(out) - 1, len(out[-1])))
    for c in out: c += b"\xff\xff\0\0"           # on at page, place; the last: no more
    return out, where

SRCS = [""]                 # C: the names of the source files, from 1
def link(files):
    """C: the files that c1 made, as the lines of one. A file that is a library has several, each
    ending with its "* cc"; what the program defines itself is not taken from there"""
    mods, pubs = [], {}
    for k, f in enumerate(files):
        text = open(f).read().split("\n"); at = 0
        for n, l in enumerate(text):
            if l.startswith("* file "): name = l[7:]
            if l.startswith("* cc:"): mods.append((text[at:n + 1], k > 0 and f.endswith(".lib"), name)); at = n + 1
        if any(text[at:]): sys.exit(f"pasm: {f} is not complete")
    base, out, lost, all_, natv = 0, [], [], [], []
    del SRCS[1:]
    for lines, lib, f in mods:
        top = 0
        move = lambda s: re.sub(r"(?<![\w])([PGL])(\d+)", lambda x: x[1] + str(int(x[2]) + base), s)
        names, own_ = {}, set()
        for l in lines:
            m = l.split(None, 1)
            if m and m[0] in ("pub", "ext"):
                g, nm = m[1].split(","); g = move(g)
                if m[0] == "ext": names[g] = nm; continue
                if nm in pubs and not (lib and not pubs[nm][1]):
                    sys.exit(f"pasm: {nm} is defined twice: in {pubs[nm][2]} and {f}")
                if nm not in pubs: pubs[nm] = (g, lib, f)
                else: names[g] = nm; own_.add(g)  # the program has its own
        all_.append((lines, lib, base, names, own_))
        base += 1 + max((int(x) for l in lines for x in re.findall(r"(?<![\w])[PGL](\d+)", l if not l.startswith(" byte") else "")), default=0)
    for (lines, lib, base, names, own_), (_, _, src) in zip(all_, mods):
        new = {}; src = src.split("/")[-1]; first = len(SRCS); here = [src]
        for g, nm in names.items():
            if g[0] == "P" and nm in rts and g not in own_: natv.append((g, nm))
            elif nm in pubs:
                if pubs[nm][0][0] != g[0]: sys.exit(f"pasm: {nm} is a function in one file and a variable in another")
                new[g] = pubs[nm][0]
            else: lost.append((g, nm))
        fix = lambda x: new.get(x[1] + str(int(x[2]) + base), x[1] + str(int(x[2]) + base))
        for l in lines:
            if l.startswith((" pub", " ext", "* cc")): continue
            if l.startswith(" line") and lib: l = " line 0"
            if l.startswith(" file "):
                x = l[6:].split("/")[-1]
                if x not in here: here.append(x)
                src = x; continue
            if l.startswith(" proc"): out.append(f" file {0 if lib else first + here.index(src)}")
            if l.startswith(" proc"):
                a, b_ = l.split(",", 1); g = re.sub(r"P(\d+)", lambda x: "P" + str(int(x[1]) + base), a)
                l = g + "," + b_
            elif l.startswith(" bss") or l.startswith(" data"): l = re.sub(r"([G])(\d+)", lambda x: x[1] + str(int(x[2]) + base), l)
            elif not l.startswith(" byte"): l = re.sub(r"(?<![\w])([PGL])(\d+)", fix, l)
            out.append(l)
        if not lib: SRCS.extend(here)
    out.append(" file 0")
    for g, nm in natv:                          # one of the engine's; the routine is for a pointer to it
        k = RTSIZE[nm]
        out += [f" native {g},{nm}", f" proc {g},{nm}"] + [f" ldl {6 + a}" for a in range(k - 2, -1, -2)] + [f" rt {nm},{k}", " retf", " endp 0"]
    for nm in ("main", "_start"):
        if nm not in pubs: sys.exit(f"pasm: not defined: {nm}")
    return out + [" proc P0,program", f" call {pubs['_start'][0]},0", " endp 0", "* cc: 0 errors"], dict(lost)

def main(src, out, listing, calls):
    consts, d = {}, None
    procs, cur, syms, data, bss, line, descr = {}, None, {}, bytearray(), [], 0, {}
    lost = {}
    if C: text, lost = link(src)
    else: text = decode(*src) if BASIC else open(src).read().split("\n")
    need = set()
    for k in range(len(text)):
        m = not BASIC and re.match(r"\s+rt (%s)$" % "|".join(MATH), text[k])
        if m: p = f"P{LIB0 + 1 + MATH.index(m[1])}"; need.add(p); text[k] = " call " + p
    if need:
        take = False
        for l in open(HERE + "/../build/mathlib.p"):
            l = l.rstrip()
            if "proc" in l: take = l.split()[1].split(",")[0] in need
            if take:
                if l.split()[0] == "call": need.add(l.split()[1])
                text.append(l)
    def val(s, n):
        s = s.strip()
        if s[0] in "LGP" and s[1:].isdigit(): return s
        if s[0] == "G" and "+" in s: g, k = s.split("+"); return (g, int(k))
        try: return int(s)
        except ValueError: die(n, "bad operand " + s)
    points = {}
    srcno = lastsrc = 0
    done, own, outer, natives = False, set(), [], {}; dat, datat = [], {}; handlers = set()
    for n, l in enumerate(text, 1):
        l = l.rstrip()
        if l.startswith("*"): done |= l == ("* bc: 0 errors" if BASIC else "* cc: 0 errors" if C else "* p7: 0 errors"); continue
        if l.endswith(":"): datat["L" + l[1:-1]] = len(dat)
        if l.startswith("M"): continue               # a SUB's label, in the order of DATA
        if l.endswith(":"): cur["labels"][l[:-1]] = len(cur["ins"]); continue
        f = l.split(None, 1)
        if not f: continue
        m, rest = f[0], f[1] if len(f) > 1 else ""
        if m == "line": line = int(rest); continue
        if m == "file" and C: srcno = int(rest); continue
        if m == "flt" and C: cur["flt"] = True; continue        # it uses floats or doubles
        if m == "erl": cur["erl"] = int(rest); continue
        if m == "proc":
            p, nm = rest.split(",", 1)
            outer.append(cur); cur = procs[p] = dict(name=nm, labels={}, ins=[], n=n, src=srcno); continue
        if m == "endp":
            cur["frame"] = int(rest); cur["own"] = own; own = set(); cur = outer.pop(); continue
        if m == "native":
            g, nm = rest.split(",")
            natives[g] = rts.index(nm); continue
        if m == "bss": bss.append(rest.split(",")); continue
        if m == "data":
            d = consts[rest] = consts.get(rest, bytearray()) if C else bytearray(); own.add(rest); cd = rest; continue
        if m == "zero": d += bytes(int(rest)); continue
        if m == "word":                      # an address, in data
            v = val(rest, n)
            if str(v)[0] == "P": descr[v] = 0; v = "~" + v
            points.setdefault(cd, []).append((len(d), v)); d += bytes(2); continue
        if m == "real":
            v = float(rest)
            if v in (float("inf"), float("-inf")): die(n, "real too large")
            d += struct.pack(">d", v); continue
        if m == "byte": d += bytes(int(x) for x in rest.split(",")); continue
        if cur is None: die(n, "outside a routine: " + l)
        if m == "dat" and BASIC: dat.append(bytes(int(x) for x in rest.split(",")) if rest else b""); continue
        if m == "restore" and BASIC:
            for m, a in (("conw", ["~dp:" + rest]), ("conw", ["~do:" + rest]), ("rtl", [native("rest")])):
                i = Ins(); i.n, i.line, i.m, i.a = n, line, m, a; cur["ins"].append(i)
            continue
        if BASIC and m == "stm":
            a = ["", "none"] if rest == "none" else [("" if x == "L0" else x) for x in rest.split(",")] if rest else ["", ""]
            i = Ins(); i.n, i.line, i.m, i.a = n, line, m, a + [cur.get("erl", 0)]; cur["ins"].append(i); continue
        if BASIC and m == "onerr":
            handlers.add(rest)
            for m, a in (("conw", ["~lp:" + rest]), ("conw", ["~lo:" + rest]), ("rtl", [native("onerr")])):
                i = Ins(); i.n, i.line, i.m, i.a = n, line, m, a; cur["ins"].append(i)
            continue
        if BASIC and m == "lits":
            i = Ins(); i.n, i.line, i.m, i.a = n, line, m, [bytes(int(x) for x in rest.split(",")) if rest else b""]; cur["ins"].append(i); continue
        if BASIC and m == "conf":                       # a SINGLE, as text: by way of a double, as QBasic
            try: b4 = struct.pack(">f", float(number(rest)) or 0.0)
            except (ValueError, OverflowError): die(n, "number too large: " + rest)
            m, rest = "cons", "%d,%d" % (b4[0] << 8 | b4[1], b4[2] << 8 | b4[3])
        if BASIC and m in ("conl", "cond", "conds"):    # a LONG or a DOUBLE; by way of a SINGLE
            for v in words(m, rest, n):
                i = Ins(); i.n, i.line, i.m, i.a = n, line, "con", [v]; cur["ins"].append(i)
            continue
        a = [val(x, n) for x in rest.split(",")] if rest and m != "rt" else []
        if m == "rt" and C: nm, k = rest.split(","); a = [rts.index(nm), int(k)]
        elif m == "rt":
            if rest in NATIVE: m, a = "rtl", [native(rest)]
            elif rest in rrs: m, a = "rtr", [("~real", rrs.index(rest))]
            elif rest in rts: a = [rts.index(rest)]
            else: die(n, f"the engine has no routine {rest} yet")
        if BASIC and m == "rt" and rest == "init":      # it wants to know how large the stack is
            i = Ins(); i.n, i.line, i.m, i.a = n, line, "conw", ["~stk"]; cur["ins"].append(i)
        if m == "lap":
            m = "lag"; descr[a[0]] = 0; a = ["~" + a[0]]
        i = Ins(); i.n, i.line, i.m, i.a = n, line, m, a
        for nm, _ in forms(m, a):
            if nm not in OP and not (C and nm in BACK): die(n, "no such instruction: " + nm)
        cur["ins"].append(i)
    if not done: sys.exit("pasm: the compiler did not finish")
    for p in procs.values():
        for i in p["ins"]:
            if i.m == "call" and i.a[0] in natives: i.m, i.a = "rt", [natives[i.a[0]], i.a[1]]
    if BASIC: procs["P0"] = procs.pop("P0")   # the assembler on the CoCo reads it last
    if C: procs = dict(sorted(procs.items(), key=lambda x: int(x[0][1:]) or 1 << 30))      # by number, and that at the end
    marked = any(i.m == "stm" for p in procs.values() for i in p["ins"])       # ON ERROR
    outside = {i.a[1] for p in procs.values() for i in p["ins"] if i.m == "goto"} | handlers
    for p in procs.values(): simplify(p, outside)
    seen = set()
    def after():
        """nothing else is used: are printf's and scanf's parts for floats needed? If not, _noflt is there"""
        nonlocal flt
        flt = any(procs[q].get("flt") for q in live); more = list(later)
        if not flt:
            no = [q for q in procs if procs[q]["name"] == "_noflt"][0]; more = [no]
            for q in live:
                for i in procs[q]["ins"]:
                    if i.m == "call" and i.a[0] in later: i.a[0] = no
        later.clear(); return more
    live, todo = set(), ["P0"]                # the routines that are used
    flt, later = False, set()                 # C: floats are; printf's and scanf's part for them
    while todo or later:
        if not todo: todo = after(); continue
        q = todo.pop()
        if q in live: continue
        if C and not flt and q in procs and procs[q]["name"] in ("_fltout", "_fltin"):
            later.add(q); continue
        if q in lost: sys.exit(f"pasm: not defined: {lost[q]}")
        live.add(q)
        for i in procs[q]["ins"]:
            if i.m in ("call", "callx"): todo.append(i.a[0 if C else -1])
            elif i.m == "lag" and str(i.a[0])[0] == "~": todo.append(i.a[0][1:])
            for v in i.a if C else ():        # and those that its data points to
                more = [v[0] if isinstance(v, tuple) else v]
                while more:
                    g = more.pop()
                    if g in points and g not in seen:
                        seen.add(g); ds = [w[0] if isinstance(w, tuple) else w for _, w in points[g]]
                        more += ds; todo += [w[1:] for w in ds if w[0] == "~"]
    flt = any(procs[q].get("flt") for q in live)
    for q in list(procs):
        if q not in live: del procs[q]
    descr = {q: 0 for q in (procs if C else descr) if q in descr and q in procs}
    pointed = {w[0] if isinstance(w, tuple) else w for g in seen for _, w in points[g]}
    named = pointed | {v[0] if isinstance(v, tuple) else v for p in procs.values() for i in p["ins"] for v in i.a if isinstance(v, (str, tuple))}
    for g in named & set(lost): sys.exit(f"pasm: not defined: {lost[g]}")
    bss = [x for x in bss if x[0] in named]
    real = any(i.m == "rtr" for p in procs.values() for i in p["ins"])
    if real:                                  # the reals' part of the engine
        data += open(HERE + "/../build/reals", "rb").read()
        i = Ins(); i.n, i.line, i.m, i.a = 0, procs["P0"]["ins"][0].line, "rt", [rts.index("rfix")]
        procs["P0"]["ins"].insert(0, i)
        for l in procs["P0"]["labels"]: procs["P0"]["labels"][l] += 1
    libs = 0                                  # the parts of brunlib
    for p in procs.values():
        for i in p["ins"]:
            if i.m == "rtl": k = PART[list(NATIVE.values())[i.a[0] - LIB1]]; libs |= 1 | 1 << k | (k == 5) << 4
    deep, recursive = depth(procs, "P0")
    # BASIC's stack: 1K for expressions and GOSUBs, and more for calls; QBasic's has 2K
    syms["~stk"] = stack = (3072 if recursive else 1024) + deep & 0xFFFE
    used = set(pointed)
    for p in procs.values(): shorten(p)
    for p in procs.values():
        ins = p["ins"]; into = set(p["labels"].values())
        for k, x in enumerate(ins):
            for v in x.forms[0][1]:
                if isinstance(v, tuple): v = v[0]; used.add(v)
                elif v in consts:
                    j = k + 1
                    while j < len(ins) and ins[j].forms[0][0] in PUSH: j += 1
                    if (not C and x.forms[0][0] == "conw" and v in p["own"] and len(consts[v]) < 256 and j < len(ins)
                            and not any(q in into for q in range(k + 1, j + 1))
                            and (ins[j].forms[0][0] == "mov" or ins[j].forms[0] in USERS)):
                        x.forms = [("lac", [bytes(consts[v])])]
                    else: used.add(v)
    merged = {}
    if C:
        consts = dict(sorted(consts.items(), key=lambda x: int(x[0][1:]))); bss.sort(key=lambda x: int(x[0][1:]))
    for g in consts:
        if g not in used: continue
        k = bytes(consts[g])
        if not MERGE or g in points or k not in merged: merged[k] = DATA0 + len(data); data += k
        syms[g] = merged[k]
    for q in descr: descr[q] = len(data); syms["~" + q] = DATA0 + len(data); data += bytes(3)
    top = DATA0 + len(data)
    for g, size in bss: syms[g] = top; top += int(size)
    if top > 0xE000: sys.exit(f"pasm: {top} bytes of storage do not fit")
    pieces = [q for p in procs.values() for q in cut(p, marked)]
    pages, tabs = [], []                      # what is used: from the start, and at the end
    if calls: pieces = together(pieces, calls)
    for p in pieces:
        while p.get("want", 0) > len(pages): pages.append(0); tabs.append(4 if marked else 0)
        order = sorted(range(len(pages)), key=lambda k: k != p.get("want")) if p.get("want") != len(pages) else []
        for k in order:
            if pages[k] + tabs[k] + p["size"] + p.get("tab", 0) <= PAGE: break
        else: k = len(pages); pages.append(0); tabs.append(4 if marked else 0)
        tabs[k] += p.get("tab", 0)
        p["page"], p["base"] = k, pages[k]; pages[k] += p["size"]
    def room(n):                               # n bytes in the first page that has them
        for k, used in enumerate(pages):
            if used + tabs[k] + n <= PAGE: break
        else: k = len(pages); pages.append(0); tabs.append(4 if marked else 0)
        pages[k] += n; return k, pages[k] - n
    blobs = []
    if dat:
        pieces_, where_ = chunks(dat); at = [room(len(c)) for c in pieces_]
        first = at[0]
        for c, (k, o), nx in zip(pieces_, at, at[1:] + [None]):
            if nx: c[-3:] = bytes([nx[0]]) + nx[1].to_bytes(2, "big")
            blobs.append((k, o, c))
        datat[""] = 0                           # RESTORE alone
        for l, k in datat.items(): syms["~dp:" + l] = at[where_[k][0]][0]; syms["~do:" + l] = at[where_[k][0]][1] + where_[k][1]
    else:
        for l in list(datat): syms["~dp:" + l], syms["~do:" + l] = 255, 0
        first = syms["~dp:"], syms["~do:"] = 255, 0
    if len(pages) > 255: sys.exit("pasm: too many pages")
    code, lines, where = [bytearray(PAGE) for _ in pages], [], {}
    for p in pieces:
        for l, k in p["labels"].items(): where[l] = (p["page"], p["base"] + p["at"][k])
    for l in handlers: syms["~lp:" + l], syms["~lo:" + l] = where[l]
    table = [([], [0]) for _ in pages]        # its bytes, and ERL so far
    for nm, p in procs.items(): p["page"], p["base"] = p["first"]["page"], p["first"]["base"]
    for p in sorted(pieces, key=lambda p: (p["page"], p["base"])):
        o = bytearray((p["frame"]).to_bytes(2, "big")[:p["head"]]); last = None
        stms = [i for i in p["ins"] if i.m == "stm"]; tab, erl = table[p["page"]]
        far3 = lambda w: bytes([w[0]]) + w[1].to_bytes(2, "big")
        if marked and not (stms and stms[0].off == 0):    # what comes before is no statement
            tab.append((p["base"] | 0x8000 | 0x4000 * bool(erl[0])).to_bytes(2, "big") + b"\xff\0\0" + bytes(2 * bool(erl[0]))); erl[0] = 0
        for k, i in enumerate(stms):
            frm, on, e = i.a; e = erl[0] if on == "none" else e
            if not on and k == len(stms) - 1: on = p.get("on") or (p["page"], p["base"] + i.off)
            tab.append((p["base"] + i.off | 0x8000 * bool(on) | 0x4000 * (e != erl[0]) | 0x2000 * bool(frm)).to_bytes(2, "big")
                       + (b"\xff\0\0" if on == "none" else far3(on if isinstance(on, tuple) else where[on]) if on else b"") + (e.to_bytes(2, "big") if e != erl[0] else b"")
                       + (far3(where[frm]) if frm else b"")); erl[0] = e
        if C and p["src"] not in (0, lastsrc):
            lastsrc = p["src"]; lines.append((p["page"], p["base"], 0x8000 | lastsrc))
        for i in p["ins"]:
            if i.m == "stm": continue
            if i.line != last and i.m != "far": lines.append((p["page"], p["base"] + i.off, i.line)); last = i.line
            nm, a = i.forms[i.k]; code_, t = OP[nm]
            if len(a) != len(t): die(i.n, f"{nm} takes {len(t)} operands")
            o.append(code_)
            for v, k in zip(a, t):
                if k == "p":
                    pg, of = (procs[v]["page"], procs[v]["base"]) if v[0] == "P" else where[v]
                    o += bytes([pg]) + of.to_bytes(2, "big"); continue
                if k == "s": o += bytes([len(v)]) + v; continue
                if k == "z": o.append(0); k = "R"
                if k in "rR": v = p["at"][target(p, v)] - len(o)
                elif nm == "sets": v = p["frame"] + 2 * v
                elif isinstance(v, tuple):
                    if v[0] == "~real": v = int.from_bytes(data[30 + 2 * v[1]:][:2], "big")
                    else: v = syms[v[0]] + v[1]
                elif isinstance(v, str): v = syms[v]
                if not -32768 <= v <= 65535: die(i.n, "operand too large")
                if SIZE[k] == 1 and not (u(v) if k == "u" else b(v)): die(i.n, f"{nm}: operand {v} too large")
                o += (v & (0xFFFF if SIZE[k] == 2 else 0xFF)).to_bytes(SIZE[k], "big")
        assert len(o) == p["size"]
        code[p["page"]][p["base"]:p["base"] + len(o)] = o
    if marked:
        for k, (tab, _) in enumerate(table):
            tab = b"".join(tab) + b"\xff\xff"; at = PAGE - 2 - len(tab); assert pages[k] <= at
            code[k][at:] = tab + at.to_bytes(2, "big"); pages[k] = PAGE
    for k, at, b2 in blobs: code[k][at:at + len(b2)] = b2
    for q, at in descr.items():
        data[at:at + 3] = bytes([procs[q]["page"]]) + procs[q]["base"].to_bytes(2, "big")
    for g in points:
        if g not in syms: continue
        for o, v in points[g]:
            v = syms[v[0]] + v[1] if isinstance(v, tuple) else syms[v]; at = syms[g] - DATA0 + o
            data[at:at + 2] = (v & 65535).to_bytes(2, "big")
    body = b"".join(bytes(c) for c in code[:-1]) + bytes(code[-1][:pages[-1]])
    m = procs["P0"]
    head = (b"bcP3" if BASIC else b"ccP5" if C else b"p7P3") + b"".join(v.to_bytes(k, "big") for v, k in (
        (DATA0, 2), (len(data), 2), (top, 2), (len(pages) | 128 * flt, 1), (m["page"], 1), (m["base"], 2),
        (HLEN + len(data) + len(body), 4), (len(lines), 2), (min(top + (1024 + stack if BASIC else 3072 if C else 2048 + deep), 65535), 2)))
    if BASIC: head += bytes([libs, first[0]]) + first[1].to_bytes(2, "big")
    if BASIC: head = head[:21] + bytes([0xA0 - 0x20 * ((libs >> 1 & 1) + (libs >> 4 & 1))]) + head[22:]      # see bdefs.asm
    assert len(head) == HLEN
    open(out, "wb").write(head + data + body + b"".join(
        bytes([a]) + b_.to_bytes(2, "big") + c.to_bytes(2, "big") for a, b_, c in lines) + ERRORS
        + b"".join(x[:80].encode() + b" \0\r" for x in SRCS[1:]))
    if listing:
        for p in procs.values():
            print(f"{p['page']}:{p['base']:04X} {sum(q['size'] for q in pieces if q['name'] is p['name']):5} bytes, frame {p['frame']:5}  {p['name']}")
        print(f"{sum(pages)} bytes of P-code in {len(pages)} pages, {len(data)} of data, {top - DATA0 - len(data)} of storage")

def tables(out):
    with open(out, "w") as f:
        f.write("* made by pasm.py from pcode.txt\nOPS     equ     %d\n" % len(ops))
        if BASIC: f.write("RLINE   equ     %d\n" % (2 * (LIB1 + len(NATIVE))))
        if "setd" in OP: f.write("X.setd  equ     %d\n" % OP["setd"][0])
        f.write("optab   equ     *\n" + "".join(f"        fdb     o_{n}-optab\n" for n, _ in ops))
        f.write("rttab   equ     *\n" + "".join(f"        fdb     r_{n}-rttab\n" for n in rts))
    if C:
        with open(f"{os.path.dirname(out)}/codes.h", "w") as f:      # for c2 and c3
            f.write("/* made by pasm.py from engine/pcode.txt and errors.txt. E: the instructions, L: those of the\n * second table, R: the engine's routines and their arguments' size, X: the errors */\n")
            f.write("".join(f'E({n}, "{"".join(a)}")\n' for n, a in ops) + "".join(f"L({n})\n" for n in lops) + "".join(f'R("{n}", {RTSIZE[n]})\n' for n in rts))
            f.write("".join(f'X({n}, "{t}")\n' for n, t in enumerate(ERRORS.decode().split("\r")[:-1])))
        dops = lops[lops.index("dadd"):lops.index("d2f") + 1]        # in crunlib
        with open(f"{os.path.dirname(out)}/lops.inc", "w") as f: f.write("".join(f"        lbra    l_{n}\n" for n in lops[:43]))
        with open(f"{os.path.dirname(out)}/lops2.inc", "w") as f: f.write("".join(f"        lbra    {'o_dop' if n in dops else 'l_' + n}\n" for k, n in enumerate(lops) if k > 42))
        with open(f"{os.path.dirname(out)}/dops.inc", "w") as f: f.write("".join(f"        lbra    d_{n}\n" for n in dops))
        with open(f"{os.path.dirname(out)}/dfirst.inc", "w") as f: f.write(f"DFIRST  equ     {3 * lops.index('dadd')}\n")
        assert 43 <= lops.index("dadd") and len(lops) <= 85
    if BASIC:                                  # what far.asm must know
        with open(f"{os.path.dirname(out)}/numbers.inc", "w") as f: f.write("RLINE   equ     %d\n" % (2 * (LIB1 + len(NATIVE))) + "".join(f"N.{n:7} equ     {native(n)}\n" for n in ("adim", "adst", "aixl", "aixnl", "apin")))
    for k in mods if BASIC else ():            # and those of the native parts
        with open(f"{os.path.dirname(out)}/{k}.inc", "w") as f: f.write("MAXERR  equ     %d\n" % (ERRORS.count(b"\r") - 1) + "".join(f"        fdb     r_{n}\n" for n in mods[k]))

# the assembler in Pascal: which operands are static storage (g: an id, h: an id
# and an offset), and what a mnemonic of p7's is called while it is worked on
STATIC = dict(ldg="g", stg="g", addg="g", subg="g", mvg="gg", sig="gw", incg="gw", teg="g", nxtug="gwR", nxtdg="gwR",
              ixg1="wwh", ixg2="wwh", ldag="h", adpw="h")
WORDS = "con adi adp ldl stl lal idx jmp jf jfk jtk caseq nxtul nxtdl ret retf retr".split()
MADE = ("jeq jne jlt jle jgt jge jieq jine jilt jile jigt jige addl subl addg subg sil sig mvl mvg incl incg adx adl "
        "ixg1 ixg2 ldag stic tel teg rtr far lac c0 c1 conb ldi sti idx1 idx2 idxn").split()

def pascal(out):
    names = [n for n, _ in ops]; q = lambda t, n: "'" + t.ljust(n) + "'"
    with open(out + ".const", "w") as f:
        f.write("   { made by pasm.py from engine/pcode.txt }\n")
        for i, n in enumerate(names): f.write(f"   x{n if n != 'or' else 'orr'} = {i};\n")
        for n in ("done", "halt", "rfix", "wrs", "scmp"): f.write(f"   r{n} = {rts.index(n)};\n")
        f.write(f"   nops = {len(ops)};\n   reallen = {os.path.getsize(HERE + '/../build/reals')};\n")
    with open(out, "w") as f:
        f.write("{ made by pasm.py from engine/pcode.txt }\nprocedure optable;\nbegin\n")
        for i, (n, a) in enumerate(ops): f.write(f"   spec[{i}] := {q(STATIC.get(n, ''.join(a)), 4)};\n")
        f.write("end;\n\nprocedure mnemonics;\nbegin\n")
        for i, n in enumerate(names):
            if n in MADE or n[-1] == "w" and n[:-1] in WORDS: continue
            f.write(f"   mnem({q(n, 8)}, kop, x{n + 'w' if n in WORDS else 'orr' if n == 'or' else n});\n")
        for n in ("con", "adi", "adp", "idx", "caseq", "nxtul", "nxtdl"): 
            if n not in names: f.write(f"   mnem({q(n, 8)}, kop, x{n}w);\n")
        f.write("   mnem('lag     ', kop, xlag);\n   mnem('lap     ', kop, xlap)\nend;\n\nprocedure routines;\nbegin\n")
        for i, n in enumerate(rts): f.write(f"   mnem({q(n, 8)}, krt, {i});\n")
        for i, n in enumerate(rrs): f.write(f"   mnem({q(n, 8)}, krr, {i});\n")
        f.write(";\n".join(f"   mnem({q(n, 8)}, kmath, {LIB0 + 1 + i})" for i, n in enumerate(MATH)))
        f.write("\nend;\n\nprocedure errortexts;\nbegin\n")
        f.write(";\n".join(f"   txt := {q(e, 40)};\n   wtext" for e in ERRORS.decode().split("\r")[:-1]) + "\nend;\n\n")

# BASIC's P-code between bc and bcasm: a byte for each instruction, the engine's number or
# one of these, then its operands, 2 bytes each (rt's: 1), in the order of pcode.txt.
YCODES = dict(line="w", next="", label="L", proc="wt", endp="w", bss="Gw", dat="t", rest0="", rest="L", mark="L",
              stm="", stml="LL", stmn="", erl="u", onerr="L", conf="t", conl="t", cond="t", conds="t", confi="w", condi="w",
              lits="t", con8="1", lag="G", adpg="G", off="w", rt="1", rtl="1", end="")
Y0 = 128
BSTATIC = dict(STATIC, ldsg="g", stsg="g", nxti="ggR", nxtf="gggR", pastf="ggg")
def tablesum():
    """bc's first byte: is that the bcasm with the same table?"""
    h = 0
    for n in [n + "".join(a) for n, a in ops] + rts + list(NATIVE) + list(YCODES): 
        for c in n: h = (h * 31 + ord(c)) % 251
    return h

def codetable():
    """the constants for bc and bcasm"""
    t = "   { made by pasm.py from pcode.txt }\n   codes = %d;\n" % tablesum()
    t += "".join(f"   x{n if n != 'or' else 'orr'} = {i};\n" for i, (n, _) in enumerate(ops))
    t += "".join(f"   y{n} = {Y0 + i};\n" for i, n in enumerate(YCODES))
    t += "".join(f"   r{n} = {i};\n" for i, n in enumerate(rts))
    return t + "".join(f"   r{n} = {256 + native(n)};\n" for n in NATIVE if n not in rts)

def decode(p, q):
    """what bc wrote, as text: the lines that main() reads"""
    out = [" proc P0,program"]; ynames = list(YCODES); natives = {native(n): n for n in NATIVE}
    for f in (q, p):
        b = open(f, "rb").read(); at = 0; line = 0; off = 0
        if f == p:
            if not b: return out
            if b[0] != tablesum(): sys.exit("pasm: another version of bc wrote this")
            at = 1
        def u16(): nonlocal at; at += 2; return b[at - 2] << 8 | b[at - 1]
        def word(): v = u16(); return v - 65536 if v > 32767 else v
        def text(): nonlocal at; n = b[at]; at += n + 1; return b[at - n:at]
        def G(): nonlocal off; k, off = off, 0; g = u16(); return f"G{g}+{k}" if k else f"G{g}"
        while at < len(b):
            c = b[at]; at += 1
            if c < Y0:
                n, _ = ops[c]; m = n[:-1] if n[-1] == "w" and n[:-1] in WORDS else n; a = []
                spec = "w" if m == "adp" else BSTATIC.get(n, "".join(ops[c][1]))
                for k in spec: a.append(G() if k == "g" else f"L{u16()}" if k in "rR" else f"P{u16()}" if k == "p" else str(word()))
                out.append(f" {m} " + ",".join(a) if a else f" {m}"); continue
            m = ynames[c - Y0]; nums = lambda t: ",".join(str(x) for x in t)
            if m == "line": line = u16(); out.append(f" line {line}")
            elif m == "next": line += 1; out.append(f" line {line}")
            elif m in ("label", "mark"): out.append(("L%d:" if m == "label" else "M%d:") % u16())
            elif m == "proc":
                n = u16(); t = text().decode("latin1")
                if n: out.append(f" proc P{n},{t}.{n}")
            elif m == "endp": out.append(f" endp {u16()}")
            elif m == "bss": g = u16(); out.append(f" bss G{g},{u16()}")
            elif m in ("dat", "lits"): out.append(f" {m} {nums(text())}")
            elif m == "rest0": out.append(" restore")
            elif m == "rest": out.append(f" restore L{u16()}")
            elif m == "stml": a = u16(); out.append(f" stm L{a},L{u16()}")
            elif m == "stmn": out.append(" stm none")
            elif m == "erl": out.append(f" erl {u16()}")
            elif m == "onerr": out.append(f" onerr L{u16()}")
            elif m in ("conf", "conl", "cond", "conds"): out.append(f" {m} {text().decode()}")
            elif m in ("confi", "condi"): out.append(f" {m[:-1]} {word()}")
            elif m == "con8": out.append(f" con {b[at]}"); at += 1
            elif m == "lag": out.append(f" lag {G()}")
            elif m == "adpg": out.append(f" adp {G()}")
            elif m == "off": off = word()
            elif m == "rt": out.append(f" rt {rts[b[at]]}"); at += 1
            elif m == "rtl": out.append(f" rt {natives[b[at]]}"); at += 1
            elif m == "end": out += ["* bc: 0 errors"] * (f == p)
            else: out.append(f" {m}")
    return out

def bcasm(out):
    """the tables for bcasm, BASIC's assembler in Pascal"""
    q = lambda t, n: "'" + t.ljust(n) + "'"
    part = lambda k: LIB1 + min(i for i, m in enumerate(NATIVE.values()) if PART[m] >= k)
    with open(out + ".const", "w") as f:
        f.write(codetable())
        for i, n in enumerate(("jfkw", "jtkw", "not", "lax", "adx")): f.write(f"   x{n} = {200 + i};              {{ Pascal's }}\n")
        f.write(f"   natrest = {native('rest')};\n   natonerr = {native('onerr')};\n")
        f.write(f"   indbls = {part(1)};\n   infiles = {part(2)};\n   inextra = {part(3)};\n   ingraph = {part(4)};\n   ingraph2 = {part(5)};\n   inmusic = {part(6)};\n   nops = {len(ops)};\n")
    with open(out, "w") as f:
        f.write("{ made by pasm.py from pcode.txt }\nprocedure optable;\nbegin\n")
        for i, (n, a) in enumerate(ops): f.write(f"   spec[{i}] := {q(BSTATIC.get(n, ''.join(a)), 4)};\n")
        f.write("end;\n\nprocedure errortexts;\nbegin\n")
        for e, g in itertools.groupby(ERRORS.decode().split("\r")[:-1]): f.write(f"   txt := {q(e, 44)};\n   wtext({len(list(g))});\n")
        f.write("end;\n\n")

a = sys.argv[1:]
if len(a) == 2 and a[0] == "--inc": tables(a[1])
elif len(a) == 2 and a[0] == "--lib": (brunlib if BASIC else mathlib)(a[1])
elif len(a) == 2 and a[0] == "--lib9" and BASIC: brunlib9(a[1])
elif len(a) == 2 and a[0] == "--codes": open(a[1], "w").write(codetable())
elif len(a) == 3 and a[0] == "--text": print("\n".join(decode(a[1], a[2])))
elif len(a) == 2 and a[0] == "--pas": (bcasm if BASIC else pascal)(a[1])
else:
    l, calls = a[:1] == ["-l"], None
    a = a[l:]
    if a[:1] == ["-c"]: calls, a = a[1], a[2:]
    if len(a) < 2 or (not C and len(a) != 2 + BASIC): sys.exit(__doc__)
    main(a[:2] if BASIC else a[:-1] if C else a[0], a[-1], l, calls)

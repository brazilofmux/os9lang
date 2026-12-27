#!/usr/bin/env python3
"""tocrun.py prog.p prog.o2 [name.pas]: p7's P-code as what C's assembler ../c/build/c2 (or c2n: native code) reads, to run on crun with
the runtime in lib/rt. To try that runtime with all tests (RUN=crun tools/test.sh) until p7 writes this itself: see ../docs/one-runner.md"""
import os, re, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = re.sub(r"/\*.*?\*/", "", open(HERE + "/../../c/src/ops.h").read(), flags=re.S)
OPS = re.findall(r"O\((\w+), (\d+)\)", src); CODE = {n: i + 1 for i, (n, _) in enumerate(OPS)}; KIND = {n: int(k) for n, k in OPS}
# the runtime: how many bytes its arguments take, and its result: i an integer or address, r a real
RT = {n: (int(b), r) for n, b, r in (x.split(":") for x in """init:4: done:0: wri:6: wrc:6: wrb:6: wrs:8: wln:2: page:2: new:2:i disp:2: szero:2: sadd:4:
    srng:6: sunn:6: sdif:6: sint:6: seq:4:i sle:4:i in:4:i scmp:6:i schk:6: newz:2:i dspf:4: fbuf:2:i rdi:2:i rdc:2:i rdln:2: reset:6: rwrt:6: get:2: put:2: eof:2:i
    eoln:2:i finit:4: fcls:4: fbind:4: fname:6: pack:10: movv:6: halt:2: err:2: mod:4:i conf:4: unconf:2: cidx:6:i goto:4: wrr:14: rdr:2:r rabs:8:r rsqr:8:r sqrt:8:r ln:8:r exp:8:r
    sin:8:r cos:8:r atan:8:r trunc:8:i round:8:i""".split())}
SAME = {"con", "lag", "ldg", "stg", "line", "jmp", "jf", "jt", "eq", "ne", "lt", "le", "gt", "ge", "div", "ldi", "mov", "drop", "not", "and", "or", "addp"}
REAL = {"radd": "dadd", "rsub": "dsub", "rmul": "dmul", "rdiv": "ddiv", "rcmp": "dcmp", "rneg": "dneg"}

FLOATS = {"dadd", "dsub", "dmul", "ddiv", "l2d", "dcmp", "dneg"}      # (they are in crunlib, which has to be there then)
USEREAL = {"p7_" + x for x in "wrr rdr rabs rsqr sqrt ln exp sin cos atan trunc round".split()}

def die(s): sys.exit("tocrun: " + s)
L = []
for l in open(sys.argv[1]):
    l = l.rstrip()
    if l[:2] in ("*a", "*i", "*r"): L.append((l[:2], l.split()[1:]))
    elif l[:1] == "L": L.append(("label", [l[:-1]]))
    elif l[:1] == " ":
        w = l.split(None, 1); L.append((w[0], [x.strip() for x in w[1].split(",")] if len(w) > 1 else []))
# each procedure: does it need the frame around it (link: as one more argument), how large its arguments are, what it returns
class P: pass
procs = {}; cur = None
for m, a in L:
    if m == "proc": cur = procs[a[0]] = P(); cur.link = False; cur.n = 0; cur.res = ""; cur.calls = []; cur.confs = 0; cur.targets = []; cur.code = []
    if cur is None: continue
    cur.code.append((m, a))
    if m in ("ldx", "stx", "lax", "goto"): cur.link = True
    if m in ("ret", "retf", "retr"): cur.n = int(a[0]) if a else 0; cur.res = {"ret": "", "retf": "i", "retr": "r"}[m]
    if m == "callx": cur.calls.append(a[1])
    if m == "conf": cur.confs += 1
    if m == "endp": cur.size = int(a[0]); cur = None
for m, a in L:
    if m == "lap": procs[a[0]].link = True
again = True
while again:
    again = False
    for p in procs.values():
        if not p.link and any(procs[c].link for c in p.calls): p.link = again = True
if any(m in ("ldx", "stx", "lax") and int(a[1]) > 6 for m, a in L):         # arguments of a procedure further out: all have it, then
    for p in procs.values(): p.link = True
procs["P0"].link = False
where = {a[0]: p for p in procs.values() for m, a in p.code if m == "label"}
for p in procs.values():
    for m, a in p.code:
        if m == "goto" and a[1] not in where[a[1]].targets: where[a[1]].targets.append(a[1])

out = []; labels = 0
def e(m, *a): out.append((m, list(a)))
def new():
    global labels
    labels += 1; return "X%d" % labels
def data(m, a): e("byte", *struct.pack(">d", float(a[0]))) if m == "real" else e(m, *a)
def call(n):
    b, r = RT[n]; e("call", "p7_" + n, b + (256 if r == "i" else 0))
    if r == "r": e("dres")
def adi(n):
    if int(n): e("adi", int(n))

def procedure(name, p):
    T, U, R, R2 = -p.size - 2, -p.size - 4, -p.size - 12, -p.size - 20; buf = -p.size - 28; most = 0
    def temp(x):
        nonlocal most
        most = max(most, -x - p.size); return x
    off = lambda k: int(k) if int(k) < 7 else int(k) - 1 + 2 * p.link
    def frame(u):                               # the address of the frame u further out
        e("ldl", 6)
        for _ in range(int(u) - 1): e("adi", 6); e("ldi")
    outer = lambda o: int(o) if int(o) < 7 else int(o) + 1      # (an argument there)
    def aside(x): e("lal", temp(x)); e("dsa")
    def back(x): e("lal", x); e("dld")
    drops = {}                                  # labels before a drop: caseq drops by itself
    for (m, a), (m2, _) in zip(p.code, p.code[1:]):
        if m == "label" and m2 == "drop": drops[a[0]] = new()
    after = None; first = True; prev = ("", [])
    def begin():
        if p.targets:
            e("lal", temp(buf)); e("call", "setjmp", 2 + 256)
            for k, t in enumerate(p.targets): e("caseq", k + 1, t)
            e("drop")
    def end():
        if p.confs: e("con", p.confs); call("unconf")
    for i, (m, a) in enumerate(p.code):
        if after and m == "drop": e("drop"); e("label", after); after = None; prev = (m, a); continue
        after = None
        if m in ("data", "byte", "real"): continue              # (before the procedure)
        if m == "proc":
            for m2, a2 in p.code: m2 in ("data", "byte", "real") and data(m2, a2)
            flt = len(out)
            e("proc", a[0], "main" if a[0] == "P0" else a[1])
            if a[0] != "P0": begin(); first = False
        elif m == "endp":
            if name == "P0": e("con", 0); e("retf")
            if any(o[0] in FLOATS or o[1][:1] and o[1][0] in USEREAL for o in out[flt:]): e("flt")
            e("endp", p.size + most)
        elif m == "label": e("label", a[0]); after = drops.get(a[0])
        elif m in ("ldl", "stl", "lal"): e(m, off(a[0]))
        elif m == "ldx": frame(a[0]); adi(outer(a[1])); e("ldi")
        elif m == "lax": frame(a[0]); adi(outer(a[1]))
        elif m == "stx": frame(a[0]); adi(outer(a[1])); e("sai")
        elif m in ("call", "callx"):
            u, t = (0, a[0]) if m == "call" else (int(a[0]), a[1]); q = procs[t]
            if q.link: e("lal", 0) if u == 0 else frame(u)
            e("call", t, q.n + 2 * q.link + 256 * (q.res == "i"))
            if q.res == "r": e("dres")
        elif m == "*a": args = int(a[0])
        elif m in ("*i", "*r"): pass
        elif m == "calli": res = p.code[i + 1][0]; e("stl", temp(T)); e("stl", temp(U)); e("ldl", T); e("ldl", U); e("calli", args + 2 + 256 * (res == "*i")); res == "*r" and e("dres")
        elif m == "ret": end(); e("ret")
        elif m == "retf": end(); e("ldl", -8); e("retf")
        elif m == "retr": end(); back(-8); e("dst"); e("ret")
        elif m in ("forup", "fordn"):
            e("stl", temp(T)); e("stl", temp(U)); e("ldl", U); e("ldl", T); e("le" if m == "forup" else "ge"); e("jf", a[0])
            if p.code[i + 1][0] == "chk2":
                lo, hi = map(int, p.code[i + 1][1])
                for x in U, T: e("ldl", x); e("rng", lo, hi - lo + 1); e("drop")
            e("ldl", U); e("ldl", T)
        elif m == "chk2": pass
        elif m[:3] == "nxt":
            v = m[4]; x = new(); s = 1 if m[3] == "u" else -1; near = v == "g" or -129 < int(a[0]) < 128
            e("ld" + v, a[0]); e("ldl", a[1]); e("ne"); e("jf", x); e("inc" + v, a[0], s) if near else (e("ldl", a[0]), e("adi", s), e("stl", a[0])); e("jmp", a[2]); e("label", x)
        elif m == "idx":
            lo, hi, n = map(int, a); e("rng", lo, min(hi - lo + 1, 65535))
            if n == 2: e("lsl1")
            elif n != 1: e("con", n); e("mul")
        elif m == "chk": lo, hi = map(int, a); e("rng", lo, hi - lo + 1); adi(lo)
        elif m in ("eq", "ne", "lt", "le", "gt", "ge") and p.code[i + 1][0] not in ("jf", "jt"):    # C has them only before a jump
            x = new(); y = new(); e(m); e("jf", x); e("con", 1); e("jmp", y); e("label", x); e("con", 0); e("label", y)
        elif m == "cidx": call("cidx")
        elif m == "nil": x = new(); e("dup"); e("jt", x); e("con", 4); call("err"); e("label", x)
        elif m == "swp": e("stl", temp(T)); e("stl", temp(U)); e("ldl", T); e("ldl", U)
        elif m == "pick":
            k = int(a[0])
            for j in range(k): e("stl", temp(R - 2 * j))
            e("dup")
            if k:
                e("stl", temp(T))
                for j in reversed(range(k)): e("ldl", R - 2 * j)
                e("ldl", T)
        elif m == "adu": e("stl", temp(T)); adi(a[0]); e("ldl", T)
        elif m == "sto":
            if int(a[0]): e("stl", temp(T)); adi(a[0]); e("ldl", T)
            e("sti")
        elif m == "ldo": adi(a[0]); e("ldi")
        elif m == "ldib": e("ldu")
        elif m == "stib": e("stc")
        elif m == "ldir": adi(a[0]); e("dld")
        elif m == "stir": e("dsa")
        elif m == "stor":
            if int(a[0]): aside(R); adi(a[0]); back(R)
            e("dsti")
        elif m in ("jfk", "jtk"): e("dup"); e(m[:2], a[0]); e("drop")
        elif m in ("add", "sub", "mul", "neg"): e(m + "v")
        elif m == "mulu": e("mul")
        elif m == "adi": e("con", a[0]); e("addv")
        elif m == "adp": e("adp", a[0]) if a[0][0] == "G" else adi(a[0])
        elif m == "odd": e("con", 1); e("and")
        elif m == "sqr": e("dup"); e("mulv")
        elif m == "abs": x = new(); e("dup"); e("con", 0); e("lt"); e("jf", x); e("negv"); e("label", x)
        elif m == "mod":
            k = int(prev[1][0]) if prev[0] == "con" else 0
            if k > 0 and k & k - 1 == 0: out.pop(); e("con", k - 1); e("and")
            else: call("mod")
        elif m == "caseq":
            if a[1] in drops: e("caseq", a[0], drops[a[1]])
            else: e("dup"); e("con", a[0]); e("eq"); e("jt", a[1])
        elif m == "err":
            if a[0] != "1": die("err")
            e("con", 48); call("err")
        elif m == "goto":
            t = where[a[1]]; e("con", t.targets.index(a[1]) + 1); frame(a[0]); adi(-t.size - 28); call("goto")
        elif m in ("sets", "setd", "lsp"): pass
        elif m == "conf": e("lal", off(a[0])); call("conf")
        elif m == "rt":
            n = a[0]
            if n in REAL: e(REAL[n])
            elif n == "flt": e("i2l"); e("l2d")
            elif n == "flt2": aside(R); e("i2l"); e("l2d"); back(R)
            elif n in ("lnok", "expok"): pass         # ln and exp look themselves
            elif n == "rswp": aside(R); aside(R2); back(R); back(R2)
            elif n in RT:
                call(n)
                if n == "init": begin()
            else: die("rt " + n)
        elif m == "lap": e("lap", a[0])
        elif m in SAME: e(m, *a)
        else: die("what is " + m)
        prev = (m, a)

inside = False
for m, a in L:
    if m == "proc": inside = True; procedure(a[0], procs[a[0]])
    elif m == "endp": inside = False
    elif not inside: data(m, a)

# as bytes
w2 = lambda v: (int(v) & 65535).to_bytes(2, "big"); num = {}; lab = {}
N = lambda s: w2(num.setdefault(s, len(num) + 1))
LA = lambda s: w2(lab.setdefault(s, len(lab) + 1))
def var(s): m = re.match(r"(G\w+)\+?(-?\d+)?$", s); return N(m[1]) + w2(m[2] or 0)
b = bytearray(b"ccP1\0\0\0\0"); names = bytearray(); data = False
FILE = (sys.argv[3] if len(sys.argv) > 3 else "prog.pas").encode() + b"\0"
for m, a in out:
    if data and m not in ("byte", "word"): b.append(CODE["end"]); data = False
    if m == "bss": names.append(CODE[m]); names += N(a[0]) + w2(a[1]); continue
    b.append(CODE[m])
    if m == "proc": b += N(a[0]) + a[1].encode() + b"\0"
    elif m == "data": b += N(a[0]); data = True
    elif m == "byte":
        a = [int(x) & 255 for x in a]; b.append(len(a)); b += bytes(a)
    else:
        k = KIND[m]
        if k == 1: b += w2(a[0])
        elif k == 2: b += var(a[0])
        elif k == 3: b += var(a[0]) + w2(a[1])
        elif k == 4: b += LA(a[0])
        elif k == 5: b += w2(a[0]) + LA(a[1])
        elif k == 6: b += N(a[0]) + w2(a[1])
        elif k == 7: b += N(a[0])
        elif k == 8: b += w2(a[0]) + w2(a[1])
        elif k: die(m)
if data: b.append(CODE["end"])
b.append(CODE["end"]); b[4:8] = len(b).to_bytes(4, "big")
names.append(CODE["pub"]); names += b"P" + N("P0") + b"main\0"
for s in list(num):
    if not re.match(r"[GP]\d+$", s): names.append(CODE["ext"]); names += b"P" + N(s) + s.encode() + b"\0"
open(sys.argv[2], "wb").write(b + w2(len(num)) + FILE + names + bytes([CODE["end"]]))

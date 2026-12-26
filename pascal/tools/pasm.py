#!/usr/bin/env python3
"""pasm.py [-l] IN OUT      assemble p7's P-code text into a program for prun
   pasm.py --inc FILE       write the engine's jump tables, for lwasm

A function of lib/math.pas goes in when the program uses it (sin is rtsin
there), with those it calls; a call of its scale or expo is the engine's own.
It picks each instruction's shortest form, packs the routines into 7.5K pages
and gives static storage its addresses. A routine too big for a page is cut
into pieces, where the fewest branches cross; a "far" goes on in the next, and
a branch to another piece goes by way of a far in its own. A string constant
that the next instructions use up goes in the code, not in the data. The file:
   0  "p7P1"            4  where the data goes    6  its length
   8  the end of the storage after it            10  pages
  11  the program's page and offset (3 bytes)    14  the line table's place in
  the file (4 bytes)   18  its entries           20  the data, the pages, the
  line table: page, offset, line (1, 2, 2 bytes); the run-time errors, a line each"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
DATA0, PAGE = 0x500, 7680      # a page must fit at $E000, below $FE00

ops, rts, cur = [], [], None
for l in open(HERE + "/../engine/pcode.txt"):
    f = l.split("#")[0].split()
    if not f: continue
    if f[0] == "%rt": cur = rts
    elif cur is rts: rts.append(f[0])
    else: ops.append((f[0], f[1:]))
OP = {n: (2 * i, a) for i, (n, a) in enumerate(ops)}
SIZE = dict(b=1, u=1, w=2, r=1, R=2, p=3)
def isize(form):
    """bytes in an instruction"""
    return 1 + sum(1 + len(v) if k == "s" else SIZE[k] for v, k in zip(form[1], OP[form[0]][1]))
assert len(ops) <= 128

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

# what may come between a string's address and its use, and the uses
PUSH = ("c0", "c1", "conb", "conw", "lal", "lalw", "ldl", "ldlw", "ldg")
USERS = [("rt", [rts.index(n)]) for n in ("wrs", "scmp")]

def die(n, msg): sys.exit(f"pasm: line {n}: {msg}")

def b(v): return -128 <= v <= 127
def u(v): return 0 <= v <= 255

# mnemonic -> its forms, the shortest first: (instruction, may it be used, operands)
def forms(m, a):
    v = a[0] if a and isinstance(a[0], int) else None
    if m == "con":
        if v in (0, 1): return [("c%d" % v, [])]
        return [("conb", a)] if u(v) else [("conw", a)]
    if m in ("lag", "lap"): return [("conw", a)]
    if m in ("ldl", "stl", "lal", "adi"): return [(m if b(v) else m + "w", a)]
    if m == "adp": return [(m if u(v) else m + "w", a)]
    if m == "ldo": return [("ldi", [])] if v == 0 else [("ldo", a)]
    if m == "sto": return [("sti", [])] if v == 0 else [("sto", a)]
    if m == "idx":
        lo, hi, n = a; c = hi - lo + 1
        if c > 65535: c = 65535
        if u(c) and n in (1, 2): return [("idx%d" % n, [lo, c])]
        return [("idxn", [lo, c, n])] if u(c) and u(n) else [("idxw", [lo, c, n])]
    if m in ("jmp", "jf", "jfk", "jtk"): return [(m, a), (m + "w", a)]
    if m == "caseq": return ([(m, a)] if b(v) else []) + [(m + "w", a)]
    if m in ("nxtul", "nxtdl"): return ([(m, a)] if b(v) and b(a[1]) else []) + [(m + "w", a)]
    if m in ("ret", "retf", "retr"): return [(m if u(v) else m + "w", a)]
    return [(m, a)]

class Ins:
    __slots__ = "n line forms k off size".split()

class Lib:
    """build/math.p: its routines, each with its lines, and its data"""
    def __init__(self):
        self.procs, self.data, self.names, cur = {}, {}, {}, None
        pre = lambda t: re.sub(r"\b([LGP])(\d+)\b", r"\1M\2", t)
        for l in open(HERE + "/../build/math.p"):
            l = pre(l.rstrip()); f = l.split(None, 1)
            if not f or l[0] == "*" or f[0] in ("line", "bss"): continue
            if f[0] == "proc":
                p, nm = f[1].split(","); cur = self.procs[p] = []; self.names[nm] = p
            if f[0] == "data": d = f[1]; continue
            if f[0] == "byte": self.data[d] = l; continue
            cur.append(l)
        self.used = set()
    def take(self, p):
        """routine p's lines, and those of all it needs that are not in yet"""
        if p in self.used: return []
        self.used.add(p); out, more = [], []
        for l in self.procs[p]:
            for g in re.findall(r"\bGM\d+\b", l):
                if g not in self.used: self.used.add(g); more += ["        data " + g, self.data[g]]
            m = re.match(r"\s+(call|callx \d+,)\s*(PM\d+)$", l)
            if m:
                q = m.group(2); nm = next(n for n, k in self.names.items() if k == q)
                if nm in ("scale", "expo"): l = "        rt " + nm
                else: l = "        call " + q; more += self.take(q)
            out.append(l)
        return out + more

def target(q, l): return q["labels"].get(l, q["via"].get(l))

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
                if not b(q["at"][target(q, a[-1])] - (i.off + i.size - 1)): i.k += 1; again = True
        if not again: return q

def cut(p):
    ins, at = p["ins"], p["labels"]
    def part(i, j, last):
        q = dict(name=p["name"], frame=p["frame"], head=0 if i else 2, via={}, ins=ins[i:j],
                 labels={l: k - i for l, k in at.items() if i <= k < j or last and k == j})
        def far(l, line):
            x = Ins(); x.n, x.line, x.k, x.forms = 0, line, 0, [("far", [l])]; q["ins"].append(x)
        if not last:
            l = f"{p['name']}/{j}"; at[l] = j; far(l, ins[j - 1].line)
        for x in ins[i:j]:
            l = br(x)
            if l and l not in q["labels"] and l not in q["via"]:
                q["via"][l] = len(q["ins"]); far(l, x.line)
        return layout(q)
    def br(x): return x.forms[-1][1][-1] if OP[x.forms[-1][0]][1][-1:] == ["R"] else None
    if sum(isize(i.forms[-1]) for i in ins) + 2 <= PAGE:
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
            x = ins[j]; size += isize(x.forms[-1])
            if br(x) and not i <= at[br(x)] <= j: outside.add(br(x))
            if size + 4 * len(outside) > PAGE: break
            sizes.append(size)
        else: j = len(ins)
        if j < len(ins):
            ok = [k for k in range(i + 1, j + 1) if sizes[k - i - 1] > PAGE * 3 // 4]
            if not ok: sys.exit(f"pasm: routine {p['name']} cannot be cut into pages")
            j = min(ok, key=lambda k: (cross[k], -k))
        out.append(part(i, j, j == len(ins))); i = j
    for q in out: assert q["size"] <= PAGE
    p["first"] = out[0]; return out

def main(src, out, listing):
    consts, d = {}, None
    procs, cur, syms, data, bss, line, descr = {}, None, {}, bytearray(), [], 0, {}
    text, lib = open(src).read().split("\n"), None
    for k in range(len(text)):
        m = re.match(r"\s+rt (sin|cos|exp|ln|atan)$", text[k])
        if m:
            lib = lib or Lib(); p = lib.names["rt" + m.group(1)]
            text[k] = "        call " + p; text += lib.take(p)
    def val(s, n):
        s = s.strip()
        if s[0] in "LGP" and s[1:].lstrip("M").isdigit(): return s
        try: return int(s)
        except ValueError: die(n, "bad operand " + s)
    done = False
    for n, l in enumerate(text, 1):
        l = l.rstrip()
        if l.startswith("*"): done |= l == "* p7: 0 errors"; continue
        if l.endswith(":"): cur["labels"][l[:-1]] = len(cur["ins"]); continue
        f = l.split(None, 1)
        if not f: continue
        m, rest = f[0], f[1] if len(f) > 1 else ""
        if m == "line": line = int(rest); continue
        if m == "proc":
            p, nm = rest.split(",", 1)
            cur = procs[p] = dict(name=nm, labels={}, ins=[], n=n); continue
        if m == "endp":
            cur["frame"] = int(rest); cur = None; continue
        if m == "bss": bss.append(rest.split(",")); continue
        if m == "data": d = consts[rest] = bytearray(); continue
        if m == "byte": d += bytes(int(x) for x in rest.split(",")); continue
        if cur is None: die(n, "outside a routine: " + l)
        a = [val(x, n) for x in rest.split(",")] if rest and m != "rt" else []
        if m == "rt":
            if rest not in rts: die(n, f"the engine has no routine {rest} yet")
            a = [rts.index(rest)]
        if m == "lap":
            descr[a[0]] = 0; a = ["~" + a[0]]
        i = Ins(); i.n, i.line, i.k, i.forms = n, line, 0, forms(m, a)
        for nm, _ in i.forms:
            if nm not in OP: die(n, "no such instruction: " + nm)
        cur["ins"].append(i)
    if not done: sys.exit("pasm: the compiler did not finish")
    used = set()
    for p in procs.values():
        ins = p["ins"]; into = set(p["labels"].values())
        for k, x in enumerate(ins):
            for v in x.forms[0][1]:
                if v in consts:
                    j = k + 1
                    while j < len(ins) and ins[j].forms[0][0] in PUSH: j += 1
                    if (x.forms[0][0] == "conw" and len(consts[v]) < 256 and j < len(ins)
                            and not any(q in into for q in range(k + 1, j + 1))
                            and (ins[j].forms[0][0] == "mov" or ins[j].forms[0] in USERS)):
                        x.forms = [("lac", [bytes(consts[v])])]
                    else: used.add(v)
    for g in consts:
        if g in used: syms[g] = DATA0 + len(data); data += consts[g]
    for q in descr: descr[q] = len(data); syms["~" + q] = DATA0 + len(data); data += bytes(3)
    top = DATA0 + len(data)
    for g, size in bss: syms[g] = top; top += int(size)
    if top > 0xE000: sys.exit(f"pasm: {top} bytes of storage do not fit")
    pieces = [q for p in procs.values() for q in cut(p)]
    pages = []
    for p in pieces:
        for k, used in enumerate(pages):
            if used + p["size"] <= PAGE: break
        else: k = len(pages); pages.append(0)
        p["page"], p["base"] = k, pages[k]; pages[k] += p["size"]
    if len(pages) > 255: sys.exit("pasm: too many pages")
    code, lines, where = [bytearray(PAGE) for _ in pages], [], {}
    for p in pieces:
        for l, k in p["labels"].items(): where[l] = (p["page"], p["base"] + p["at"][k])
    for nm, p in procs.items(): p["page"], p["base"] = p["first"]["page"], p["first"]["base"]
    for p in sorted(pieces, key=lambda p: (p["page"], p["base"])):
        o = bytearray((p["frame"]).to_bytes(2, "big")[:p["head"]]); last = None
        for i in p["ins"]:
            if i.line != last: lines.append((p["page"], p["base"] + i.off, i.line)); last = i.line
            nm, a = i.forms[i.k]; code_, t = OP[nm]
            if len(a) != len(t): die(i.n, f"{nm} takes {len(t)} operands")
            o.append(code_)
            for v, k in zip(a, t):
                if k == "p":
                    pg, of = (procs[v]["page"], procs[v]["base"]) if v[0] == "P" else where[v]
                    o += bytes([pg]) + of.to_bytes(2, "big"); continue
                if k == "s": o += bytes([len(v)]) + v; continue
                if k in "rR": v = p["at"][target(p, v)] - len(o)
                elif nm == "sets": v = p["frame"] + 2 * v
                elif isinstance(v, str): v = syms[v]
                if not -32768 <= v <= 65535: die(i.n, "operand too large")
                if SIZE[k] == 1 and not (u(v) if k == "u" else b(v)): die(i.n, f"{nm}: operand {v} too large")
                o += (v & (0xFFFF if SIZE[k] == 2 else 0xFF)).to_bytes(SIZE[k], "big")
        assert len(o) == p["size"]
        code[p["page"]][p["base"]:p["base"] + len(o)] = o
    for q, at in descr.items():
        data[at:at + 3] = bytes([procs[q]["page"]]) + procs[q]["base"].to_bytes(2, "big")
    body = b"".join(bytes(c) for c in code[:-1]) + bytes(code[-1][:pages[-1]])
    m = procs["P0"]
    head = b"p7P1" + b"".join(v.to_bytes(k, "big") for v, k in (
        (DATA0, 2), (len(data), 2), (top, 2), (len(pages), 1), (m["page"], 1), (m["base"], 2),
        (20 + len(data) + len(body), 4), (len(lines), 2)))
    assert len(head) == 20
    open(out, "wb").write(head + data + body + b"".join(
        bytes([a]) + b_.to_bytes(2, "big") + c.to_bytes(2, "big") for a, b_, c in lines) + ERRORS)
    if listing:
        for p in procs.values():
            print(f"{p['page']}:{p['base']:04X} {sum(q['size'] for q in pieces if q['name'] is p['name']):5} bytes, frame {p['frame']:5}  {p['name']}")
        print(f"{sum(pages)} bytes of P-code in {len(pages)} pages, {len(data)} of data, {top - DATA0 - len(data)} of storage")

def tables(out):
    with open(out, "w") as f:
        f.write("* made by pasm.py from pcode.txt\nOPS     equ     %d\n" % len(ops))
        f.write("X.setd  equ     %d\n" % OP["setd"][0])
        f.write("optab   equ     *\n" + "".join(f"        fdb     o_{n}-optab\n" for n, _ in ops))
        f.write("rttab   equ     *\n" + "".join(f"        fdb     r_{n}-rttab\n" for n in rts))

a = sys.argv[1:]
if len(a) == 2 and a[0] == "--inc": tables(a[1])
else:
    l = a[:1] == ["-l"]
    if len(a) != 2 + l: sys.exit(__doc__)
    main(a[l], a[l + 1], l)

#!/usr/bin/env python3
"""to9.py [-D NAME]... [-I folder]... [-N file] [-R names | -r names] [-v] file.asm out.asm: the same program without 6309 instructions.

The file is read with what it includes, macros and ifdefs are worked out (M6809 is defined), and each instruction that only a 6309 has
becomes some of a 6809's. W (E and F) is a word in the direct page, W9; T8 and T9 there are scratch, and J is where NEXT jumps through:
the source defines them if there is M6809. Which registers and flags are still needed after an instruction is worked out for the program as
a whole, so what is free is used. If an instruction's flags are needed and what is written here does not give them, that is an error, never
a guess: the source then needs another way, or an ifdef. What the analysis takes for granted:
  - "jmp ,x", "jmp ,y" and "jmp [NAME]" return from the routine they are in, but for the names in OUT, which leave the program
  - "jmp d,x", "jmp b,x", "jmp f,x" and "jsr" to an address go to a label that a "leax label,pcr" or "fdb label-..." names, or to a row of lbra's
  - what nothing gets to is not needed
  - "NAME jmp >0" is a routine of another part (brun's links.asm), which may use all registers. What is needed after it is written to the -N file; a part
    with "fdb NAME-lfixt" has that routine, and gives at its end what the file says
  - a comment that begins with "9:" says more: "9: out ABU" leaves the program, with these registers of use; "9: in" comes from outside, "9: go" is a jump
    to where a register says, "9: here" one of its targets, "9: gives c" what a routine must give at its end, "9: run" is where the routines
    that it adds must be, or before it
"""
import re, sys
args = sys.argv[1:]; defs = {"M6809"}; verbose = False; folders = []; needs = None
only = none = None                                # -R, -r: the routines that a table of "fdb r_...", or g_, has, or has not: 0 is in their places
while args and args[0][0] == "-":
    if args[0] == "-D": defs.add(args[1]); args = args[2:]
    elif args[0] == "-I": folders.append(args[1]); args = args[2:]
    elif args[0] in ("-R", "-r"):
        if args[0] == "-R": only = args[1].split(",")
        else: none = args[1].split(",")
        args = args[2:]
    elif args[0] == "-N": needs = args[1]; args = args[2:]
    elif args[0] == "-v": verbose = True; args = args[1:]
import os
src, out = args; here = os.path.dirname(os.path.abspath(src)); path = [here] + folders + [os.path.dirname(os.path.abspath(__file__)), os.path.join(here, "../build"), os.path.dirname(os.path.abspath(out))]
errors = []

# ------------------------------------------------------------------------------------------------------------------ reading
class Line:
    def __init__(s, label, op, arg, note, where): s.label, s.op, s.arg, s.note, s.where = label, op, arg, note, where; s.code = None
    def __repr__(s): return f"{s.where}: {s.label} {s.op} {s.arg}"
macros = {}; lines = []
STR = {"fcc", "fcs"}; NOARG = set("""rts rti nop abx mul sex swi swi2 clra clrb coma comb nega negb inca incb deca decb lsra lsrb lsla lslb asla aslb asra asrb rora rorb
    rola rolb tsta tstb daa else endc endm emod clrd clrw clre clrf comd comw negd incd decd incw decw ince incf dece decf tstd tstw tste tstf asld asrd lsld
    lsrd lsrw rold rolw rord rorw sexw pshsw pulsw pshuw puluw NEXT NEXTE""".split())
def split(l):
    m = re.match(r"^([\w@$?.]*)(?:\s+(\S+)(?:\s+(.*))?)?$", l.rstrip())
    if not m: return None
    lab, op, rest = m[1], m[2] or "", m[3] or ""
    if op.lower() in STR:
        q = rest[:1]; e = rest.find(q, 1); return lab, op, rest[:e + 1], rest[e + 1:].strip()
    if op in NOARG: return lab, op, "", rest.strip()
    m = re.match(r"((?:'.|\S)*)\s*(.*)$", rest); return lab, op, m[1], m[2]
def read(name):
    for p in path:
        if os.path.exists(os.path.join(p, name)): return open(os.path.join(p, name), encoding="latin-1").read().splitlines()
    sys.exit(f"to9.py: there is no {name}")
conds = []                                          # ifdef and the like; None: one for the assembler
def feed(text, name, params=None):
    global macros
    mac = None
    for n, l in enumerate(text, 1):
        if not l.strip() or l[0] == "*": continue
        if params is not None: l = re.sub(r"^\\([1-9])", lambda m: params[int(m[1]) - 1], l)      # (a label)
        if mac is not None:
            if l.split()[0].lower() == "endm": mac = None
            else: mac.append(l)
            continue
        t = split(l)
        if not t: sys.exit(f"to9.py: {name}:{n}: {l}")
        lab, op, arg, note = t; o = op.lower()
        on = all(c in (None, True) for c in conds)
        if o in ("ifdef", "ifndef"): conds.append(((arg in defs) == (o == "ifdef")) if on else "off"); continue
        if o.startswith("if"): conds.append(None if all(c in (None, True) for c in conds) else "off")
        if o == "else" and conds and conds[-1] is not None:
            if conds[-1] != "off": conds[-1] = not conds[-1]
            continue
        if o == "endc":
            if conds.pop() is not None: continue
            if all(c in (None, True) for c in conds): lines.append(Line("", op, "", "", f"{name}:{n}"))
            continue
        if not all(c in (None, True) for c in conds): continue
        if params is not None:
            for k, v in enumerate(params, 1): op = op.replace(f"\\{k}", v); arg = arg.replace(f"\\{k}", v)
            o = op.lower()
        if o == "macro": macros[lab] = mac = []; continue
        if o == "include": 
            if lab: lines.append(Line(lab, "equ", "*", "", f"{name}:{n}"))
            feed(read(arg if not arg.startswith("../../engine/") else arg[13:]) if arg != "../../engine/defs.asm" else read_shared(), arg); continue
        if o == "equ" or (lab and o == "rmb"): defs.add(lab)
        if op in macros and op not in ("NEXT", "NEXTE", "SYS"):
            if lab: lines.append(Line(lab, "equ", "*", "", f"{name}:{n}"))
            feed(macros[op], f"{name}:{n}", arg.split(",") if arg else []); continue
        m = re.fullmatch(r"([rg]_\w+)(-\*)?", arg) if o == "fdb" else None
        if m and (m[1] not in only if only else m[1] in (none or ())): arg = "0"
        lines.append(Line(lab, op, arg, note, f"{name}:{n}"))
def read_shared(): return open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "defs.asm"), encoding="latin-1").read().splitlines()
feed(read(os.path.basename(src)), os.path.basename(src))

# ------------------------------------------------------------------------------------------------------------------ what an instruction uses
R16 = {"d": "AB", "w": "EF", "x": "X", "y": "Y", "u": "U", "s": "S", "a": "A", "b": "B", "e": "E", "f": "F", "q": "ABEF", "cc": "", "dp": "", "pc": ""}
R16["cc"] = "nzvc"; R16["0"] = ""
FL = set("nzvc"); REGS = set("ABEFXYU"); ALL = REGS | FL
PSEUDO = set("equ rmb zmb fcb fdb fqb fcc fcs org mod emod end error opt pragma set fill nam ttl".split())
def operand(a):
    """(kind, offset, register, automatic)"""
    if a[:1] == "#": return ("imm", a[1:], "", "")
    if a[:1] == "[": k = operand(a[1:-1]); return ("ind",) + k[1:]
    if a[:1] == "<": return ("dp", a[1:], "", "")
    if "," in a:
        o, r = a.rsplit(",", 1); m = re.match(r"(-*)(\w+)(\+*)$", r); return ("idx", o, m[2].lower(), m[1] + m[3])
    return ("ext", a, "", "")
def addr_uses(k):
    kind, o, r, auto = k; u = set()
    if kind in ("idx", "ind"):
        if r and r != "pcr": u |= set(R16[r])
        if o.lower() in ("a", "b", "d", "e", "f", "w"): u |= set(R16[o.lower()])
    return u
def addr_defs(k): return set(R16[k[2]]) if k[3] else set()
LOADS = {"lda": "A", "ldb": "B", "ldd": "AB", "ldx": "X", "ldy": "Y", "ldu": "U", "lds": "S", "ldw": "EF", "lde": "E", "ldf": "F", "ldq": "ABEF"}
STORES = {"st" + k[2:]: v for k, v in LOADS.items()}
ARITH = {}                                          # name: (register, uses the carry, flags that are set, whether it changes the register)
for r, n in (("A", "a"), ("B", "b"), ("E", "e"), ("F", "f")):
    for o in ("add", "sub"): ARITH[o + n] = (r, 0, "nzvc", 1)
    for o in ("adc", "sbc"): ARITH[o + n] = (r, 1, "nzvc", 1)
    ARITH["cmp" + n] = (r, 0, "nzvc", 0)
    for o in ("and", "or", "eor"): ARITH[o + n] = (r, 0, "nzv", 1)
    ARITH["bit" + n] = (r, 0, "nzv", 0)
for n, r in (("d", "AB"), ("w", "EF")):
    for o in ("add", "sub"): ARITH[o + n] = (r, 0, "nzvc", 1)
    ARITH["cmp" + n] = (r, 0, "nzvc", 0)
for o in ("adcd", "sbcd"): ARITH[o] = ("AB", 1, "nzvc", 1)
for o in ("andd", "ord", "eord"): ARITH[o] = ("AB", 0, "nzv", 1)
for n, r in (("x", "X"), ("y", "Y"), ("u", "U"), ("s", "S")): ARITH["cmp" + n] = (r, 0, "nzvc", 0)
ONE = {"clr": ("", "nzvc", 0), "com": ("*", "nzvc", 0), "neg": ("*", "nzvc", 0), "inc": ("*", "nzv", 0), "dec": ("*", "nzv", 0), "tst": ("*", "nzv", 0), "asl": ("*", "nzvc", 0), "lsl": ("*", "nzvc", 0),
       "asr": ("*", "nzc", 0), "lsr": ("*", "nzc", 0), "rol": ("*", "nzvc", 1), "ror": ("*", "nzc", 1)}
BR = {"beq": "z", "bne": "z", "bcc": "c", "bcs": "c", "bhs": "c", "blo": "c", "bmi": "n", "bpl": "n", "bvs": "v", "bvc": "v", "bhi": "zc", "bls": "zc", "bge": "nv", "blt": "nv", "bgt": "nzv", "ble": "nzv", "bra": "", "brn": ""}
NOIDX = STR | {"tfr", "exg", "tfm", "addr", "subr", "cmpr", "orr", "andr", "eorr", "adcr", "sbcr", "pshs", "puls", "pshu", "pulu", "aim", "oim", "eim", "tim", "sys", "orcc", "andcc"}
def mem(a): return re.split("[;,]", a, maxsplit=1)
def effect(op, a):
    """registers and flags: used, set"""
    o = op.lower(); k = operand(a) if a and o not in NOIDX else ("", "", "", ""); u = addr_uses(k); d = addr_defs(k)
    if o in ("bsr", "lbsr"):
        if a.startswith("tfm_"): m = set(a[4:].upper()) - set("PMS"); return m | set("EF"), m | set("EFnzvc")
        return set("AB") | (set("EF") if a == "divq9" else set()), set("ABnzvc") | (set("EF") if a != "divd9" else set())
    if o in LOADS: return u, d | set(LOADS[o]) | set("nzv")
    if o in STORES: return u | set(STORES[o]), d | set("nzv")
    if o in ARITH:
        r, c, f, ch = ARITH[o]; return u | set(r) | (set("c") if c else set()), d | set(f) | (set(r) if ch else set())
    if o[:3] in ONE and (len(o) == 3 or (len(o) == 4 and o[3] in "abdwef")):
        us, f, c = ONE[o[:3]]; r = set(R16[o[3]]) if len(o) == 4 else set()
        return u | (r if us else set()) | (set("c") if c else set()), d | set(f) | (r if o[:3] != "tst" else set())
    if o in ("leax", "leay"): return u, d | set(o[3].upper()) | {"z"}
    if o in ("leau", "leas"): return u, d | set(o[3].upper())
    if o in ("pshs", "pshu"): return set().union(*(set(R16[r]) for r in a.lower().split(","))), set()
    if o in ("puls", "pulu"): return set(), set().union(*(set(R16[r]) for r in a.lower().split(",")))
    if o in ("tfr", "exg"):
        r, s = a.lower().split(","); return (set(R16[r]), set(R16[s])) if o == "tfr" else (set(R16[r]) | set(R16[s]), set(R16[r]) | set(R16[s]))
    if o in ("addr", "subr", "orr", "andr", "eorr", "cmpr", "adcr", "sbcr"):
        r, s = a.lower().split(","); return set(R16[r]) | set(R16[s]) | (set("c") if o in ("adcr", "sbcr") else set()), (set(R16[s]) if o != "cmpr" else set()) | set("nzv" if o in ("orr", "andr", "eorr") else "nzvc")
    if o == "tfm": r = [x.strip("+-") for x in a.lower().split(",")]; return set(R16[r[0]]) | set(R16[r[1]]) | set("EF"), set("EF") | set().union(*(set(R16[x.strip("+-")]) for x in a.lower().split(",") if x[-1] in "+-"))
    if o in ("aim", "oim", "eim", "tim"): k = operand(mem(a)[1]); return addr_uses(k), addr_defs(k) | set("nzv")
    if o == "muld": return u | set("AB"), d | set("ABEFnzvc")
    if o == "divq": return u | set("ABEF"), d | set("ABEFnzvc")
    if o == "divd": return u | set("AB"), d | set("ABnzvc")
    if o == "mul": return set("AB"), set("ABzc")
    if o == "abx": return set("BX"), set("X")
    if o == "daa": return set("Ac"), set("Anzvc")
    if o == "jsr": return set("ABU"), set("ABXYEFnzvc")          # <NVEC+3: a function in another place, by crun
    if o == "sex": return set("B"), set("Anz")
    if o == "sexw": return set("EF"), set("ABnz")
    if o == "pshsw": return set("EF"), set()
    if o == "pulsw": return set(), set("EF")
    if o == "nop": return set(), set()
    if o == "orcc": return set(), {f for f, b in (("c", 1), ("v", 2), ("z", 4), ("n", 8)) if number(a) & b}
    if o == "andcc": return set(), {f for f, b in (("c", 1), ("v", 2), ("z", 4), ("n", 8)) if not number(a) & b}
    if o == "rti": return set(), set()
    if o == "sys": return REGS - set("EF"), set("nzvc")
    return None
def number(a):
    v = 0
    for t in re.findall(r"[-+]?[^-+]+", a.lstrip("#")):
        s = -1 if t[0] == "-" else 1; t = t.lstrip("+-"); v += s * (int(t[1:], 16) if t[0] == "$" else int(t) if t.isdigit() else {"FIN": 0x40, "FEOF": 8, "FOUT": 0x20}[t])
    return v

# ------------------------------------------------------------------------------------------------------------------ where it goes on
code = [l for l in lines]; N = len(code); at = {}
for i, l in enumerate(code):
    if l.label:
        if l.label in at and l.op.lower() != "set": sys.exit(f"to9.py: {l}: a second {l.label}")
        at[l.label] = i
for i, l in enumerate(code):                        # another name for a label
    k = i
    while code[k].op.lower() == "equ" and code[k].arg in at: k = at[code[k].arg]
    if l.label: at[l.label] = k
isop = [bool(l.op) and l.op.lower() not in PSEUDO and not l.op.lower().startswith("if") and l.op.lower() not in ("else", "endc") for l in code]
def nxt(i):
    i += 1
    while i < N and not isop[i]: i += 1
    return i if i < N else None
def first(i): return i if isop[i] else nxt(i)
def target(a): a = a.lstrip("<"); return first(at[a]) if a in at else None
def HELP(a): return a in ("mulu9", "muls9", "divq9", "divd9") or a.startswith("tfm_")
GONE = set("rterr rtend rtres oserr ftend ftres ftasg sasg rtr rtd rte".split())     # of another part's: these do not return
OUT = {"LEND": "U", "LRET": "ABU", "LERR": "BU"}
raw = not any(l.op.lower() == "mod" for l in code)  # from 0: "fdb label" is a routine in a table, if it is code
kind = [None] * N; dest = [None] * N; taken = set(); entries = set()
for i, l in enumerate(code):                        # labels whose address is taken
    if l.op.lower() == "fdb":
        for p in l.arg.split(","):
            m = re.match(r"([A-Za-z_]\w*)-(?:\w+|\*)$", p)
            if m and m[1] in at: taken.add(first(at[m[1]]))
            if not m and p in at and raw: taken.add(first(at[p]))
    if l.op.lower()[:3] == "lea" and l.arg.endswith(",pcr") and l.arg[:-4] in at:
        t = at[l.arg[:-4]]
        if code[t].op.lower() not in ("fcb", "fdb", "fqb", "fcc", "fcs", "rmb"): taken.add(first(t))
    if l.op.lower() == "lbra" and ((i + 1 < N and code[i + 1].op.lower() == "lbra" and not code[i + 1].label) or (i and code[i - 1].op.lower() == "lbra" and not l.label)): taken.add(i)
    if l.note.startswith("9: in"): entries.add(first(i))
    if l.note.startswith("9: here"): taken.add(first(i))
taken.discard(None)
for i, l in enumerate(code):
    if not isop[i]: continue
    o = l.op.lower(); b = o[1:] if o[0] == "l" and o[1:] in BR else o
    if l.note.startswith("9: out"): kind[i] = ("out", set(l.note.split()[2]) if len(l.note.split()) > 2 and l.note.split()[2] != "-" else set())
    elif l.note.startswith("9: go"): kind[i] = ("go",)
    elif o in ("next", "nexte"): kind[i] = ("out", set("ABYU"))
    elif b in BR: kind[i] = ("br", b)
    elif o in ("bsr", "lbsr") and HELP(l.arg): kind[i] = ("op",)
    elif o in ("bsr", "lbsr"): kind[i] = ("call",)
    elif o == "jsr" and l.arg == "<NVEC+3": kind[i] = ("op",)
    elif o == "jsr": kind[i] = ("icall",)
    elif o == "rti": kind[i] = ("out", set())
    elif o in ("rts",) or (o == "puls" and "pc" in l.arg.lower().split(",")): kind[i] = ("ret",)
    elif o == "jmp":
        m = re.match(r"\[(\w+)\]$", l.arg)
        if m and m[1] in OUT: kind[i] = ("out", set(OUT[m[1]]))
        elif re.match(r"<NVEC\+(6|9)$", l.arg): kind[i] = ("out", set("ABU" if l.arg[-1] == "9" else "U"))
        elif l.arg == ">0" or l.arg.startswith("[V.J"): kind[i] = ("out", set(REGS)) if l.label in GONE else ("ext",)
        elif re.match(r"(\d+|GENTRY),[xy]$", l.arg): kind[i] = ("out", set(REGS))
        elif re.match(r"[abdf],", l.arg.lower()): kind[i] = ("go",)
        elif m or l.arg.lower() in (",x", ",y"): kind[i] = ("ret",)
        else: errors.append(f"{l}: where does this go?")
    else: kind[i] = ("op",)
    if (o in ("bsr", "lbsr") and not HELP(l.arg)) or b in BR:
        dest[i] = target(l.arg) if l.arg != "*+4" else nxt(nxt(i))       # (over an instruction of 2 bytes, which stays as it is)
        if dest[i] is None: errors.append(f"{l}: there is no {l.arg}")
if errors: sys.exit("\n".join(errors))
def succ(i):                                        # in the routine
    k = kind[i][0]
    if k in ("out", "ret", "ext"): return []
    if k == "go": return list(taken | entries)
    if k == "br": return [dest[i]] + ([nxt(i)] if kind[i][1] != "bra" else [])
    return [nxt(i)]
ext_ = [i for i in range(N) if kind[i] and code[i].arg == ">0"]                       # (brun fills all of them in)
seen, todo = set(), [first(0)] + list(entries) + list(taken) + ext_      # what nothing gets to is left out
while todo:
    i = todo.pop()
    if i is None or i in seen: continue
    seen.add(i); todo += succ(i)
    if kind[i][0] == "call": todo.append(dest[i])
if "-X" in os.environ.get("TO9", ""): print("left out:", *(code[i].label for i in range(N) if isop[i] and i not in seen and code[i].label))
labelled = False                                    # (code without a label that nothing gets to must be a mistake: mark it "9: here")
for i in range(N):
    if isop[i] and i not in seen and not code[i].label and not labelled: errors.append(f"{code[i]}: nothing gets here")
    labelled = bool(code[i].label) and not isop[i] and code[i].op.lower() in ("", "equ") or isop[i] and i not in seen or labelled and not isop[i] and not code[i].label and code[i].op.lower() not in ("rmb", "fcb", "fdb")
if errors: sys.exit("\n".join(errors))
for i in range(N):
    if isop[i] and i not in seen: isop[i] = False; kind[i] = None; code[i].op = "" if not code[i].label else "equ"; code[i].arg = "*" if code[i].label else ""; taken.discard(i)
callers = {}                                        # an entry: where its callers go on
for i in range(N):
    if kind[i] and kind[i][0] == "call": callers.setdefault(dest[i], set()).add(nxt(i))
ind = {nxt(i) for i in range(N) if kind[i] and kind[i][0] == "icall"}
back = {}                                           # a return: where it goes on; None: who knows
sys.setrecursionlimit(100000)
starts = set(callers) | taken | entries | {first(0)}
for e in starts:
    seen, todo = set(), [e]
    while todo:
        i = todo.pop()
        if i is None or i in seen: continue
        seen.add(i)
        if kind[i][0] in ("ret", "ext"):
            back.setdefault(i, set()).update(callers.get(e, set()))
            if e in taken and not needs: back[i] |= ind             # (else what is given says it)
            if e in entries: back[i].add(None)
        elif not (kind[i][0] == "go"): todo += succ(i)
        else: todo += succ(i)
wanted = {}                                         # by other parts
if needs and os.path.exists(needs):
    for l in open(needs):
        n, *v = l.split(); wanted.setdefault(n, set()).update(v[0] if v else "")
given = {}                                          # a return: what other parts need after it
def gives_to(e, what):
    seen, todo = set(), [e]
    while todo:
        i = todo.pop()
        if i is None or i in seen: continue
        seen.add(i); todo += succ(i) if kind[i][0] != "go" else []
        if kind[i][0] == "ret": given.setdefault(i, set()).update(what)
for l in code:
    m = re.match(r"(\w+)-(\w+|\*)$", l.arg) if l.op.lower() == "fdb" else None
    if m and m[1] in wanted: gives_to(first(at[m[1]]), wanted[m[1]])
if needs:
    for i, l in enumerate(code):
        if l.note.startswith("9: gives"): gives_to(first(i), l.note.split()[2])
    for e in taken: gives_to(e, wanted.get("*", ""))        # (a routine that another part finds by a number)
live = [set() for _ in range(N)]                    # before an instruction
after = [set() for _ in range(N)]
def flow(i):
    k = kind[i][0]; l = code[i]
    if k == "ext":
        b = back.get(i); return set() if not b else set().union(*(ALL if j is None else live[j] for j in b)), set(REGS)
    if k == "ret":
        b = back.get(i); a = set(given[i]) if not b and i in given else set(ALL) if not b else set().union(*(ALL if j is None else live[j] for j in b)) | given.get(i, set())
        if l.op.lower() == "puls":
            u, d = effect("puls", ",".join(r for r in l.arg.lower().split(",") if r != "pc") or "dp"); return a, (a - d) | u
        if l.op.lower() == "jmp": a = a | addr_uses(operand(l.arg)); return a, a
        return a, a
    if k == "out":
        a = set(kind[i][1]); return a, a | (addr_uses(operand(l.arg)) if l.op.lower() == "jmp" else set())
    if k == "br": a = set().union(*(live[j] for j in succ(i) if j is not None)); return a, a | set(BR[kind[i][1]])
    if k == "call": return live[nxt(i)], set(live[dest[i]])
    if k == "icall": return live[nxt(i)], set().union(set() if l.arg[0] == "[" or re.match("[abd],", l.arg.lower()) else REGS - set("EF"), *(live[t] for t in taken))
    if k == "go": a = set().union(*(live[t] for t in taken | entries)); return a, a | addr_uses(operand(l.arg))
    a = set(live[nxt(i)]) if nxt(i) is not None else set(ALL); e = effect(l.op, l.arg)
    if e is None: errors.append(f"{l}: what is this?"); return a, a
    return a, (a - e[1]) | e[0]
ops = [i for i in range(N) if isop[i]]; again = True
while again:
    again = False
    for i in reversed(ops):
        a, b = flow(i)
        if a != after[i] or b != live[i]: after[i], live[i] = set(a), set(b); again = True
    if errors: sys.exit("\n".join(errors))

if needs:
    with open(needs, "a") as f:
        a = set().union(*(live[j] for j in ind if j is not None))
        for i in ops:
            if kind[i][0] == "icall" and after[i] & FL - (set(code[i].note.split()[2]) if code[i].note.startswith("9: wants") else set()): errors.append(f"{code[i]}: flags {after[i] & FL} are needed")
        a -= FL                                     # (a flag is a matter of "9: wants c" here, and "9: gives c" there)
        if a: f.write(f"* {''.join(sorted(a))}\n")
        for i in ops:
            if kind[i][0] == "ext":
                for n, k in at.items():
                    if k == i: a = after[i]; f.write(f"{n} {''.join(sorted(a))}\n")
# ------------------------------------------------------------------------------------------------------------------ writing it
class No(Exception): pass
need_tfm = set()
def half(a, k, first_=None):
    """the operand of a word: its high byte (k 0) or its low one; the low one is asked for first unless first_ is 0"""
    t, o, r, auto = operand(a)
    if t == "imm": return f"#({o})&255" if k else f"#(({o})&$FF00)/256"
    if t == "dp": return f"<{o}+{k}" if k else a
    if t == "ext": return f"{o}+{k}" if k else a
    if t == "idx" and not auto and o.lower() not in ("a", "b", "d", "e", "f", "w"): return (f"{o or 0}+{k},{r}" if k else a)
    if t == "idx" and auto == "++": return f"1,{r}" if k else a
    raise No(f"halves of {a}")
def up(a, k):
    """the operand after k more bytes were pushed"""
    t, o, r, auto = operand(a)
    if r != "s": return a
    if auto or t == "ind" or o.lower() in ("a", "b", "d", "e", "f", "w"): raise No(f"{a} with something pushed")
    return f"{o or 0}+{k},s"
def quad(a):
    t, o, r, auto = operand(a)
    if auto or t in ("imm", "ind"): raise No(f"a quad at {a}")
    return {"dp": f"<{o}+2", "ext": f"{o}+2", "idx": f"{o or 0}+2,{r}"}[t]
def touches(a, regs): return bool(addr_uses(operand(a)) & set(regs)) if a else False
def translate(i):
    l = code[i]; o = l.op.lower(); a = l.arg; al = a.lower(); L = after[i]; need = L & FL; used = addr_uses(operand(a)) if a and o not in NOIDX else set()
    e = effect(o, a); need_here = need & (e[1] if e else set()); keep = need - (e[1] if e else set())          # flags this one sets; flags from before
    def dead(r): return not (set(R16[r]) & (L | used))
    def gives(flags, keeps="nzvc"):
        if need_here - set(flags): raise No(f"flags {''.join(sorted(need_here - set(flags)))} are needed")
        if keep - set(keeps): raise No(f"flags {''.join(sorted(keep - set(keeps)))} from before are needed")
    def free16(no=""):
        for r in ("x", "d", "u", "y"):
            if r not in no and dead(r) and not touches(a if used else "", R16[r]): return r
    def free8():
        for r in ("b", "a"):
            if dead(r): return r
    if o in ("lde", "ldf", "ldw") and e and not (e[1] & L): return []         # nobody wants it
    # an index of E, F or W
    if a and o not in NOIDX:
        t, off, r, auto = operand(a); q = off.lower()
        if t in ("idx", "ind") and (q in ("e", "f", "w") or r == "w"):
            if r == "w":
                if auto: raise No("W with + or -")
                if q == "" and t == "idx": return [(o, "[W9]")] if o in LOADS or o in STORES or o in ONE or o in ARITH else bad(l)
                f = free16("d" + (o[-1] if o in STORES or o[:3] == "cmp" else "")) or ("d" if o == "ldd" else None)    # (not what it stores)
                if not f: raise No("no register for W")
                gives("nzvc", "c")
                if o == "ldw": return [("ld" + f, "<W9"), ("ld" + f, f"{off},{f}"), ("st" + f, "<W9")]
                if set(LOADS.get(o, "") or STORES.get(o, "") or "") & set("EF"): raise No("no way")
                return [("ld" + f, "<W9"), (o, f"{off},{f}")]
            low = "<W9+1" if q == "f" else "<W9"; br = "[%s]" if t == "ind" else "%s"
            reg = LOADS.get(o, "") if o in LOADS else ""
            if q in ("e", "f") and (o in ("ldb", "ldd") or (dead("b") and o not in ("stb", "std", "addb", "addd", "subd", "subb", "cmpb", "cmpd", "leab"))):
                gives("nzvc" if o not in ("leax", "leay", "leau", "leas") else "z", "c"); return [("ldb", low), (o, br % f"b,{r}")]
            if q in ("e", "f") and o in ("leax", "ldx", "stx", "leay", "leau", "leas", "ldy", "sty", "cmpx", "clr"):
                if need: gives("", "c" if o not in ("cmpx", "clr") else "")
                return [("stb", "<T9"), ("ldb", low), (o, br % f"b,{r}"), ("ldb", "<T9")]
            if q in ("e", "f") and dead("x") and t == "idx":
                gives("nzvc", "c"); return [("stb", "<T9"), ("ldb", low), ("leax", f"b,{r}"), ("ldb", "<T9"), (o, ",x")]
            if q == "w" and o == "clr" or (q == "w" and o not in ("ldd", "lda", "ldb") and dead("x") and t == "idx"):
                if not dead("x"): raise No("no register for W,")
                gives("nzvc", "c"); return ([("std", "<T9"), ("ldd", "<W9"), ("leax", f"d,{r}"), ("ldd", "<T9"), (o, ",x")] if not dead("d") or o not in ("clr",) else [("ldd", "<W9"), ("leax", f"d,{r}"), (o, ",x")])
            if q == "w" and o in ("leax", "leay", "leau", "leas"):
                gives("", "c"); return [("ldd", "<W9"), (o, f"d,{r}")] if dead("d") else [("std", "<T9"), ("ldd", "<W9"), (o, f"d,{r}"), ("ldd", "<T9")]
            if q == "w" and o == "addb":
                gives("nzvc"); return [("pshs", "x"), ("pshs", "d"), ("ldd", "<W9"), ("leax", f"d,{r}"), ("puls", "d"), (o, ",x"), ("puls", "x")]
            if q == "w" and o in ("ldd", "ldb") and "A" not in L - set(LOADS[o]):
                gives("nzvc", "c"); return [("ldd", "<W9"), (o, br % f"d,{r}")]
            raise No(f"index {a}")
    if o in ("ldw", "stw", "ldf", "lde", "stf", "ste") or (o in ("addw", "subw", "cmpw")): pass
    if o == "ldw":
        gives("nzv"); f = None
        for r in ("x", "d", "u", "y"):
            if not (set(R16[r]) & L) and not (r != "x" and operand(a)[3] and r == operand(a)[2]) and not (operand(a)[3] and operand(a)[2] == r): f = r; break
        if f: return [("ld" + f, a), ("st" + f, "<W9")]
        if need_here: return [("pshs", "x"), ("ldx", up(a, 2)), ("stx", "<W9"), ("puls", "x")]
        return [("std", "<T9"), ("ldd", a), ("std", "<W9"), ("ldd", "<T9")]
    if o == "stw":
        gives("nzv"); f = free16()
        if f: return [("ld" + f, "<W9"), ("st" + f, a)]
        if a.startswith("d,") and not L & set("ABX"): return [("leax", a), ("ldd", "<W9"), ("std", ",x")]
        if need_here:
            if not touches(a, "X"): return [("pshs", "x"), ("ldx", "<W9"), ("stx", up(a, 2)), ("puls", "x")]
            return [("pshs", "d"), ("ldd", "<W9"), ("std", up(a, 2)), ("puls", "d")]
        return [("std", "<T9"), ("ldd", "<W9"), ("std", a), ("ldd", "<T9")]
    if o in ("lde", "ldf", "ste", "stf"):
        gives("nzv"); w = "<W9" if o[2] == "e" else "<W9+1"; f = next((r for r in "ba" if not set(R16[r]) & L), None)
        m = [("ld", a), ("st", w)] if o[0] == "l" else [("ld", w), ("st", a)]
        if f: return [(x + f, y) for x, y in m]
        if need_here: return [("pshs", "b")] + [(x + "b", up(y, 1)) for x, y in m] + [("puls", "b")]
        return [("stb", "<T9")] + [(x + "b", y) for x, y in m] + [("ldb", "<T9")]
    if o in ("cmpe", "cmpf", "adde", "addf", "sube", "subf"):
        w = "<W9" if o[3] == "e" else "<W9+1"; f = free8(); st = [] if o[:3] == "cmp" else [("st" + (f or "b"), w)]; gives("nzvc" if not st else "nzc")
        if f: return [("ld" + f, w), (o[:3] + f, a)] + st
        return [("pshs", "b"), ("ldb", w), (o[:3] + "b", up(a, 1))] + st + [("puls", "b")]
    if o == "cmpw":
        gives("nzvc"); f = free16()
        if f: return [("ld" + f, "<W9"), ("cmp" + f, a)]
        f = "x" if not touches(a, "X") else "u" if not touches(a, "U") else "y"
        return [("pshs", f), ("ld" + f, "<W9"), ("cmp" + f, up(a, 2)), ("puls", f)]
    if o in ("addw", "subw"):
        gives("nzc"); m = [("ldd", "<W9"), (o[:3] + "d", a), ("std", "<W9")]
        if dead("d"): return m
        if need_here & set("nz"): return [("pshs", "d"), ("ldd", "<W9"), (o[:3] + "d", up(a, 2)), ("std", "<W9"), ("puls", "d")]
        return [("std", "<T9")] + m + [("ldd", "<T9")]
    if o in ("adcd", "sbcd") and operand(a)[3] == "--":
        gives("nvc"); r = operand(a)[2]; return [("lea" + r, "-2," + r), (o[:3] + "b", "1," + r), (o[:3] + "a", "," + r)]
    if o in ("adcd", "sbcd"):
        m = [(o[:3] + "b", half(a, 1)), (o[:3] + "a", half(a, 0))]
        if "z" in need_here:
            gives("nzc"); return m + [("std", "<T9")]
        gives("nvc"); return m
    if o in ("andd", "ord", "eord"):
        gives("nzv"); auto = operand(a)[3]; b = o[:-1]
        if auto == "++": x = a[:-1]; m = [(b + "a", x), (b + "b", x)]
        else: m = [(b + "a", half(a, 0)), (b + "b", half(a, 1))]
        return m + ([("std", "<T9")] if need_here else [])
    two = {"clrd": ("clra", "clrb", "nzvc"), "comd": ("coma", "comb", "c"), "asrd": ("asra", "rorb", "c"), "lsrd": ("lsra", "rorb", "c"), "lsld": ("aslb", "rola", "nvc"), "asld": ("aslb", "rola", "nvc"), "rord": ("rora", "rorb", "c"), "rold": ("rolb", "rola", "nvc")}
    if o in two:
        x, y, f = two[o]
        if need_here - set(f): gives("nzc"); return [(x, ""), (y, ""), ("std", "<T9")]
        gives(f); return [(x, ""), (y, "")]
    if o == "negd":
        if need_here <= {"n"}: return [("nega", ""), ("negb", ""), ("sbca", "#0")]
        gives("nzv"); return [("coma", ""), ("comb", ""), ("addd", "#1")]
    if o in ("incd", "decd"): gives("nzv", "nzv"); return [("addd" if o == "incd" else "subd", "#1")]
    if o == "tstd": gives("nzv"); return [("std", "<T9")]
    if o == "clrw":
        gives("nzvc"); p = i - 1
        if code[p].op.lower() == "clrd" and not l.label and not code[p].label != "" and True: return [("std", "<W9")]
        if code[p].op.lower() == "clrd" and not l.label: return [("std", "<W9")]
        return [("clr", "<W9"), ("clr", "<W9+1")]
    if o in ("clrf", "clre"): return [("clr", "<W9+1" if o == "clrf" else "<W9")]
    if o == "comw": gives("c"); return [("com", "<W9"), ("com", "<W9+1")]
    if o in ("come", "comf"): gives("nzvc"); return [("com", "<W9" if o == "come" else "<W9+1")]
    if o in ("incw", "decw"):
        gives("nz"); f = free16("d"); m = [("ld" + (f or "x"), "<W9"), ("lea" + (f or "x"), ("1," if o == "incw" else "-1,") + (f or "x")), ("st" + (f or "x"), "<W9")]
        return m if f else [("pshs", "x")] + m + [("puls", "x")]
    if o in ("tstf", "tste", "incf", "ince", "decf", "dece"): return [(o[:3], "<W9+1" if o[3] == "f" else "<W9")]
    if o == "tstw":
        gives("nzv"); f = free16(); return [("ld" + f, "<W9")] if f else [("pshs", "x"), ("ldx", "<W9"), ("puls", "x")]
    if o == "rorw": gives("c"); return [("ror", "<W9"), ("ror", "<W9+1")]
    if o == "rolw": gives("nvc"); return [("rol", "<W9+1"), ("rol", "<W9")]
    if o == "lsrw": gives("c"); return [("lsr", "<W9"), ("ror", "<W9+1")]
    if o == "sexw": gives(""); return [("ldb", "<W9"), ("sex", ""), ("tfr", "a,b")]
    if o == "pshsw":
        f = free16(); gives("", "c"); return [("ld" + f, "<W9"), ("pshs", f)] if f else [("std", "<T9"), ("ldd", "<W9"), ("pshs", "d"), ("ldd", "<T9")]
    if o == "pulsw":
        f = free16(); gives("", "c"); return [("puls", f), ("st" + f, "<W9")] if f else [("std", "<T9"), ("puls", "d"), ("std", "<W9"), ("ldd", "<T9")]
    if o == "ldq": gives("nv"); return [("ldd", quad(a)), ("std", "<W9"), ("ldd", a)]
    if o == "stq":
        gives("nv"); f = free16("d")
        if f: return [("ld" + f, "<W9"), ("st" + f, quad(a)), ("std", a)]
        return [("std", a), ("ldd", "<W9"), ("std", quad(a))] + ([("ldd", a)] if set("AB") & L or need_here else [])
    if o in ("muld", "divq"):
        r = "muls9" if o == "muld" else "divq9"; gives("n" if o == "muld" else ""); need_run.add(r); f = free16("d")
        if f: m = [("ld" + f, a), ("st" + f, "<T8")]
        else: m = [("std", "<T9"), ("ldd", a), ("std", "<T8"), ("ldd", "<T9")]
        return m + [("lbsr", r)]
    if o == "divd": gives(""); need_run.add("divd9"); return [("std", "<T9"), ("lda", a), ("sta", "<T8"), ("ldd", "<T9"), ("lbsr", "divd9")]
    if o in ("aim", "oim", "eim"):
        v, m = mem(a); f = next((r for r in "ab" if not (set(R16[r]) & (L | addr_uses(operand(m))))), None); k = {"aim": "and", "oim": "or", "eim": "eor"}[o]; gives("nzv")
        if operand(m)[3]: raise No("+ or -")
        if f: return [("ld" + f, m), (k + f, v), ("st" + f, m)]
        return [("pshs", "b"), ("ldb", up(m, 1)), (k + "b", v), ("stb", up(m, 1)), ("puls", "b")]
    if o == "tim":
        v, m = mem(a); f = next((r for r in "ab" if not (set(R16[r]) & (L | addr_uses(operand(m))))), None); gives("nzv")
        return [("ld" + f, v), ("bit" + f, m)] if f else [("pshs", "b"), ("ldb", v), ("bitb", up(m, 1)), ("puls", "b")]
    if o == "tfr" and set(al.replace(",", "")) & set("wef"):
        r, s = al.split(","); W = {"w": "<W9", "e": "<W9", "f": "<W9+1"}; gives("", "c")
        if s in W and r in W: f = free8(); return [("ld" + f, W[r]), ("st" + f, W[s])] if f else [("stb", "<T9"), ("ldb", W[r]), ("stb", W[s]), ("ldb", "<T9")]
        return [("st" + r, W[s])] if s in W else [("ld" + s, W[r])]
    if o == "exg" and set(al.split(",")) & set("wef"):
        r, w = al.split(","); gives("", "c")
        if r in "wef": r, w = w, r
        if w != "w": w = "<W9" if w == "e" else "<W9+1"; return [("st" + r, "<T8"), ("ld" + r, w), ("pshs", r), ("ld" + r, "<T8"), ("st" + r, w), ("puls", r)]
        f = free16(r)
        return [("ld" + f, "<W9"), ("st" + r, "<W9"), ("tfr", f"{f},{r}")] if f else [("st" + r, "<T8"), ("ld" + r, "<W9"), ("pshs", r), ("ld" + r, "<T8"), ("st" + r, "<W9"), ("puls", r)]
    if o == "andr" and al == "e,b": gives("nzv"); return [("andb", "<W9")]
    if o in ("addr", "subr", "cmpr", "orr", "andr", "eorr", "adcr"):
        r, s = al.split(",")                        # s is changed
        if r in "ab" and s in "ab" and o in ("orr", "andr", "eorr"): gives("nzv"); return [("st" + r, "<T9"), (o[:-1] + s, "<T9")]
        if o == "adcr" and (r, s) == ("0", "w"): gives("nvc"); m = [("ldd", "<W9"), ("adcb", "#0"), ("adca", "#0"), ("std", "<W9")]; return (m if dead("d") else [("std", "<T9")] + m + [("ldd", "<T9")])
        if o not in ("addr", "subr", "cmpr", "orr", "eorr"): raise No("these registers")
        if o in ("orr", "eorr"): gives("nzv"); assert (r, s) == ("w", "d"); return [(o[:2] + ("r" if o[0] == "e" else "") + "a", "<W9"), (o[:2] + ("r" if o[0] == "e" else "") + "b", "<W9+1")] + ([("std", "<T9")] if need_here else [])
        if o == "cmpr" and "e" not in (r, s):
            gives("nzvc"); c = "<T9" if len(r) == 1 and r in "ab" else "<T8"
            if r == "w": return [("cmp" + s, "<W9")]
            if s == "w" and r == "d": return [("std", "<T8"), ("pshs", "x"), ("ldx", "<W9"), ("cmpx", "<T8"), ("puls", "x")]
            if s == "w" or r == "w": raise No("W")
            return [("st" + r, c), ("cmp" + s, c)]
        if r in "ab" and s in "ab": gives("nzvc"); return [("st" + r, "<T9"), (o[:3] + s, "<T9")]
        if r in "ef" and s in "ab": gives("nzvc"); return [(o[:3] + s, "<W9" if r == "e" else "<W9+1")]
        if s == "e" and r in "ab" and o != "orr":
            gives("nzvc" if o == "cmpr" else "nzc"); f = "a" if r == "b" else "b"; m = [("ld" + f, "<W9"), (o[:3] + f, "<T9")] + ([] if o == "cmpr" else [("st" + f, "<W9")])
            return [("st" + r, "<T9")] + (m if dead(f) else [("pshs", f)] + m + [("puls", f)])
        if (r, s) == ("f", "f") and o == "addr": gives("nzvc"); return [("asl", "<W9+1")]
        if (r, s) == ("w", "w") and o == "addr": gives("nvc"); return [("asl", "<W9+1"), ("rol", "<W9")]
        if s == "d":
            gives("nzvc"); return [(o[:3] + "d", "<W9")] if r == "w" else [("st" + r, "<T8"), (o[:3] + "d", "<T8")]
        if s == "w":
            gives("nzc" if dead("d") else "c")
            if r == "d": return ([("std", "<T8"), ("ldd", "<W9"), (o[:3] + "d", "<T8"), ("std", "<W9")] if o == "subr" else [("std", "<T8"), ("addd", "<W9"), ("std", "<W9")]) + ([] if dead("d") else [("ldd", "<T8")])
            m = [("st" + r, "<T8"), ("ldd", "<W9"), (o[:3] + "d", "<T8"), ("std", "<W9")]; return m if dead("d") else [("std", "<T9")] + m + [("ldd", "<T9")]
        gives("", "c")                              # to a pointer
        if o == "addr":
            if r == "d": return [("lea" + s, "d," + s)]
            m = [("ldd", "<W9") if r == "w" else ("tfr", r + ",d"), ("lea" + s, "d," + s)]; return m if dead("d") else [("std", "<T9")] + m + [("ldd", "<T9")]
        if r == "d": return [("std", "<T8"), ("tfr", s + ",d"), ("subd", "<T8"), ("tfr", "d," + s)] + ([] if dead("d") else [("ldd", "<T8")])
        gives("", ""); m = [("tfr", s + ",d"), ("subd", "<W9"), ("tfr", "d," + s)]
        if r != "w": raise No("from a pointer")
        return m if dead("d") else [("std", "<T9")] + m + [("ldd", "<T9")]
    if o == "tfm":
        gives("", ""); t = al.replace("+", "p").replace("-", "m").replace(",", "")
        if re.fullmatch(r"([xyu][pm])([xyu][pm])|[usxy][xyu]p", t): need_tfm.add(t); return [("lbsr", "tfm_" + t)]
        raise No("a move with these registers")
    if o in LOADS or o in STORES or o in ARITH:
        if set(LOADS.get(o, STORES.get(o, ARITH.get(o, ("",))[0] if o in ARITH else ""))) & set("EF"): raise No("no way")
    return None
def bad(l): raise No("no way")
need_run = set(); result = []
def simple(i):                                      # ldf ,y+ and then one index by F
    """F for one use: B in its place"""
    l = code[i]; o = l.op.lower()
    if o != "ldf" or l.arg[:1] not in ",#<": return None
    j = i; mid = []
    while True:
        j += 1
        if j >= N or not isop[j] or code[j].label or kind[j][0] != "op": return None
        if re.search(r"(^|\[)f,", code[j].arg.lower()): break
        e = effect(code[j].op, code[j].arg)
        if not e or (e[0] | e[1]) & set("BF") or len(mid) > 1: return None
        mid.append(j)
    if "F" in after[j] or any(isop[k] is False for k in mid): return None
    u = code[j].op.lower(); m = re.sub(r"(^|\[)f,", r"\1b,", code[j].arg.lower()); r = m.strip("[]").split(",")[1]; plain = [(code[k].op, code[k].arg) for k in mid]
    eff = effect(code[j].op, m); setsB = "B" in eff[1]
    if u in ("stb", "std", "addb", "addd", "subb", "subd"):
        if "X" in after[j] or r == "x": return None
        if u in ("addd", "subd") and m[0] == "[": return None
        return j, [("stb", "<T9"), ("ldb", l.arg)] + plain + [("leax", f"b,{r}"), ("ldb", "<T9"), (u, ",x")]
    if setsB or "B" not in after[j]: return j, [("ldb", l.arg)] + plain + [(u, m)]
    if after[j] & set("nzv") and u not in ("leau", "leas"):
        if r == "s" or any("s" in code[k].arg for k in mid): return None
        return j, [("pshs", "b"), ("ldb", l.arg)] + plain + [(u, m), ("puls", "b")]
    return j, [("stb", "<T9"), ("ldb", l.arg)] + plain + [(u, m), ("ldb", "<T9")]
count = 0; i = 0; run = False
def put(label, op, arg="", note=""): result.append(f"{label:<7} {op:<7} {arg:<19} {note}".rstrip())
while i < N:
    l = code[i]; o = l.op.lower()
    if isop[i]:
        inrun = i in taken and o == "lbra"
        if inrun != run: put("", "pragma", "noautobranchlength" if inrun else "autobranchlength"); run = inrun
        s = simple(i); t = None
        if s:
            j, t = s
            if verbose: print(l.where, l.op, l.arg, "..", code[j].op, code[j].arg)
            i = j
        elif o == "next" or o == "nexte": t = [("ldx", ",y+"), ("stx", "<J+3"), ("jmp", "<J")]
        elif o == "sys": t = [("swi2", ""), ("fcb", l.arg)]
        else:
            try: t = translate(i)
            except No as e: errors.append(f"{l.where}: {l.op} {l.arg}: {e}"); t = []
        ix = o not in NOIDX and re.match(r"\[?([abd]),", l.arg.lower())      # an index of A, B or D must still be what it was
        if t and ix:
            for k, (x, y) in enumerate(t):
                if y == l.arg and any(re.match(r"(ld|clr|tfr|puls|add|sub|and|or|lsr|asl|rol|ror|com|neg)", u) and (u[-1] in R16[ix[1]].lower() + ix[1] or v.lower() in ("d", "a", "b")) for u, v in t[:k]): errors.append(f"{l.where}: {l.op} {l.arg}: its index is lost")
        if t is None: put(l.label, l.op, l.arg)
        elif not t:
            count += 1
            if l.label: put(l.label, "equ", "*")
        else:
            count += 1
            for k, (x, y) in enumerate(t): put(l.label if not k else "", x, y, f"{l.op} {l.arg}" if not k else "")
    else:
        if l.note.startswith("9: end") or o in ("emod", "end") or l.note.startswith("9: run"): result.append("*RUN*")
        if l.op or l.label: put(l.label, l.op, l.arg)
    i += 1
# ------------------------------------------------------------------------------------------------------------------ what it calls
RUN = {"mulu9": """* D * T8 without signs: D and W9. T8 and T9 (what D was) stay, and X, Y, U
mulu9   std     <T9
        lda     <T8+1
        mul
        std     <W9
        lda     <T9
        ldb     <T8
        mul
        std     <P9
        lda     <T9
        ldb     <T8+1
        mul
        addb    <W9
        adca    #0
        pshs    d
        lda     <T9+1
        ldb     <T8
        mul
        addd    ,s++
        stb     <W9
        tfr     a,b
        lda     #0
        adca    #0
        addd    <P9
        rts
""", "muls9": """* with signs
muls9   bsr     mulu9
        tst     <T9
        bpl     ms91
        subd    <T8
ms91    tst     <T8
        bpl     ms92
        subd    <T9
ms92    tsta
        rts
""", "divq9": """* D and W9, not negative, by T8, more than D is: W9, and D is what is left. X, Y, U stay
divq9   pshs    x
        ldx     #16
dq91    asl     <W9+1
        rol     <W9
        rolb
        rola
        bcs     dq92
        cmpd    <T8
        blo     dq93
dq92    subd    <T8
        inc     <W9+1
dq93    leax    -1,x
        bne     dq91
        puls    x,pc
""", "divd9": """* D, not negative, by T8, a byte: B, and A is what is left
divd9   pshs    x
        ldx     #8
dd91    aslb
        rola
        bcs     dd92
        cmpa    <T8
        blo     dd93
dd92    suba    <T8
        incb
dd93    leax    -1,x
        bne     dd91
        puls    x,pc
"""}
if "muls9" in need_run or any("mulu9" in l.arg for l in code): need_run.add("mulu9")
for x in ("muls9", "divq9", "divd9"):
    if any(x == l.arg for l in code): need_run.add(x)
if "muls9" in need_run: need_run.add("mulu9")
def tfm(t):
    if len(t) == 3:
        what, at = ("the byte that S points to", "4,s") if t[0] == "s" else (f"the byte at {t[0].upper()}", "," + t[0]); to = t[1]; n = {"yxp": "tf", "sup": "ts"}.get(t, "tf" + t)
        return f"""* {what}, W times to {to.upper()}
tfm_{t} pshs    d
        lda     {at}
        tfr     a,b
        lsr     <W9
        ror     <W9+1
        bcc     {n}1
        sta     ,{to}+
{n}1     inc     <W9
        tst     <W9+1
        beq     {n}3
{n}2     std     ,{to}++
        dec     <W9+1
        bne     {n}2
{n}3     dec     <W9
        bne     {n}2
        puls    d,pc
"""
    r, s = t[0], t[2]; n = "tf" + t; mi = t[1] == "m"
    one = [f"        lda     ,{r}+", f"        sta     ,{s}+"] if not mi else [f"        lda     ,{r}", f"        leaz    -1,{r}".replace("leaz", "lea" + r), f"        sta     ,{s}", f"        lea{s}    -1,{s}"]
    two_ = [f"        ldd     ,{r}++", f"        std     ,{s}++"] if not mi else [f"        ldd     -1,{r}", f"        lea{r}    -2,{r}", f"        std     -1,{s}", f"        lea{s}    -2,{s}"]
    return "\n".join([f"* W bytes from {r.upper()} to {s.upper()}, " + ("down" if mi else "up"), f"tfm_{t} pshs    d", "        lsr     <W9", "        ror     <W9+1", f"        bcc     {n}1"] + one +
        [f"{n}1  inc     <W9", "        tst     <W9+1", f"        beq     {n}3"] + [f"{n}2  equ     *"] + two_ + ["        dec     <W9+1", f"        bne     {n}2", f"{n}3  dec     <W9", f"        bne     {n}2", "        puls    d,pc", ""])
for l in code:
    if l.arg.startswith("tfm_"): need_tfm.add(l.arg[4:])
run_text = "".join(RUN[k] for k in ("mulu9", "muls9", "divq9", "divd9") if k in need_run) + "".join(tfm(t) for t in sorted(need_tfm))
def size(l):
    """at most so many bytes"""
    m = re.match(r"^([\w@$?.]*)\s+(\S+)\s*(.*)$", l)
    if not m or l[0] == "*": return 0
    o = m[2].lower(); a = split(l)[2]
    if o in ("equ", "org", "error", "pragma", "endc", "mod", "emod", "end", "else", "macro") or o.startswith("if"): return 0
    if o == "fcb": return len(a.split(","))
    if o == "fdb": return 2 * len(a.split(","))
    if o == "fqb": return 4 * len(a.split(","))
    if o in STR: return len(a) - 2
    if o in ("rmb", "zmb", "fill"): return 200
    if o in NOARG: return 1
    if o in ("tfr", "exg", "pshs", "puls", "pshu", "pulu", "orcc", "andcc"): return 2
    if o == "swi2": return 2
    t, off, r, auto = operand(a); p = 2 if o in ("ldy", "sty", "cmpd", "cmpy", "cmpu", "cmps", "lds", "sts") else 1
    if t == "imm": return p + (2 if o[-1] in "dxyus" and o not in ("adds",) else 1)
    if t == "dp": return p + 1
    if t == "idx" and (not off or off.lower() in ("a", "b", "d")): return p + 1
    if t == "idx" and re.fullmatch(r"-?\d+(\+\d+)?", off): return p + (1 if -16 <= eval(off) < 16 else 2 if -128 <= eval(off) < 128 else 3)
    return p + 3 if t in ("idx", "ind") else p + 2
def branches(res):
    """each branch as short as it can be; those of a row of lbra's stay long"""
    row = False; br = {}; place = {}
    for i, l in enumerate(res):
        m = re.match(r"^([\w@$?.]*)\s+(\S+)\s+(\S+)", l)
        if m and m[2] == "pragma": row = m[3].startswith("no")
        w = re.match(r"^([\w@$?.]+)", l)
        if w: place[w[1]] = i
        if m and (m[2][1:] if m[2][0] == "l" else m[2]) in list(BR) + ["bsr"] and not row and m[3] != "*+4": br[i] = (m[2][1:] if m[2][0] == "l" else m[2], m[3].lstrip("<"))
    for i, l in enumerate(res):                     # (another name)
        m = re.match(r"^(\S+)\s+equ\s+([A-Za-z_]\w*)\s*$", l)
        if m and m[2] in place: place[m[1]] = place[m[2]]
    n = [size(l) for l in res]; long_ = {i: 3 if b in ("bra", "bsr") else 4 for i, (b, a) in br.items()}
    for i in br: n[i] = long_[i]
    more = True
    while more:
        more = False; w = [0]
        for x in n: w.append(w[-1] + x)
        for i, (b, a) in br.items():
            if n[i] != 2 and a in place and -126 <= w[place[a]] - w[i + 1] <= 126: n[i] = 2; more = True
    out = []
    for i, l in enumerate(res):
        if l.split()[:1] == ["pragma"]: continue
        if i in br:
            m = re.match(r"^([\w@$?.]*)(\s+)(\S+)(.*)$", l); l = f"{m[1]:<7} {('l' if n[i] != 2 else '') + br[i][0]:<7} {m[4].strip().lstrip('<')}"
        out.append(l)
    return out
text = "\n".join(result) + "\n"
if "*RUN*" in text: text = text.replace("*RUN*\n", run_text, 1).replace("*RUN*\n", "")
else: text += run_text
if verbose:
    for i in ops:
        if kind[i][0] == "ret" and not back.get(i): print("returns to who knows where:", code[i])
if "-L" in os.environ.get("TO9", ""):
    for x in os.environ["TO9"].split()[1:]: print(x, "live after:", "".join(sorted(set().union(*(live[j] for j in callers.get(first(at[x]), set()))))) if x in at else "?")
text = "\n".join(branches(text.split("\n")))
if errors: sys.exit("\n".join(errors) + f"\nto9.py: {len(errors)} of {count} cannot be done")
open(out, "w", encoding="latin-1").write(text)
print(f"{os.path.basename(out)}: {count} instructions of the 6309's")

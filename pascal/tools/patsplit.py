#!/usr/bin/env python3
"""patsplit.py IN OUT: the Pascal Acceptance Test for crun, where a routine must fit into a page of 7.5K: its main program, 2,800 lines
in one piece, becomes procedures of some 25 lines. What a for statement counts with must be local to its block (ISO 7185, 6.8.3.9), so each
procedure has such variables of its own, fori for i. The part with the gotos stays in the main program, as
their labels are declared there."""
import re, sys

text = open(sys.argv[1], encoding="latin-1").read()
at = text.rindex("\nbegin", 0, text.index("writeln('***************');")) + 1
head, main = text[:at], text[at + 5:]
main, whole = re.subn(r"\bif testfile then begin\b", "", main, count=1)            # (a constant, true, around a third of it)
TOKEN = re.compile(r"\{.*?(?:\}|\*\))|\(\*.*?(?:\*\)|\})|'(?:[^'\n]|'')*'|[A-Za-z]\w*|\n|.", re.S)
strip = re.compile(r"\{.*?(?:\}|\*\))|\(\*.*?(?:\*\)|\})|'(?:[^'\n]|'')*'", re.S)

# the types of the program's own variables
decl = strip.sub(" ", head); first = re.search(r"\n(?:procedure|function)\b", decl)
kind = {}
for names, t in re.findall(r"(?:^|;|\bvar\b)\s*([\w\s,]+?)\s*:\s*([^;:]+)(?=;)", decl[re.search(r"\nvar\b", decl).start():first.start()]):
    for n in re.sub(r"^\s*var\b", "", names).split(","): kind.setdefault(n.strip().lower(), t.strip())

# an enumeration without a name gets one, so that a counter can have the same type
new = []
for t in dict.fromkeys(t for t in kind.values() if re.fullmatch(r"\(\s*\w[\w\s,]*\)", t)):
    where = re.search(r":\s*" + re.escape(t).replace(r"\ ", r"\s*").replace(",", r"\s*,\s*"), head)
    if where:
        n = f"listed{len(new)}"; new.append(f"{n} = {t};"); head = head[:where.start()] + ": " + n + head[where.end():]
        for v in kind: kind[v] = n if kind[v] == t else kind[v]
head = re.sub(r"\nvar\b", lambda m: "\n" + "\n".join(new) + m[0], head, count=1)

pieces, now, depth, lines, end = [], [], 0, 0, False
for t in TOKEN.findall(main):
    w = t.lower()
    if w in ("begin", "case", "repeat"): depth += 1
    elif w == "until": depth -= 1
    elif w == "end":
        if depth == 0 and whole: whole = 0; continue
        if depth == 0: end = True; break
        depth -= 1
    now.append(t); lines += t.count("\n")
    if t == ";" and depth == 0 and lines >= 25: pieces.append("".join(now)); now = []; lines = 0
pieces.append("".join(now)); assert end

def counting(p):
    "p with the counter of each for renamed in it, up to the end of its statement; and which there are"
    ts = TOKEN.findall(p); have = {}; k = 0
    while k < len(ts):
        if ts[k].lower() == "for":
            v = next(t for t in ts[k + 1:] if not t.isspace()).lower(); d = 0; have[v] = 1
            for n in range(k + 1, len(ts)):
                w = ts[n].lower()
                if w in ("begin", "case", "repeat"): d += 1
                elif w in ("end", "until"): d -= 1
                if d < 0 or (w == ";" and d == 0): break
                if w == v: ts[n] = "for" + v
        k += 1
    return "".join(ts), have

out, calls, own = [], [], {}
for k, p in enumerate(pieces):
    p, have = counting(p); bare = strip.sub(" ", p)
    if re.search(r"\bgoto\b|(?:^|;)\s*\d+\s*:", bare): own.update(have); calls.append(p.rstrip().rstrip(";") + ";\n"); continue
    out.append(f"procedure part{k};\n" + ("var\n" + "".join(f"   for{v}: {kind[v]};\n" for v in have) if have else "") + "begin\n" + p + "\nend;\n\n")
    calls.append(f"   part{k};\n")
head = re.sub(r"\nvar\b", lambda m: m[0] + "".join(f"\n   for{v}: {kind[v]};" for v in own), head, count=1)
open(sys.argv[2], "w", encoding="latin-1").write(head + "".join(out) + "begin\n" + "".join(calls) + "end.\n")

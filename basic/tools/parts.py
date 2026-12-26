#!/usr/bin/env python3
"""parts.py BC.PAS BASIC.PAS DIR... -- makes the compiler of basic from that of bc.
What stands in bc.pas between {<name} and {name>} is replaced by the same of basic.pas;
a line {+file} there is that file, from one of the directories. Names that the assembler
has, too, are changed in its files."""
import os, re, sys
OWN = {n: "a" + n for n in "nlab cur line mark room linemax near word".split()}

def include(m, dirs):
    f = next(d + "/" + m[1] for d in dirs if os.path.exists(d + "/" + m[1]))
    t = open(f).read()
    if "/asm/" in f: t = re.sub(r"\b(%s)\b" % "|".join(OWN), lambda m: OWN[m[1]], t)
    return re.sub(r"(?m)^\{\+(\S+)\}$", lambda m: include(m, dirs), t.rstrip("\n"))

SECTION = r"(?ms)^\{<(\w+)\}\n(.*?)^\{\1>\}\n"
bc, basic = open(sys.argv[1]).read(), open(sys.argv[2]).read()
new = {m[1]: m[2] for m in re.finditer(SECTION, basic)}
def section(m):
    assert m[1] in new, "no section " + m[1]
    return re.sub(r"(?m)^\{\+(\S+)\}$", lambda m: include(m, sys.argv[3:]), new.pop(m[1]))
out = re.sub(SECTION, section, bc)
assert not new, "not in bc.pas: " + " ".join(new)
print(out, end="")

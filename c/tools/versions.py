#!/usr/bin/env python3
"""versions.py [-w]: is crun still what its version numbers say? (tools/build.sh asks.)

A program works with a crun that has its instructions, and memory laid out as its native code and assembler expect. engine/versions.txt
has a sum of these for each version of programs (FVER in engine/defs.asm), and one of crunlib for each LIBVER. If they are others now, raise the
number (for programs: in src/c3.c and ../pascal/tools/pasm.py, too) and add the new line with -w. An instruction added at the
end needs a new FVER as well, for a program may use it; the ones before must stay, for crun runs the older programs."""
import hashlib, os, re, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
def text(p): return open(p, encoding="latin-1").read()
def fail(s): sys.exit("versions.py: " + s)
defs = text("engine/defs.asm")
fver = re.search(r"^FVER\s+equ\s+'(\S)", defs, re.M)[1]
libver = int(re.search(r"^LIBVER\s+equ\s+(\d+)", defs, re.M)[1])
codes = [" ".join(l.split()) for l in text("engine/pcode.txt").splitlines() if l.strip() and l[0] != "#"]
places = []
for l in re.sub(r"(?ms)^ +ifdef +M6809$.*?^ +(else$(.*?)^ +)?endc$", lambda m: m[2] or "", text("../engine/defs.asm") + defs).splitlines():        # (a 6809's is another matter)
    w = l.split()
    if l[:1] == "*" or not w: continue
    if l[0].isspace(): w = w[:2] if w[0] in ("ifdef", "ifndef", "org") else w[:1] if w[0] in ("else", "endc") else None
    else: w = w[:3]
    if w and w[0] not in ("FVER", "LIBVER", "ERRSIZE") and w[1:2] != ["macro"]: places.append(" ".join(w))
def short(b): return hashlib.sha256(b).hexdigest()[:16]
lib = open("build/crunlib", "rb").read()
if int.from_bytes(lib[:2], "big") != libver: fail("crunlib does not begin with LIBVER")
for f, want in ("src/c3.c", '"ccP%s"' % fver), ("../pascal/tools/pasm.py", 'b"ccP%s"' % fver):
    if want not in text(f): fail("%s does not write %s" % (f, want))
now = {"program " + fver: "%d %s %s" % (len(codes), short("\n".join(codes).encode()), short("\n".join(places).encode())),
       "crunlib %d" % libver: short(lib[2:7680].rstrip(b"\0"))}      # (what is behind the page has FVER)
p = "engine/versions.txt"; have = {}
for l in text(p).splitlines() if os.path.exists(p) else []:
    if l.strip() and l[0] != "#": w = l.split(); have[" ".join(w[:2])] = " ".join(w[2:])
for k, v in now.items():
    if k not in have:
        if "-w" not in sys.argv: fail("%s is not in %s: tools/versions.py -w adds it" % (k, p))
        open(p, "a").write("%s %s\n" % (k, v))
    elif have[k] != v: fail("%s is not what it was (%s, now %s): a new number is needed, see tools/versions.py" % (k, have[k], v))

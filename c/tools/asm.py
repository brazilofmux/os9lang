#!/usr/bin/env python3
"""Makes an object file for c3 of functions in assembler: asm.py [-9] file.asm file.o     (-9: for a 6809)

In the file "func name" begins a function, and it goes on to the next one; what stands before the first is read before each
(constants, macros). So labels belong to one function. func.inc says what there is besides. Each is assembled twice, for two
addresses: nobody knows where a page of code will be, so the code must be the same.

Needs lwasm; if there is none here, podman and the container that ASM_IMAGE names, or localhost/cmoc:latest.
c2.c says what is in such a file."""
import os, re, shutil, subprocess, sys, tempfile

def fail(what): sys.exit("asm: " + what)
a = sys.argv[1:]; nine = "-9" in a; a = [x for x in a if x != "-9"]
if len(a) != 2: sys.exit(__doc__)
name, out = a; base = os.path.basename(name); here = os.path.dirname(os.path.abspath(__file__))
try: lines = open(name, encoding="latin-1").read().replace("\r\n", "\n").replace("\r", "\n").split("\n")
except OSError as e: fail(f"cannot open {name}")
start = [(k, m[1]) for k, l in enumerate(lines) if (m := re.match(r"\s+func\s+([A-Za-z_]\w*)(\s|$)", l))]
if not start: fail(f"{base}: no function: a line with func and its name begins one")
names = [n for _, n in start]
for n in names:
    if names.count(n) > 1: fail(f"{base}: {n} is there twice")
d = tempfile.mkdtemp()
try:
    shutil.copy(here + "/func.inc", d); n = len(names); run = []
    local = shutil.which("lwasm"); top, src = (d, os.path.dirname(os.path.abspath(name))) if local else ("/w", "/src")
    for k, (at, _) in enumerate(start):
        end = start[k + 1][0] if k + 1 < n else len(lines)
        # the other functions become empty lines: so an error's line is the file's
        own = lines[:start[0][0]] + [""] * (at - start[0][0]) + ["        c_func"] + lines[at + 1:end]
        os.mkdir(f"{d}/{k}"); open(f"{d}/{k}/{base}", "w", encoding="latin-1").write("\n".join(own) + "\n")
        for p in (0, 1):
            open(f"{d}/{k}/{p}.a", "w").write(f"        org     ${p * 0x2345:04X}\n        include func.inc\n        include {k}/{base}\n")
            run.append(f"lwasm {'-9 -DM6809' if nine else '-3'} -f raw --pragma=nodollarlocal -I '{top}' -I '{src}' -o {k}/{p}.o -l{k}/{p}.l {k}/{p}.a 2>{k}/{p}.e")
    open(d + "/go", "w").write("cd " + top + "\n" + "\n".join(run) + "\ntrue\n")
    cmd = ["sh", d + "/go"] if local else ["podman", "run", "--rm", "--user", "0:0", "-v", d + ":/w", "-v", os.path.dirname(os.path.abspath(name)) + ":/src:ro", os.environ.get("ASM_IMAGE", "localhost/cmoc:latest"), "sh", "/w/go"]
    try: r = subprocess.run(cmd, capture_output=True, text=True)
    except OSError: fail("there is neither lwasm nor podman")
    if r.returncode: fail("lwasm does not run: " + r.stderr.strip())
    code = []; bad = []
    for k, f in enumerate(names):
        said = open(f"{d}/{k}/0.e", encoding="latin-1").read()
        if said or not os.path.exists(f"{d}/{k}/0.o"):
            bad += re.findall(r"^(.*(?:ERROR|WARNING).*)$", said.replace(f"{k}/{base}", base), re.M) or [said.strip() or f"{f}: nothing came of it"]; continue
        b, c = (open(f"{d}/{k}/{p}.o", "rb").read() for p in (0, 1))
        if b != c:
            # the listing: address, bytes, file and line
            p, q = ([l for l in open(f"{d}/{k}/{p}.l", encoding="latin-1").read().split("\n")] for p in (0, 1))
            where = [int(re.search(r":(\d+)", l)[1]) for l, m in zip(p, q) if l[5:21] != m[5:21] and re.search(r":(\d+)", l)]
            bad.append(f"{base}({where[0] if where else start[k][0] + 1}) : ERROR : {f}: the address of a label is not known here: leax label,pcr, lbsr and lbra find it")
        if len(b) > 7680: bad.append(f"{base}: {f} has {len(b)} bytes, more than a page's 7680")
        code.append(b)
    if bad: print("\n".join(dict.fromkeys(bad)), file=sys.stderr); sys.exit(1)
    w = lambda *v: b"".join(x.to_bytes(2, "big") for x in v)
    at = 8; index = w(n, 0, 0)
    for k, (f, b) in enumerate(zip(names, code)):
        index += w(k + 1) + b"\x21" + w(len(b), 0, 0) + at.to_bytes(4, "big") + w(0) + f.encode() + b"\0"; at += len(b)
    index += w(0) + b"".join(b"P" + w(k + 1) + f.encode() + b"\0" for k, f in enumerate(names)) + b"\0"
    open(out, "wb").write(b"ccO1" + at.to_bytes(4, "big") + b"".join(code) + index)
finally: shutil.rmtree(d)

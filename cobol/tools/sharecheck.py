"""For sharetest.sh: is in the tables what the programs say they did?   sharecheck.py NUMBER FOLDER"""
import os, re, struct, subprocess, sys
k, d = sys.argv[1:]; os.chdir(d); bad = []
def text(f): return open(f, errors="replace").read().replace("\r", "\n").strip() if os.path.exists(f) else ""
def table(f):
    b = open(f, "rb").read(); n, h, l = struct.unpack("<IHH", b[4:12]); return [b[h + i * l:h + i * l + l] for i in range(n)], n * l + h <= len(b)
if not os.path.exists("done.x"): bad.append("not finished")
did = []
for i in range(1, 6):
    t = text(f"o{i}"); m = re.search(r"did((?:\s+-?\d+){6})", t); did.append(list(map(int, m[1].split())) if m else [0] * 6)
    if not m or len(t.split("\n")) > 1 or text(f"e{i}"): bad.append(f"{i} says {t[:200]!r} {text(f'e{i}')[:100]!r}")
if text("o0") or text("e0"): bad.append("setup: " + text("o0") + text("e0"))
try:
    a, whole = table("acc.dbf"); n, _ = table("num.dbf"); live = [r for r in a if r[:1] != b"*"]; f = lambda r, i, l: int(r[i:i + l])
    num = [sum(x[j] for x in did) for j in range(6)]
    has = [sum(f(r, 18, 5) for r in live), len(live) - 40, sum(f(r, 11, 7) for r in live) - 4000, sum(f(r, 1, 5) for r in n)]
    if has != num[:4]: bad.append(f"the table has {has}")
    if not whole: bad.append("the file is too short")
    if num[5]: bad.append("somebody saw a bad record")
    if any(f(r, 11, 7) + f(r, 18, 5) != f(r, 23, 8) for r in live): bad.append("a bad record")
    if len({r[1:5] for r in live}) != len(live): bad.append("a key twice")
    p = subprocess.run([sys.executable, os.environ["HERE"] + "/../xbase/tools/indexcheck.py", "-q", "acc.ndx", "acc1.ndx"], capture_output=True, text=True)
    if p.returncode or p.stdout: bad.append("trees: " + (p.stdout + p.stderr)[:300])
    for name, key in (("acc.ndx", lambda r: struct.pack("<d", float(r[1:5]))), ("acc1.ndx", lambda r: r[5:11])):
        b = open(name, "rb").read(); root, pages = struct.unpack("<II", b[:8]); ln, size = b[12], b[18]; got = {}
        def walk(no):
            q = b[no * 512:no * 512 + 512]; c = q[0]
            for i in range(c + 1):
                e = q[4 + i * size:4 + i * size + size]
                if len(e) < 8: break
                down, rec = struct.unpack("<II", e[:8])
                if down: walk(down)
                elif i < c: got[rec] = e[8:8 + ln]
        walk(root)
        if any(got.get(i + 1) != key(r) for i, r in enumerate(a)): bad.append("not every record is in " + name)
except Exception as e: bad.append(repr(e))
print(k, "FAIL" if bad else "ok", "did", num[:4] if did else "", "refused", sum(x[4] for x in did), *bad)

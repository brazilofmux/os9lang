#!/usr/bin/env python3
"""samefiles.py FOLDER: for tools/dbase.sh: what dBASE (theirs/) and we (ours/, out.ours) printed and left behind"""
import glob, os, struct, sys
d = sys.argv[1]; name = os.path.basename(d); bad = []
def words(t):
    o = []
    for w in t.replace("\r", "").split():
        try: o.append(float(w))
        except ValueError: o.append(w)
    return o
def lines(f): return [words(l) for l in open(f, encoding="latin1").read().rstrip("\x1a").split("\n")] if os.path.exists(f) else []
def table(b):
    n, h, l = struct.unpack("<IHH", b[4:12]); fs = [(b[k:k + 12].split(b"\0")[0], b[k + 11:k + 12], b[k + 16], b[k + 17]) for k in range(32, h - 32, 32)]
    return fs, [b[h + i * l + 1:h + i * l + l] for i in range(n)]        # (without the mark: SORT clears it, as in Clipper)
def tree(b):
    root, pages = struct.unpack("<II", b[:8]); ln, most, num, size = b[12], b[14], b[16], b[18]; out = []; used = set()
    def walk(no):
        assert 0 < no < pages and no not in used, f"page {no}"; used.add(no); p = b[no * 512:no * 512 + 512]; n = p[0]
        e = lambda i: struct.unpack("<II", (p + bytes(8))[4 + i * size:12 + i * size]); k = lambda i: p[12 + i * size:12 + i * size + ln]
        if e(0)[0]:
            for i in range(n + 1): walk(e(i)[0])
        else: out.extend((struct.unpack("<d", k(i))[0] if num else k(i), e(i)[1]) for i in range(n))
    walk(root); return out
a, b = lines(d + "/theirs/OUT.TXT"), lines(d + "/out.ours")
flat = lambda x: [w for l in x for w in l]                   # (a long line is broken in different places)
def close(x, y): return x == y or isinstance(x, float) and isinstance(y, float) and abs(x - y) < 1e-6
if len(flat(a)) != len(flat(b)) or not all(map(close, flat(a), flat(b))):
    i = next((i for i in range(min(len(a), len(b))) if a[i] != b[i]), min(len(a), len(b))); s = lambda x: " ".join(map(str, x[i]))[:110] if i < len(x) else "(end)"
    bad.append(f"printed, line {i} of {len(a)}:\n    theirs {s(a)}\n    ours   {s(b)}")
for ext, what in (("dbf", table), ("ndx", tree)):
    get = lambda x: {os.path.basename(f).lower(): f for f in glob.glob(f"{d}/{x}/*") if f.lower().endswith(ext)}
    x, y = get("theirs"), get("ours")
    if set(x) != set(y): bad.append(f"files: {sorted(set(x) ^ set(y))}")
    for f in sorted(set(x) & set(y)):
        try: p, q = what(open(x[f], "rb").read()), what(open(y[f], "rb").read())
        except AssertionError as e: bad.append(f"{f}: {e}"); continue
        if p != q: bad.append(f"{f} differs")
print(name, "same" if not bad else "; ".join(bad))

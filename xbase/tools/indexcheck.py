#!/usr/bin/env python3
"""indexcheck.py [-q] FILE.ndx ...: walks each tree: order, separators, pages that are used twice or empty"""
import struct, sys
def check(name):
    d = open(name, "rb").read(); root, pages = struct.unpack("<II", d[:8]); ln, _, most, _, num, _, size = [d[i] for i in range(12, 19)]
    uniq = d[23]; seen = set(); keys = []
    assert len(d) >= pages * 512, "file is too short"; assert size % 4 == 0 and size >= ln + 8 and most == 504 // size, "header"
    conv = (lambda b: struct.unpack("<d", b)[0]) if num else bytes
    def walk(no, depth):
        assert 0 < no < pages and no not in seen, f"page {no}"; seen.add(no)
        p = d[no * 512:no * 512 + 512]; n = struct.unpack("<I", p[:4])[0]; assert n <= most, f"{n} keys in page {no}"
        e = lambda i: struct.unpack("<II", p[4 + i * size:12 + i * size]) + (conv(p[12 + i * size:12 + i * size + ln]),)
        if e(0)[0] == 0:
            assert n or no == root, f"empty leaf {no}"
            for i in range(n): b, r, k = e(i); assert b == 0 and r > 0, f"entry {i} in leaf {no}"; keys.append((k, r))
            return {depth}
        assert n, f"no key in {no}"; ds = set()
        for i in range(n + 1):
            a = len(keys); ds |= walk(struct.unpack("<I", p[4 + i * size:8 + i * size])[0], depth + 1)
            if i < n: assert e(i)[1] == 0 and all(k <= e(i)[2] for k, _ in keys[a:]), f"separator {i} in {no}"
            if i: assert all(k >= e(i - 1)[2] for k, _ in keys[a:]), f"separator {i-1} in {no}: too large"
        return ds
    ds = walk(root, 1); assert len(ds) == 1, "leaves at different depths"
    assert all(a[0] <= b[0] for a, b in zip(keys, keys[1:])), "order"
    assert len({r for _, r in keys}) == len(keys), "a record twice"
    if uniq: assert len({k for k, _ in keys}) == len(keys), "not unique"
    return f"{len(keys)} keys, {len(seen)} of {pages - 1} pages, depth {max(ds)}"
bad = 0
for n in [a for a in sys.argv[1:] if a != '-q']:
    try: s = check(n); print(n, s) if "-q" not in sys.argv else 0
    except AssertionError as x: print(n, "BAD:", x); bad = 1
sys.exit(bad)

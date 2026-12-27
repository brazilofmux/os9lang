#!/usr/bin/env python3
"""memocheck.py TABLE.dbf ...: are the memos of a table as they should be: inside the file, ended, none in the place of another?"""
import struct, sys
bad = 0
for name in sys.argv[1:]:
    b = open(name, "rb").read(); n, h, l = struct.unpack("<IHH", b[4:12]); at = 1; memo = []
    for k in range((h - 33) // 32):
        f = b[32 + 32 * k:64 + 32 * k]
        if f[11:12] == b"M": memo.append((at, f[16]))
        at += f[16]
    if not memo: continue
    t = open(name[:-4] + ".dbt", "rb").read(); free = struct.unpack("<I", t[:4])[0]; used = {}
    if b[0] != 0x83: print(name, "first byte", b[0]); bad = 1
    for r in range(n):
        for at, w in memo:
            s = b[h + r * l + at:][:w].strip()
            if not s: continue
            k = int(s); e = t.find(b"\x1a\x1a", k * 512)
            if k < 1 or e < 0 or (e + 1) // 512 >= free: print(name, "record", r + 1, "block", k, "end", e, "free", free); bad = 1; continue
            for x in range(k, (e + 1) // 512 + 1):
                if x in used: print(name, "record", r + 1, "and", used[x], "share block", x); bad = 1
                used[x] = r + 1
sys.exit(bad)

#!/usr/bin/env python3
"""samescreens.py THEIRS OURS [N]: two files with the screen and the cursor before each key; where do they differ first?"""
import sys
box = str.maketrans({**{c: "+" for c in "╔╗╚╝╦╩╠╣╬┌┐└┘├┤┬┴┼"}, "═": "=", "─": "-", "║": "|", "│": "|"})
def read(f):
    out = []
    for b in open(f, encoding="utf8", errors="replace").read().split("== ")[1:]:
        l = b.split("\n"); w = l[0].split(); i = next((i for i, x in enumerate(l) if i and x.startswith("-- ")), len(l))
        key = next((x[7:] for x in l[i:] if x.startswith("-- key")), "end")
        s = [x.translate(box).rstrip() for x in l[1:i]][:25]
        if len(s) > 6 and s[1].startswith("+==") and s[6].startswith("+=="): s[1:7] = ["(help)"] * 6           # it says other keys here
        s = [x.replace("|<C:>|", "|    |") if x.strip() != "View and edit fields." else "" for x in s]     # (we show it again at once after a message)
        out.append(((int(w[2]) - 1, int(w[3]) - 1), s, key))
        if any(x.startswith("Press any key to c") for x in out[-1][1]): out[-1][1][0] = ""; break  # the program's end (dBASE shows Ins again there)
    return out
a, b = read(sys.argv[1]), read(sys.argv[2])
for i in range(max(len(a), len(b))):
    if i >= len(a) or i >= len(b): print(f"DIFFER at key {i + 1}: only {'ours' if i >= len(a) else 'theirs'} goes on"); break
    (c, s, k), (d, t, _) = a[i], b[i]; t = t + [""] * (len(s) - len(t))
    if c != d or s != t:
        print(f"DIFFER at key {i + 1}, after {' '.join(x[2] for x in a[max(0, i - 6):i])}: cursor {c} {d}")
        if i: print("    before   ", *[f"{n}: {x}" for n, x in enumerate(a[i - 1][1]) if n < len(t) and s[n] != t[n]][:4], sep="\n      ")
        for n in range(len(s)):
            if s[n] != t[n]: print(f"    theirs {n:2} |{s[n]}|\n    ours      |{t[n]}|")
        break
else: print(f"same, {len(a)} keys")

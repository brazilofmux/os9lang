#!/usr/bin/env python3
"""Turn a text file into Forth blocks and back.
   blocks.py pack TEXT BLOCKS     16 lines of up to 64 characters a block;
                                  a form feed line starts the next block
   blocks.py unpack BLOCKS TEXT"""
import sys

def pack(text):
    blocks, now = [], []
    for n, line in enumerate(text.expandtabs().split("\n"), 1):
        if line == "\f" or len(now) == 16:
            blocks.append(now); now = []
            if line == "\f": continue
        if len(line) > 64: sys.exit(f"line {n} is longer than 64 characters")
        now.append(line)
    if any(now): blocks.append(now)
    return "".join("".join(l.ljust(64) for l in b).ljust(1024) for b in blocks).encode("ascii")

def unpack(data):
    out = []
    for i in range(0, len(data), 1024):
        b = data[i:i + 1024].decode("latin-1").ljust(1024)
        lines = [b[j:j + 64].rstrip() for j in range(0, 1024, 64)]
        while lines and not lines[-1]: lines.pop()
        out.append("\n".join(lines))
    return "\n\f\n".join(out) + "\n"

if len(sys.argv) != 4 or sys.argv[1] not in ("pack", "unpack"): sys.exit(__doc__)
if sys.argv[1] == "pack": open(sys.argv[3], "wb").write(pack(open(sys.argv[2], encoding="ascii").read().rstrip("\n")))
else: open(sys.argv[3], "w").write(unpack(open(sys.argv[2], "rb").read()))

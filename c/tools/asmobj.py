#!/usr/bin/env python3
"""Makes an object file for c3 of a native function in 6309 machine code: asmobj.py NAME code file.o [near]
(near: it has the second beginning for native code in the same page, 5 bytes from the first, as native.c makes it)
(c2.c says what is in such a file.)"""
import sys
name, code, out = sys.argv[1], open(sys.argv[2], "rb").read(), sys.argv[3]
w = lambda *v: b"".join(x.to_bytes(2, "big") for x in v)
assert code[2] == 0xF8 and len(code) <= 7680
s = name.encode() + b"\0"
index = w(1, 0, 0) + w(1) + (b"\x21" if len(sys.argv) > 4 else b"\1") + w(len(code), 0, 0) + (8).to_bytes(4, "big") + w(0) + s + w(0) + b"P" + w(1) + s + b"\0"
open(out, "wb").write(b"ccO1" + (8 + len(code)).to_bytes(4, "big") + code + index)
print(f"{name}: {len(code)} bytes")

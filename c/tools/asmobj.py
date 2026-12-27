#!/usr/bin/env python3
"""Makes an object file for c3 of a native function in 6309 machine code: asmobj.py NAME code file.o [near [FUNCTION]]
(near: it has the second beginning for native code in the same page, 5 bytes from the first, as native.c makes it. FUNCTION: what it calls, by jsr <NVEC+3 and three bytes that are 0)
(c2.c says what is in such a file.)"""
import sys
name, code, out = sys.argv[1], open(sys.argv[2], "rb").read(), sys.argv[3]
w = lambda *v: b"".join(x.to_bytes(2, "big") for x in v)
assert code[2] == 0xF8 and len(code) <= 7680
s = name.encode() + b"\0"; near = len(sys.argv) > 4; calls = sys.argv[5].encode() + b"\0" if len(sys.argv) > 5 else b""
refs = needs = b""
if calls:
    assert code.count(b"\x9d\xf3\0\0\0") == 1
    refs = w(code.index(b"\x9d\xf3\0\0\0") + 2, 2); needs = w(2)
k = 1 if calls else 0
index = w(1 + k, k, len(calls)) + w(1) + (b"\x21" if near else b"\1") + w(len(code), k, 0) + (8).to_bytes(4, "big") + w(k) + needs + s + w(0)
index += b"P" + w(1) + s + (b"X" + w(2) + calls if calls else b"") + b"\0"
open(out, "wb").write(b"ccO1" + (8 + len(code + refs)).to_bytes(4, "big") + code + refs + index)
print(f"{name}: {len(code)} bytes")

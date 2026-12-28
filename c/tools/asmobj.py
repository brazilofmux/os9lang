#!/usr/bin/env python3
"""Makes an object file for c3 of a native function in 6309 machine code: asmobj.py NAME code file.o [near [FUNCTION]] [var NAME]
(near: it has the second beginning for native code in the same page, 5 bytes from the first, as native.c makes it. FUNCTION: what it calls, by jsr <NVEC+3 and three bytes that are 0)
(c2.c says what is in such a file.)"""
import sys
name, code, out = sys.argv[1], open(sys.argv[2], "rb").read(), sys.argv[3]
w = lambda *v: b"".join(x.to_bytes(2, "big") for x in v)
at = []
if "var" in sys.argv:       # var NAME: this variable's address is to be added at some places; the code ends with these, and how many
    k = sys.argv.index("var"); var = sys.argv[k + 1].encode() + b"\0"; del sys.argv[k:k + 2]
    k = int.from_bytes(code[-2:], "big"); at = [int.from_bytes(code[i:i + 2], "big") for i in range(len(code) - 2 - 2 * k, len(code) - 2, 2)]; code = code[:len(code) - 2 - 2 * k]
assert code[2] == 0xF8 and len(code) <= 7680
s = name.encode() + b"\0"; near = len(sys.argv) > 4; calls = sys.argv[5].encode() + b"\0" if len(sys.argv) > 5 else b""
refs = needs = b""
if calls:
    assert code.count(b"\x9d\xf3\0\0\0") == 1
    refs = w(code.index(b"\x9d\xf3\0\0\0") + 2, 2); needs = w(2)
k = 1 if calls else 0
if at:
    assert not calls
    refs = b"".join(w(i, 2) for i in at); needs = w(2)
    index = w(2, 1, len(var)) + w(1) + (b"\x21" if near else b"\1") + w(len(code), len(at), 0) + (8).to_bytes(4, "big") + w(1) + needs + s + w(0)
    index += b"P" + w(1) + s + b"V" + w(2) + var + b"\0"
    open(out, "wb").write(b"ccO1" + (8 + len(code + refs)).to_bytes(4, "big") + code + refs + index)
    print(f"{name}: {len(code)} bytes"); sys.exit()
index = w(1 + k, k, len(calls)) + w(1) + (b"\x21" if near else b"\1") + w(len(code), k, 0) + (8).to_bytes(4, "big") + w(k) + needs + s + w(0)
index += b"P" + w(1) + s + (b"X" + w(2) + calls if calls else b"") + b"\0"
open(out, "wb").write(b"ccO1" + (8 + len(code + refs)).to_bytes(4, "big") + code + refs + index)
print(f"{name}: {len(code)} bytes")

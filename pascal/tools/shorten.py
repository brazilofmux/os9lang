#!/usr/bin/env python3
"""shorten.py: make each long branch of engine/prun.asm that build/prun.lst
shows to reach with a byte a short one. Build, run, build, until it says 0."""
import os, re
os.chdir(os.path.dirname(os.path.abspath(__file__)) + "/..")
src = open("engine/prun.asm").read().split("\n"); n = 0
for l in open("build/prun.lst", errors="replace"):
    m = re.match(r"([0-9A-F]{4}) ([0-9A-F]+) +\([^)]*prun\.asm\):(\d+)", l)
    if not m: continue
    h, k = m.group(2), int(m.group(3)) - 1
    s = re.match(r"(\w*\s+)lb([a-z]{2})(\s)(.*)", src[k])
    if not s: continue
    d = int(h[-4:], 16); d -= (d & 0x8000) << 1
    if len(h) not in (6, 8): continue
    if -120 <= d <= 120: src[k] = s.group(1) + "b" + s.group(2) + s.group(3) + s.group(4); n += 1
open("engine/prun.asm", "w").write("\n".join(src)); print(n)

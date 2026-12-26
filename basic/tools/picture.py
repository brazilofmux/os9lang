#!/usr/bin/env python3
"""A picture's sum: 320 or 640 x 199 dots (the last of the 200 rows is not seen on a CoCo 3), each
with red, green and blue as 0 to 3.
  picture.py FILE.ppm            another BASIC's screen, of 200 rows
  picture.py FILE.bmp 320|640    the emulator's, 640 x 480"""
import sys, struct, zlib
name = sys.argv[1]; b = open(name, "rb").read(); level = lambda v: (v + 42) // 85
if name.endswith(".ppm"):
    w, h = map(int, b.split(None, 4)[1:3]); at = len(b) - 3 * w * h
    dot = lambda x, y: b[at + 3 * (y * w + x):][:3]
else:
    w = int(sys.argv[2]); at = struct.unpack("<I", b[10:14])[0]; bw, bh = struct.unpack("<ii", b[18:26])
    size = struct.unpack("<H", b[28:30])[0] // 8; row = (bw * size + 3) // 4 * 4
    line = lambda y: abs(bh) - 1 - y if bh > 0 else y
    dot = lambda x, y: b[at + line(38 + 2 * y) * row + x * bw // w * size:][:3][::-1]
print(w, "%08x" % zlib.crc32(bytes(level(v) for y in range(199) for x in range(w) for v in dot(x, y))))

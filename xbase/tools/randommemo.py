#!/usr/bin/env python3
"""randommemo.py SEED LINES FOLDER: a program with a table that has memos, made in FOLDER as dBASE writes it; for tools/oracle.sh"""
import random, struct, sys
seed, lines, folder = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
r = random.Random(seed)
words = "a to the memo field table index of an old computer screen paper x yes no bolt nut washer 12 7.5 end, start. (and) so".split()
def text(n):
    s = ""
    while len(s) < n:
        s += r.choice(words) + ("\r\n" if r.random() < .08 else " " if r.random() < .95 else "  ")
    return s[:n].rstrip()                       # (blanks at the end: MEMOLINE differs)
memos, recs, block = b"", b"", 1
n = r.randint(1, 6)
for i in range(n):
    s = text(r.choice([0, 5, 40, 250, 509, 510, 511, 512, 700, 1022, 3000])).encode()
    recs += b" " + (b"r%d" % i).ljust(4) + (b"%10d" % block if s else b" " * 10)
    if s: m = s + b"\x1a\x1a"; k = (len(m) + 511) // 512; memos += m.ljust(k * 512, b"\0"); block += k
h = struct.pack("<BBBBIHH20x", 0x83, 90, 1, 2, n, 98, 15)
for f, t, l in ((b"NAME", b"C", 4), (b"NOTE", b"M", 10)): h += f.ljust(11, b"\0") + t + b"\0" * 4 + bytes([l, 0]) + b"\0" * 14
open(folder + "/mm.dbf", "wb").write(h + b"\r\0" + recs + b"\x1a")
open(folder + "/mm.dbt", "wb").write(struct.pack("<I", block).ljust(512, b"\0") + memos)
def lit(s): return "+".join('"%s"' % x for x in s.split("\r\n")).replace("+", "+chr(13)+chr(10)+")
print("use mm")
w = lambda: r.choice([10, 17, 23, 40, 61, 79])
names = ["mm"]
for i in range(lines):
    k = r.randrange(15)
    if k < 2: print("go", r.choice(["top", "bottom", "1"]))
    elif k == 2: print("skip")
    elif k == 3: print("append blank\nreplace name with 'n%d'" % i)
    elif k in (4, 5): print("replace note with", lit(text(r.choice([0, 3, 30, 120, 230]))) or '""')
    elif k == 6: print("if len(note) < 200\nreplace note with note + %s\nendif" % lit(text(r.randint(1, 50))))
    elif k == 7: print("? %d, name, len(note), empty(note), type('note')" % i)
    elif k == 8: print("? %d, mlcount(note, %d)" % (i, w()))
    elif k in (9, 10): v = w(); print("for i = 1 to mlcount(note, %d) + 1\n? '%d [' + trim(memoline(note, %d, i)) + ']'\nnext" % (v, i, v))
    elif k == 11: print("? %d, at('%s', note), '%s' $ note, '[' + substr(note, %d, %d) + ']', left(note, 9)" % (i, r.choice(words), r.choice(words), r.choice([1, 2, 60, 500, 1020]), r.randint(1, 80)))
    elif k == 12: f = "c%d" % i; names.append(f); print("copy to %s\nuse %s" % (f, f))
    elif k == 13: print("delete\npack" if r.random() < .5 else "copy to z%d for len(note) > 100" % i)
    else: print("use %s" % r.choice(names))
print("go top\ndo while .not. eof()\n? 'end', name, len(note), upper(left(note, 60))\nfor i = 1 to mlcount(note, 50)\n? memoline(note, 50, i)\nnext\nskip\nenddo")

#!/usr/bin/env python3
"""scr.py keys FILE.keys OUT       names of keys such as <down> become what the CoCo's keyboard sends; Enter is only <enter>
   scr.py show STREAM [ANSI]       draws what a program has sent to a window of NitrOS-9's (or to an ANSI terminal): the screen before each time
                                   it is cleared and at the end, with the places that do not look like the others"""
import re, sys
KEYS = dict(up=12, down=10, left=8, right=9, enter=13, home=16, end=17, back=24, ins=22, clear=21, clearend=25, pgup=28, pgdn=26, undo=1, esc=5, f1=0xb1, f2=0xb2, f3=0xb3, f10=0xb0)
KEYS["del"] = 7
ROWS, COLS = 24, 80
def show(b, ansi):
    out = []; cells = {}; r = c = 0; look = ""; col = [None, None]; i = 0; bells = 0
    def dump():
        n = max([y for y, x in cells] + [-1]) + 1
        for y in range(n): out.append("".join(cells.get((y, x), (" ", ""))[0] for x in range(COLS)).rstrip())
        for y in range(n):
            x = 0
            while x < COLS:
                a = cells.get((y, x), (" ", ""))[1]; z = x
                while z < COLS and cells.get((y, z), (" ", ""))[1] == a: z += 1
                if a: out.append("  -- line %d, %d to %d: %s" % (y + 1, x + 1, z, a))
                x = z
    def attr(): return " ".join(sorted(look.split()) + [n + str(k) for n, k in zip(("front", "back"), col) if k is not None])
    def nl():
        nonlocal r
        if r < ROWS - 1: r += 1; return
        for k in sorted(cells):
            v = cells.pop(k)
            if k[0]: cells[k[0] - 1, k[1]] = v
    def erase(eos):
        for k in list(cells):
            if (k[0] == r and k[1] >= c) or (eos and k[0] > r): del cells[k]
    while i < len(b):
        k = b[i]; i += 1
        if k == 7: bells += 1
        elif k == 13 or (ansi and k == 10): c = 0; nl()
        elif ansi and k == 27:
            m = re.compile(rb"\[([?0-9;]*)([A-Za-z])").match(b, i)
            if not m: continue
            i = m.end(); a = [int(x) if x.isdigit() else 0 for x in m[1].decode().split(";")]
            if m[2] == b"H": r, c = max(a[0], 1) - 1, (max(a[1], 1) if len(a) > 1 else 1) - 1
            elif m[2] == b"J":
                if a[0] == 2: dump(); out.append("-- cleared"); cells.clear()
                else: erase(True)
            elif m[2] == b"K": erase(False)
            elif m[2] == b"m":
                for x in a:
                    if x == 0: look = ""; col = [None, None]
                    elif x in (1, 2, 4, 5, 7): look += " " + {1: "high", 2: "low", 4: "under", 5: "blink", 7: "reverse"}[x]
                    elif x == 39: col[0] = None
                    elif x == 49: col[1] = None
                    elif 30 <= x < 38: col[0] = x - 30
                    elif 40 <= x < 48: col[1] = x - 40
        elif k == 2: c, r = b[i] - 32, b[i + 1] - 32; i += 2
        elif k == 12: dump(); out.append("-- cleared"); cells.clear(); r = c = 0
        elif k in (4, 11): erase(k == 11)
        elif k == 0x1f:
            n = {0x20: "reverse", 0x22: "under", 0x24: "blink"}[b[i] & 0xfe]
            look = look + " " + n if not b[i] & 1 else look.replace(n, ""); i += 1
        elif k == 0x1b:
            w = b[i] - 0x32; col[w] = b[i + 1] if b[i + 1] != (0, 2)[w] else None; i += 2
        elif k >= 32:
            cells[r, c] = (chr(k), attr()); c += 1
            if c == COLS: c = 0; nl()
        else: out.append("?? %02x" % k)
    dump(); out.append("cursor %d %d, bell %d" % (r + 1, c + 1, bells))
    print("\n".join(out))
if sys.argv[1] == "keys":
    s = open(sys.argv[2]).read().replace("\n", "")
    open(sys.argv[3], "wb").write(b"".join(bytes([KEYS[t[1:-1]]]) if len(t) > 1 else t.encode() for t in re.findall(r"<\w+>|.", s)))
else: show(open(sys.argv[2], "rb").read(), len(sys.argv) > 3)

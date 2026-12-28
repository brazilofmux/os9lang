#!/usr/bin/env python3
"""number.py FILE.bas [OUTPUT] -- the program with a number for each line, for basic: its own, or the next one.
Blank lines go. As a module: number(text) is [(number, text)], and which line of the file each was."""
import re, sys
def number(text):
    while True:                 # lines that go on in the next
        new = re.sub(r"(?mi)^(?!\s*\d*\s*(REM|DATA)\b)((?:[^'\n\"]|\"[^\n\"]*\")*?(?<![\w.]))_[^\n]*\n([^\n]*)", r"\2\3\n", text)
        if new == text: break
        text = new
    out, was, last = [], {}, 0
    for i, l in enumerate(text.split("\n"), 1):
        l = l.rstrip("\r")
        m = re.match(r"\s*(\d+) ?(?![.\d!#%&])(.*)", l)
        n, t = (int(m[1]), m[2]) if m else (last + 1, l)
        if not t.strip():
            if not m: continue
            t = "'"
        if n <= last and out or n > 65529: raise ValueError(f"line {i}: number {n}")
        out.append((n, t)); was[n] = i; last = n
    return out, was
if __name__ == "__main__":
    lines, was = number(open(sys.argv[1], encoding="latin1").read())
    if len(sys.argv) > 2:       # what the program prints, with a mistake's line numbered so
        new = {str(i): str(n) for n, i in was.items()}
        t = open(sys.argv[2], "rb").read().decode("latin1")
        t = re.sub(r"(Error in line )(\d+)", lambda m: m[1] + new.get(m[2], m[2]), t)
        sys.stdout.buffer.write(t.encode("latin1"))
    else:
        sys.stdout.buffer.write("".join(f"{n} {t}\n" for n, t in lines).encode("latin1"))

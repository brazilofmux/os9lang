#!/usr/bin/env python3
"""messages.py FOLDER: src/*.c for the CoCo, into FOLDER. The texts of error(), warn(), fatal() and want() are all in one array there, messages.c:
text.c puts them into memory that is not in the 64K, and what they leave is the first that room() gives away. It is a quarter of all variables."""
import glob, os, re, sys
to = sys.argv[1]; os.makedirs(to, exist_ok=True)
call = re.compile(r"""\b((?:error|fatal|warn)\(|want\((?:[^"()']|'(?:[^'\\]|\\.)')*?,\s*)"((?:[^"\\]|\\.)*)"(?=[,)])""")
at, size, all = {}, 0, []
def place(m):
    global size
    s = m[2]
    if s not in at:
        at[s] = size; all.append(s); size += len(re.sub(r"\\.", "x", s)) + 1
    return f"{m[1]}messages + {at[s]}"
for f in sorted(glob.glob("src/*.c")):
    s = call.sub(place, open(f).read())
    open(f"{to}/{os.path.basename(f)}", "w").write(s.replace('#include "cob.h"', '#include "cob.h"\nextern char messages[];', 1))
text = "".join(re.sub(r"\\(.)", r"\1", s) + "\0" for s in all).encode()
assert len(text) == size
N = 64                                                                        # (a string of our C cannot be so long: many short ones)
def quoted(b): return '"' + "".join(chr(c) if 32 <= c < 127 and c not in b'"\\?' else "\\%03o" % c for c in b) + '"'
with open(f"{to}/messages.c", "w") as o:
    o.write(f"char messages[][{N}] = {{\n" + "".join(quoted(text[i:i + N].ljust(N, b"\0")) + ",\n" for i in range(0, size, N)) + "};\nunsigned messagesize = %d;\n" % size)
print(len(all), "messages,", size, "bytes")

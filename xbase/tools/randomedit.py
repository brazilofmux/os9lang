#!/usr/bin/env python3
"""randomedit.py SEED KEYS FOLDER: a table (t.dbf), a program with EDIT, APPEND or BROWSE (p.prg), and keys for it, for tools/dbasescreen.sh. WHAT=one of those"""
import os, random, struct, sys
r = random.Random(int(sys.argv[1])); K = int(sys.argv[2]); F = sys.argv[3]
KEYS = {"up": ("\033[A", 5), "down": ("\033[B", 24), "right": ("\033[C", 4), "left": ("\033[D", 19), "home": ("\033[H", 1), "end": ("\033[F", 6), "pgup": ("\033[5~", 18),
        "pgdn": ("\033[6~", 3), "ins": ("\033[2~", 22), "del": ("\033[3~", 7), "back": ("\177", 8), "enter": ("\r", 13), "esc": ("\033", 27), "save": ("\027", 23), "rest": ("\031", 25),
        "word": ("\024", 20), "mark": ("\025", 21), "panr": ("\033[1;5C", 2), "panl": ("\033[1;5D", 26)}
what = os.environ.get("WHAT") or r.choice(["edit", "append", "browse"])
fields = [("NAME", "C", 6, 0), ("QTY", "N", 4, 0), ("PAY", "N", 7, 2), ("BORN", "D", 8, 0), ("OK", "L", 1, 0), ("CITY", "C", 3, 0)]
r.shuffle(fields); fields = fields[:r.randint(1, 6)]
if r.random() < .3:
    for i in range(r.randint(6, 30)): fields.append((f"X{i}", *r.choice([("C", r.randint(1, 9), 0), ("N", r.randint(1, 4), 0), ("L", 1, 0)])))
if r.random() < .15: fields.insert(r.randint(0, len(fields)), ("LONG", "C", r.randint(60, 78 if what == "browse" else 160), 0))
def val(f):
    n, t, w, d = f
    if t == "C": return "".join(r.choice("abcDEF -.12") for _ in range(r.randint(0, w))).ljust(w)
    if t == "N": return "" .rjust(w) if r.random() < .1 else f"{r.choice([0, 1, 5, 12, 99]) if w > 1 else r.randint(0, 9):{w}.{d}f}"[-w:]
    if t == "D": return r.choice(["19900102", "        ", "19881231"])
    return r.choice("TF ")
n = r.choice([1, 1, 2, 3, 5, 14, 20]); size = 1 + sum(f[2] for f in fields)
b = struct.pack("<BBBBIHH20x", 3, 26, 12, 26, n, 33 + 32 * len(fields), size)
for a, t, w, d in fields: b += a.encode().ljust(11, b"\0") + t.encode() + b"\0" * 4 + bytes([w, d]) + b"\0" * 14
open(F + "/t.dbf", "wb").write(b + b"\r" + b"".join((("*" if r.random() < .1 else " ") + "".join(val(f) for f in fields)).encode() for _ in range(n)) + b"\x1a")
out = ["set talk off", "clear", "use t"]
if r.random() < .5: out.insert(1, "set menu off")
if r.random() < .2: out.insert(1, "set status on")
if r.random() < .15: out.insert(1, "set confirm on")
if r.random() < .2: out.insert(1, "set delimiters on")
if r.random() < .25 and what != "browse": out.append("index on " + r.choice([f[0] for f in fields if f[1] in "CN" and f[2] < 60] or ["recno()"]).lower() + " to i")
if r.random() < .5: out.append(f"goto {r.randint(1, n)}")
how = what
if what == "browse" and r.random() < float(os.environ.get("FIELDS", ".4")): how += " fields " + ", ".join(f[0].lower() for f in r.sample(fields, r.randint(1, len(fields))))
if len(how) > 240: how = how[:240].rsplit(",", 1)[0]
out += [how, "@ 18, 0", "? readkey(), recno(), eof(), reccount()", "set status off", "clear", "goto top", "list next 12 off " + ", ".join(f[0].lower() for f in fields[:5]), "wait", "quit"]
keys = []
for _ in range(K):
    x = r.random()
    keys.append(r.choice(list("0123456789abXTF .-")) if x < .3 else r.choice(["up", "down", "left", "right", "home", "end", "enter", "enter", "down"]) if x < .85 else r.choice(["ins", "del", "back", "rest", "word", "mark"]) if x < .93
        else r.choice(["pgup", "pgdn"] + (["panl", "panr"] if what == "browse" else [])) if x < .99 else r.choice(["save", "enter"]))
    if r.random() < .06: keys += [" "] if what != "browse" or r.random() < .5 else ["Y"]
keys += [" ", r.choice(["esc", "save", "save"]), " ", " "]
open(f"{F}/p.prg", "w").write("\n".join(out) + "\n")
open(f"{F}/keys.pc", "wb").write("".join(KEYS[k][0] if k in KEYS else k for k in keys).encode("latin1"))
open(f"{F}/keys", "wb").write(bytes(KEYS[k][1] if k in KEYS else ord(k) for k in keys))

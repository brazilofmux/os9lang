#!/usr/bin/env python3
"""randomread.py SEED KEYS FOLDER: a program with @ ... GET and READ (p.prg) and keys for it: as dos-monster takes them (keys.pc) and as ours (keys)"""
import random, sys
r = random.Random(int(sys.argv[1])); K = int(sys.argv[2]); F = sys.argv[3]
KEYS = {"up": ("\033[A", 5), "down": ("\033[B", 24), "right": ("\033[C", 4), "left": ("\033[D", 19), "home": ("\033[H", 1), "end": ("\033[F", 6), "pgup": ("\033[5~", 18),
        "pgdn": ("\033[6~", 3), "ins": ("\033[2~", 22), "del": ("\033[3~", 7), "back": ("\177", 8), "enter": ("\r", 13), "esc": ("\033", 27), "save": ("\027", 23), "rest": ("\031", 25), "word": ("\024", 20)}
word = lambda n: "".join(r.choice("abc DEF 12.-") for _ in range(n))
out = ["set talk off", "clear"]; row = 3; names = []
count = r.randint(1, 5)
for k in range(count):
    n = f"v{k}"; names.append(n); t = r.choice("CCCNNNDL"); pic = rng = ""
    if t == "C":
        w = r.randint(1, 14); out.append(f'{n} = "{word(w)}"')
        if r.random() < .5:
            p = "".join(r.choice(["X", "!", "9", "A", "N", "#", "-", "/", "X", "X"]) for _ in range(r.randint(1, w)))
            pic = r.choice(["@!", "@!", p, p, "@R " + p, "@S4" if k == count - 1 else "@!", "@A"])
            if not any(c in "X!9AN#" for c in p) and len(p) and pic.endswith(p): pic = "XXX"
    elif t == "N":
        d = r.choice([0, 0, 1, 2]); v = r.choice([0, 1, 5, 12, 123, -4, 1234, .5, -.5, 12.25]); v = round(v, d)
        out.append(f"{n} = {v:.{d}f}")
        i = r.randint(1, 5); pic = "9" * i + ("." + "9" * d if d else "")
        if i > 3 and r.random() < .4: pic = pic[0:i - 3] + "," + pic[i - 3:]
        if r.random() < .25: pic = pic.replace("9", "#")
        if abs(v) >= 10 ** (i - (v < 0)) or (v < 0 and i < 3): out[-1] = f"{n} = {0:.{d}f}"
        if r.random() < .3: a = r.randint(-5 if i > 2 else 0, 5); rng = f" range {a}, {min(a + r.randint(0, 300), 10 ** min(i, 3) - 1)}"
    elif t == "D":
        out.append(n + ' = ctod("' + r.choice(["  /  /  ", "01/02/90", "12/31/99", "03/04/88"]) + '")')
        if r.random() < .2: rng = ' range ctod("01/01/80"), ctod("12/31/95")'
    else: out.append(f"{n} = .{r.choice('TF')}."); pic = r.choice(["", "", "Y", "L"])
    out.append(f"@ {row}, {r.randint(0, 40)} " + (f'say "{word(4)}" ' if r.random() < .3 else "") + f"get {n}" + (f' picture "{pic}"' if pic else "") + rng); row += r.randint(1, 2)
if r.random() < .15: out.insert(1, "set confirm on")
if r.random() < .1: out.insert(1, "set delimiters on")
if r.random() < .1: out.insert(1, "set scoreboard off")
out.append("read"); r.random() < .5 and out.append("@ 18, 0"); out.append("? readkey()")
for n in names: out.append(f'? "[", {n}, "]"')
out += ["wait", "quit"]
keys = []
for _ in range(K):
    keys.append(r.choice(list("0123456789") + list("abXYzTFyn") + list(" .-,+")) if r.random() < .6 else r.choice(["up", "down", "down", "right", "right", "right", "left", "left", "left", "home", "end", "ins", "del", "del", "back", "back", "enter", "enter", "enter", "rest", "word"]
        + (["pgup", "pgdn", "save"] if r.random() < .15 else [])))
    if r.random() < .05: keys.append(" ")
if r.random() < .2: keys += [" ", "esc"]
open(f"{F}/p.prg", "w").write("\n".join(out) + "\n")
open(f"{F}/keys.pc", "wb").write("".join(KEYS[k][0] if k in KEYS else k for k in keys).encode("latin1"))
open(f"{F}/keys", "wb").write(bytes(KEYS[k][1] if k in KEYS else ord(k) for k in keys))

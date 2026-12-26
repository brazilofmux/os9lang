#!/usr/bin/env python3
"""using.py FOLDER N SEED: random programs with PRINT USING, to be compared with another
BASIC: numbers of all kinds in all sorts of fields, strings, text between them, to the
screen and to a file, in a SUB, and what is refused."""
import random, sys, os
out, n, seed = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
os.makedirs(out, exist_ok=True)
for k in range(n):
    R = random.Random(seed * 1000 + k); c, i = R.choice, R.randint
    def numf():
        s = c(["", "", "", "+"]) + c(["", "", "", "$$", "**", "**$"]) + "#" * i(0, 9)
        if R.random() < .25: s = s.replace("##", "#,", 1) if R.random() < .5 else s + ",###"
        if R.random() < .6: s += "." + "#" * i(0, 6)
        if R.random() < .2: s += "^" * c([4, 4, 5, 3])
        return s + c(["", "", "", "-", "+"])
    def strf(): return c(["!", "&", "\\\\", "\\" + " " * i(0, 8) + "\\"])
    def text(): return c(["", "", " ", ", ", " = ", "abc ", "_#", "_&x", "%", "* ", "$", ".", "_", "\\ "])
    def num():
        r = R.random()
        if r < .2: return c(["i%", "0", "1", "-1", "9", "10", "99", "-32768", "32767", "0#", "0!"])
        if r < .3: return c(["l&", "123456789", "-99999999", "100000", "2147483647"])
        m = R.randrange(1, 10 ** i(1, 7)); m = m * c([1, 1, -1]); e = i(-9, 4) if r < .8 else i(-30, 24)
        if r < .55: return f"{m}E{e}"
        if r < .9: return f"{R.randrange(1, 10 ** i(1, 15)) * c([1, 1, -1])}D{i(-16, 4) if r < .85 else i(-120, 120)}"
        return c(["x", "d#", "x / 3", "d# / 7", "x * d#", "9.995", ".5", ".05", "99.95#", "999999.5", ".00005", "f(x)", "SQR(ABS(x))"])
    def st(): return c(['"a"', '""', '"hello there"', "s$", "s$ + \"z\"", "MID$(s$, 2)", "g$(3)"])
    def fmt():
        kinds, f = [], text()
        for _ in range(i(1, 4)):
            q = R.random() < .75; kinds.append(q); f += (numf() if q else strf()) + text()
        return f, kinds
    def stm(to):
        f, kinds = fmt(); its = []
        for j in range(i(1, 6)):
            q = kinds[j % len(kinds)]
            if R.random() < .04: q = not q
            its.append(num() if q else st())
            if R.random() < .05: its.append(c([f"TAB({i(1, 70)})", f"SPC({i(0, 5)})"]))
        t = its[0] + "".join(c([";", ";", ","]) + x for x in its[1:]) + c(["", "", "", ";"])
        g = f'"{f}"' if R.random() < .8 else "u$"
        pre = c(["", "", "", "", '"x"; ', "1, "])
        return (f'u$ = "{f}": ' if g == "u$" else "") + f"PRINT {to}{pre}USING {g}; {t}"
    L = [stm(c(["", "", "#1, "])) for _ in range(i(15, 30))]; P = [stm("") for _ in range(4)]
    text_ = ["DIM SHARED x, d#, i%, l&, s$, u$", f"x = {i(-999, 999)} / 8: d# = {i(1, 9999)} / 7: i% = {i(-99, 999)}: l& = {i(-10**6, 10**7)}: s$ = \"some text\"",
             "ON ERROR GOTO h", f'OPEN "us{seed}x{k}" FOR OUTPUT AS #1'] + L + ["inner 2.5", "CLOSE", f'OPEN "us{seed}x{k}" FOR INPUT AS #1',
             'WHILE NOT EOF(1): LINE INPUT #1, a$: PRINT "["; a$; "]": WEND', f'CLOSE : KILL "us{seed}x{k}"', "END", 'h: PRINT "<"; ERR; ">": RESUME NEXT',
             "SUB inner (y)", "z$ = \"##.#!\": q# = y / 3"] + P + ["PRINT USING z$; y; \"abc\"; q#; \"d\"", "END SUB",
             "FUNCTION f (y)", "f = y * 2 + VAL(g$(2))", "END FUNCTION", "FUNCTION g$ (y)", "g$ = STR$(y) + s$", "END FUNCTION"]
    open(f"{out}/ur{seed}x{k}.bas", "w").write("\n".join(text_) + "\n")

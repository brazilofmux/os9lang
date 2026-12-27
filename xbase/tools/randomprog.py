#!/usr/bin/env python3
"""randomprog.py SEED [SIZE]: a program with random nested statements, calls, arrays and sequences, for tools/oracle.sh"""
import random, sys
r = random.Random(int(sys.argv[1])); SIZE = int(sys.argv[2]) if len(sys.argv) > 2 else 60
out = []; count = [0]; P = 4; F = 4
G = ["g1", "g2"]                                        # PUBLIC numbers
def say(d, s): out.append(" " * d + (s.upper() if r.random() < .05 and '"' not in s and "'" not in s else s) + (r.choice(["  && a comment", " && it's \"one"]) if r.random() < .04 and not s.startswith("text") else ""))
def num(v, d=0):
    k = r.randint(0, 13)
    if d > 2 or k < 4: return r.choice(v["n"] + G)
    if k < 7: return str(r.randint(0, 9))
    if k < 10: return f"({num(v, d + 1)} {r.choice('+-+-*')} {num(v, d + 1)})" if d < 2 else f"mod({num(v, d + 1)}, 97)"
    if k == 10: return f"arr[{r.randint(1, 6)}]"
    if k == 11: return f"mod(abs({num(v, d + 1)}), 100)"
    if k == 12 and v["f"] < F and d < 2: return f"f{r.randint(v['f'] + 1, F)}({num(v, d + 1)}, {num(v, d + 1)})"
    return f"if({cond(v, d + 1)}, {num(v, d + 1)}, {num(v, d + 1)})"
def cond(v, d=0):
    k = r.randint(0, 9)
    if k < 6 or d > 1: return f"{num(v, d + 1)} {r.choice(['<', '>', '=', '<=', '>=', '<>'])} {num(v, d + 1)}"
    if k == 6: return f".not. ({cond(v, d + 1)})"
    if k < 9: return f"{cond(v, d + 1)} {r.choice(['.and.', '.or.'])} {cond(v, d + 1)}"
    return f"{r.choice(v['s'])} {r.choice(['=', '<', '$'])} {r.choice(v['s'])}"
def show(d, v):
    count[0] += 1
    say(d, f'? "{count[0]}", ' + ", ".join(r.sample(v["n"], min(3, len(v["n"]))) + [r.choice(v["s"]) + ' + "|"', "g1", f"arr[{r.randint(1, 6)}]"]))
def small(x): return f"mod({x}, 1000)"                  # so that nothing grows too large
def block(d, v, n, loop, seq):
    for _ in range(n):
        k = r.randint(0, 25)
        if len(out) > SIZE * 12: k = 0
        if k < 5: say(d, f"{r.choice(v['n'])} = {small(num(v))}")
        elif k == 5: say(d, f"{r.choice(G)} = {small(num(v))}")
        elif k == 6: say(d, f"store {small(num(v))} to {r.choice(v['n'])}, arr[{r.randint(1, 6)}]")
        elif k == 7: s = r.choice(v["s"]); say(d, f"{s} = left({r.choice(v['s'])} + {r.choice(v['s'])} + '{r.choice('abc')}', 12)")
        elif k < 10: show(d, v)
        elif k == 10: say(d, f"arr[{r.randint(1, 6)}] = {small(num(v))}")
        elif k == 11: say(d, f"{r.choice(v['n'])} {r.choice(['+=', '-='])} {r.randint(1, 9)}")
        elif d > 5: show(d, v)
        elif k < 15:
            say(d, f"if {cond(v)}"); block(d + 1, v, r.randint(1, 3), loop, seq)
            for _ in range(r.choice([0, 0, 1, 2])): say(d, f"elseif {cond(v)}"); block(d + 1, v, r.randint(0, 2), loop, seq)
            if r.random() < .5: say(d, "else"); block(d + 1, v, r.randint(1, 2), loop, seq)
            say(d, r.choice(["endif", "endif", "endi"]))
        elif k == 15:
            say(d, "do case")
            for _ in range(r.randint(1, 3)): say(d, f"case {cond(v)}"); block(d + 1, v, r.randint(0, 2), loop, seq)
            if r.random() < .5: say(d, "otherwise"); block(d + 1, v, r.randint(1, 2), loop, seq)
            say(d, "endcase")
        elif k < 18 and v["loops"]:
            i = v["loops"].pop(); a, b = r.randint(0, 5), r.randint(0, 5)
            if r.random() < .5: say(d, f"for {i} = {a} to {b}" + (f" step {r.choice([1, 2, -1, -2])}" if r.random() < .5 else "")); e = "next"
            else: say(d, f"{i} = {a}"); say(d, f"do while {i} < {b}" + (f" .and. ({cond(v)})" if r.random() < .3 else "")); say(d + 1, f"{i} = {i} + 1"); e = "enddo"
            block(d + 1, dict(v, n=v["n"]), r.randint(1, 4), "i" if not seq else "", False if not seq else seq)
            say(d, e); say(d, f"? {i}"); v["loops"].append(i)
        elif k == 18 and loop: say(d, f"if {cond(v)}"); say(d + 1, r.choice(["loop", "exit"])); say(d, "endif")
        elif k < 21 and v["p"] < P:
            q = r.randint(v["p"] + 1, P); say(d, f"do p{q} with {r.choice([r.choice(v['n']), r.choice(v['n']), num(v), '(' + r.choice(v['n']) + ')'])}, {r.choice(v['s'])}")
        elif k == 21 and not loop and d < 4:
            say(d, "begin sequence"); block(d + 1, v, r.randint(1, 3), "", True)
            if r.random() < .5: say(d, "recover" + (" using err" if r.random() < .5 else "")); block(d + 1, v, 1, "", False)
            say(d, "end")
        elif k == 22 and (seq or v["p"] or v["f"]) and v.get("brk", True): say(d, f"if {cond(v)}"); say(d + 1, r.choice(["break", f"break {num(v)}"]) if seq else ("return" if not v["f"] else "* ")); say(d, "endif")
        elif k == 23 and v["m"]: say(d, f'mac = "{r.choice(v["m"])}"'); say(d, r.choice(["? &mac", f"&mac = {small(num(v))}", "? &mac + 1"]))       # (Harbour's do not see a LOCAL)
        elif k == 24: say(d, f'? type("{r.choice(["secret", "x1", "g1", "hid"])}"), pcount()')
        else: say(d, f"? {num(v)}")
say(0, "* random program"); say(0, "set safety off"); say(0, "public g1, g2, arr[6]"); say(0, "store 3 to g1, g2"); say(0, "afill(arr, 1)")
say(0, "private err"); say(0, "err = 0"); say(0, 'mac = "g1"')
M = dict(n=["x1", "x2", "x3"], s=["s1", "s2"], loops=["i1", "i2", "i3"], p=0, f=0, m=["x1", "x2", "x3"])
for i, n in enumerate(M["n"]): say(0, f"{n} = {i * 7}")
say(0, 's1 = "ab"'); say(0, 's2 = ""')
say(0, "begin sequence"); block(1, M, SIZE // 3, "", True); say(0, "end"); block(0, M, SIZE // 4, "", True and False)
say(0, "return")
for q in range(1, P + 1):
    say(0, f"procedure p{q}"); say(0, "parameters x1, t1")
    how = r.choice(["private", "local"]); say(0, f"{how} y1, j1, j2")
    if r.random() < .5: say(0, "private hid"); say(0, "hid = 1")
    say(0, f"y1 = {q}"); say(0, "secret = 1")
    say(0, f"? 'p{q}', x1, t1")
    block(1, dict(n=["x1", "y1"], s=["t1"], loops=["j1", "j2"], p=q, f=0, m=["x1"]), max(2, SIZE // 12), "", False); say(0, "return")
for q in range(1, F + 1):
    m = ["x1", "z1"] if r.random() < .5 else []
    if m: say(0, f"function f{q}"); say(0, "parameters x1, z1")
    else: say(0, f"function f{q}(x1, z1)")
    say(0, "private k1, u1"); say(0, 'u1 = "u"')
    block(1, dict(n=["x1", "z1"], s=["u1"], loops=["k1"], p=P, f=q, m=m), max(1, SIZE // 20), "", False); say(0, f"return {small('x1 + z1')}")
print("\n".join(out))

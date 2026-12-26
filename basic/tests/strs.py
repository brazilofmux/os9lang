#!/usr/bin/env python3
"""Random programs with strings, arrays of them and DEF FN.
   strs.py FOLDER N [SEED]: N programs, r0.bas ... The .exp files come from another BASIC."""
import random, sys
out, n = sys.argv[1], int(sys.argv[2]); R = random.Random(int(sys.argv[3]) if len(sys.argv) > 3 else 1)
V = ["A$", "B$", "C$", "D$", "E$"]
def lit(): return '"' + "".join(R.choice("abcdeXYZ 019,.") for _ in range(R.choice([0, 1, 2, 3, 5, 9, 20]))) + '"'
def num(d):                                    # 0 to 30 or so
    k = R.randrange(7)
    if d <= 0 or k < 2: return str(R.randrange(0, 12))
    if k == 2: return f"I%"
    if k == 3: return f"LEN({st(d-1)}) MOD 13"
    if k == 4: return f"INSTR({st(d-1)}, {st(d-2)}) MOD 17"
    if k == 5: return f"(ASC({st(d-1)} + \"q\") MOD 11)"
    return f"({num(d-1)} + {num(d-1)})"
def st(d):
    k = R.randrange(20)
    if d <= 0 or k < 4: return R.choice([lit(), R.choice(V), R.choice(V), f"W$({R.randrange(0, 8)})"])
    if k < 8: return f"{st(d-1)} + {st(d-1)}"
    if k == 8: return f"({st(d-1)} + {st(d-1)})"
    if k == 9: return f"LEFT$({st(d-1)}, {num(d-1)})"
    if k == 10: return f"RIGHT$({st(d-1)}, {num(d-1)})"
    if k == 11: return f"MID$({st(d-1)}, {num(d-1)} + 1, {num(d-1)})"
    if k == 12: return f"MID$({st(d-1)}, {num(d-1)} + 1)"
    if k == 13: return f"{R.choice(['UCASE$', 'LCASE$', 'LTRIM$', 'RTRIM$'])}({st(d-1)})"
    if k == 14: return f"STR$({num(d-1)})"
    if k == 15: return R.choice([f"STRING$({num(d-1)}, {st(d-1)} + \"s\")", f"SPACE$({num(d-1)})", f"CHR$(65 + {num(d-1)})"])
    if k == 16: return f"FNS$({st(d-1)}, {num(d-1)})"
    if k == 17: return f"FNT$({st(d-1)}, {st(d-1)})"
    if k == 18: return f"HEX$({num(d-1)} * 37)"
    return f"W$({num(d-1)} MOD 8)"
def cond(): return f"{st(2)} {R.choice(['=', '<>', '<', '>', '<=', '>='])} {st(2)}"
def stmt(d):
    k = R.randrange(12)
    if k < 5: return [f"{R.choice(V)} = LEFT$({st(3)}, 200)"]
    if k < 7: return [f"W$({num(1)} MOD 8) = LEFT$({st(3)}, 300)"]
    if k == 7: return [f"SWAP {R.choice(V)}, W$({num(1)} MOD 8)"]
    if k == 8: return [f"PRINT {st(3)}; \"|\"; LEN({st(2)}); {num(2)}"]
    if k == 9: return [f"IF {cond()} THEN PRINT {lit()} ELSE {stmt(0)[0]}"]
    if k == 10: return [f"D$ = D$ + \"0123456789\": MID$(D$, {R.randrange(1, 9)}, {num(1)}) = {st(2)}"]
    return [f"V! = VAL({st(1)}): PRINT {cond()}; V!"] if d else [f"PRINT {st(2)}"]
for p in range(n):
    L = ["DIM W$(8)", "DEF FNS$ (P$, Q%) = LEFT$(P$ + \"<\" + P$, Q%) + \">\"",
         "DEF FNT$ (P$, A$) = FNS$(A$, 3) + P$ + LEFT$(A$, 4) + B$", "FOR I% = 1 TO 6"]
    for _ in range(R.choice([12, 20, 40])): L += stmt(1)
    L += ["FOR J% = 0 TO 7: W$(J%) = LEFT$(W$(J%), 250): NEXT"] + [f"PRINT {v}; LEN({v})" for v in V]
    L = [l for l in L if len(l) < 250]
    L += ["NEXT", "FOR I% = 0 TO 7: PRINT W$(I%): NEXT"]
    open(f"{out}/r{p}.bas", "w").write("\n".join(L) + "\n")

#!/usr/bin/env python3
"""randomtable.py SEED LINES FOLDER: two tables with random records into the folder, and a program of random commands for them, for tools/oracle.sh"""
import random, struct, sys
r = random.Random(int(sys.argv[1])); L = int(sys.argv[2]); F = sys.argv[3]
def dbf(name, fields, recs):
    h = b""; n = 1
    for f, t, l, d in fields: h += f.encode().ljust(11, b"\0") + t.encode() + b"\0" * 4 + bytes([l, d]) + b"\0" * 14; n += l
    b = bytes([3, 126, 12, 26]) + struct.pack("<IHH", len(recs), 34 + 32 * len(fields), n) + b"\0" * 20 + h + b"\x0d\0"
    for q in recs:
        b += b"*" if r.random() < .15 else b" "
        for (f, t, l, d), v in zip(fields, q): b += (v.ljust(l) if t in "CDL" else v.rjust(l)).encode()[:l]
    open(f"{F}/{name}", "wb").write(b + b"\x1a")
W = ["Ada", "Bob", "Cy", "Dee", "Eve", "Fay", "Gus", "Hal", "Ida", "", "Bo", "ada", "Hopkinsville"]
def num(l, d):
    if r.random() < .1: return ""
    x = r.randint(-10 ** (l - 2 - (d > 0)) // 9 + 1, 10 ** (l - (d > 0)) // 9 - 1); s = "-" if x < 0 else ""; x = abs(x)
    return s + (str(x) if not d else "%d.%0*d" % (x // 10 ** d, d, x % 10 ** d))
date = lambda: "" if r.random() < .15 else "%04d%02d%02d" % (r.randint(1950, 2030), r.randint(1, 12), r.randint(1, 28))
A = [("NAME", "C", r.choice([4, 10, 15]), 0), ("AGE", "N", 3, 0), ("PAY", "N", r.choice([8, 9]), 2), ("BORN", "D", 8, 0), ("OK", "L", 1, 0)]
B = [("CODE", "C", 6, 0), ("NAME", "C", 8, 0), ("QTY", "N", 5, 0), ("PAY", "N", 9, r.choice([2, 2, 1])), ("NOTE", "C", r.choice([5, 40, 200]), 0)]
r.shuffle(A); big = r.random() < .3
v = lambda f: num(f[2], f[3]) if f[1] == "N" else date() if f[1] == "D" else r.choice(["T", "F", "", "Y", "n"]) if f[1] == "L" else r.choice(W)
dbf("one.dbf", A, [[v(f) for f in A] for _ in range(r.choice([0, 1, 5, 20, 300 if big else 40]))])
dbf("two.dbf", B, [[v(f) for f in B] for _ in range(r.choice([1, 7, 30, 400 if big else 12]))])
print("set century on\nselect 2\nuse two\nselect 1\nuse one")
cur = 1
def n(): return r.choice(["age", "pay", "recno()", "age", "pay", "len(trim(name))", "year(born)"] if cur == 1 else ["qty", "pay", "recno()", "qty", "len(trim(note))"])
def cond(q=1):
    k = r.randint(0, 9)
    if q and k < 2: return f"{cond(0)} {r.choice(['.and.', '.or.'])} {cond(0)}"
    if k == 2: return f"pay {r.choice(['<', '>', '<=', '>=', '=', '<>'])} {r.choice(['0', '0.5', '43', '7.25', '100.00', '512.125', '9999999', '-3', '1000'])}"
    if k == 3 and r.random() < .3: return f".not. {cond(0)}"
    if k < 5: return f"{n()} {r.choice(['<', '>', '<=', '>='])} {r.randint(-5, 90)}"
    if k < 7: return f"name {r.choice(['=', '<', '>', '<>'])} \"{r.choice(W)}\""
    if k == 7: return "deleted()"
    if k == 8: return f"\"{r.choice('abdeoy')}\" $ name"
    return r.choice(["ok", "empty(born)", "born > ctod('01/01/1990')"] if cur == 1 else ["empty(note)", "code < name"])
def scope():
    s = r.choice(["", "", "", f"next {r.randint(1, 9)}", "rest", "all"]); k = r.random()
    if k < .55: s += f" for {cond()}"
    if k > .8 or k < .1: s = s.replace("all", "") + f" while {cond()}"        # (Harbour takes no notice of an ALL with it)
    return s
state = lambda: print(f'? "{i}", recno(), eof(), bof(), found(), deleted(), lastrec(), {", ".join(["name", "age", "pay", "born", "ok"] if cur == 1 else ["code", "name", "qty", "pay", "trim(note)"])}, two->qty, one->name')
copies = 0; sought = [0, 0, 0]
for i in range(L):
    k = r.randint(0, 27)
    if k < 3: print("go top")
    elif k == 3: print("go bottom")
    elif k < 7: print(f"skip {r.choice(['', '', '-1', '2', '-3', '10', '-40', '0'])}")
    elif k == 7: print(f"go max(1, min({r.randint(1, 9)}, lastrec()))")
    elif k == 8:
        print("append blank"); state()
        print(f"replace name with \"{r.choice(W)}\", pay with {r.randint(-99, 999)}.{r.randint(0, 99):02d}")
    elif k < 12:
        w = r.choice([f"pay with pay / 2", f"name with upper(name)", f"pay with {r.randint(0, 99)}", f"name with trim(name) + \"x\""] + (["age with int(age / 2)", "ok with .not. ok", "born with born + 30", "born with ctod(\"02/03/2004\"), age with 7"] if cur == 1 else ["code with name, name with code", "qty with recno()", "note with name", "two->qty with 5"]))
        print(f"replace {scope()} {w}" if r.random() < .5 else f"replace {w} {scope()}")
    elif k == 12: print(f"delete {scope()}")
    elif k == 13: print(f"recall {scope()}")
    elif k == 14 and r.random() < .4: print("pack")
    elif k == 15: print(f"set {r.choice(['deleted', 'deleted', 'exact'])} {r.choice(['on', 'off'])}")
    elif k in (16, 17): print(f"count to n {scope()}\n? n")
    elif k == 18: print(f"sum {n()}, {n()} to a, b {scope()}\n? a, b")
    elif k == 19: print(f"average pay to a {scope()}\n? a")
    elif k in (20, 21): sought[cur] = 1; print(f"locate for {cond()}")
    elif k == 22 and sought[cur]: print("continue")
    elif k == 23:
        copies += 1; f = r.choice(["", "", " fields name, pay", " fields pay, name"])
        print(f"copy to c{copies}{f} {scope()}")
    elif k == 24 and copies: print(f"append from c{r.randint(1, copies)}" + (f" for \"{r.choice('abdeoy')}\" $ name" if r.random() < .4 else ""))
    elif k == 25: cur = 3 - cur; print(f"select {r.choice([cur, 'one' if cur == 1 else 'two', 'ab'[cur - 1]])}")
    elif k == 26: copies += 1; print(f"copy structure to c{copies}")
    else: print("* ")
    state()
print("close databases")

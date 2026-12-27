#!/usr/bin/env python3
"""randomindex.py SEED LINES FOLDER [dbase]: two tables into the folder, and a program with indexes, SEEK, relations, SORT, TOTAL ... for tools/oracle.sh;
dbase: only with what dBASE III PLUS has, for tools/dbase.sh"""
import random, struct, sys
if sys.argv[4:] == ["dbase"]:
    import builtins, re
    def print(s): builtins.print(re.sub(r"lastrec\(\)", "reccount()", re.sub(r"empty\(born\)", "born = ctod('  /  /  ')", s)))
r = random.Random(int(sys.argv[1])); L = int(sys.argv[2]); F = sys.argv[3]; DB = sys.argv[4:] == ["dbase"]
def dbf(name, fields, recs):
    h = b""; n = 1
    for f, t, l, d in fields: h += f.encode().ljust(11, b"\0") + t.encode() + b"\0" * 4 + bytes([l, d]) + b"\0" * 14; n += l
    b = bytes([3, 26, 12, 26]) + struct.pack("<IHH", len(recs), 34 + 32 * len(fields), n) + b"\0" * 20 + h + b"\x0d\0"
    for q in recs:
        b += b"*" if r.random() < .1 else b" "
        for (f, t, l, d), v in zip(fields, q): b += (v.ljust(l) if t in "CDL" else v.rjust(l)).encode()[:l]
    open(f"{F}/{name}", "wb").write(b + b"\x1a")
W = ["Ada", "Bob", "Cy", "Dee", "Eve", "Fay", "Gus", "Hal", "Ida", "", "Bo", "ada", "Hopkinsville", "Ad", "Dee Dee"]
word = lambda: r.choice(W) if r.random() < .5 else "".join(r.choice("abcdeABC") for _ in range(r.randint(1, 6)))
num = lambda: "" if r.random() < .05 else f"{r.randint(-999, 9999)}.{r.randint(0, 99):02d}" if r.random() < .6 else f"{r.randint(-9, 30)}.00"
date = lambda: "" if r.random() < .1 else "%04d%02d%02d" % (r.randint(1950, 2030), r.randint(1, 12), r.randint(1, 28))
w = r.choice([6, 10, 20, 60, 95])                       # long keys: few in a page
A = [("ID", "N", 5, 0), ("NAME", "C", w, 0), ("QTY", "N", 4, 0), ("PAY", "N", 9, 2), ("BORN", "D", 8, 0)]
B = [("ID", "N", 5, 0), ("NAME", "C", w, 0), ("PAY", "N", 9, 2), ("CODE", "C", 5, 0)]
size = r.choice([12, 40, 120, 300] if DB else [0, 1, 3, 12, 40, 120, 300])
dbf("one.dbf", A, [[str(j + 1), word(), str(r.randint(-9, 40)), num(), date()] for j in range(size)])
dbf("two.dbf", B, [[str(j + 1), word(), num(), word()] for j in range(r.choice([1, 5, 15, 60]))])
KEYS = {1: ["name", "pay", "qty", "born", "upper(name)", "-pay", "dtos(born) + left(name, 3)", "str(qty, 4) + name", "left(name, 2)"], 2: ["name", "pay", "upper(name)", "code", "code + str(pay, 9, 2)"]}
if not DB: KEYS[1][3] = "dtos(born)"                     # (Clipper has empty dates first in an index)
if DB: KEYS[1][6] = "dtoc(born) + left(name, 3)"
if w == 95: KEYS[1] = [k if k != "str(qty, 4) + name" else "str(qty, 4) + left(name, 90)" for k in KEYS[1]]
print("set safety off\nset century on\nselect 2\nuse two\nselect 1\nuse one")
num1 = 1000; cur = 1; ix = {1: [], 2: []}; order = {1: 0, 2: 0}; nfile = 0; rel = None; hidden = {1: "", 2: ""}; uniq = {}; deleted = False; closed = set()
def cond(c=None):
    k = r.randint(0, 6)
    if k < 2: return f"pay {r.choice(['<', '>', '<=', '>='])} {r.randint(-500, 6000)}"
    if k == 2: return f"name {r.choice(['=', '<', '>'])} \"{word()}\""
    if k == 3: return f"\"{r.choice('abdeoy')}\" $ name"
    if (c or cur) == 1: return r.choice([f"qty > {r.randint(-5, 30)}", "empty(born)", f"mod(recno(), {r.randint(2, 5)}) = 1"])
    return f"code < \"{r.choice('acfABD')}\""
def value(key):
    if key in ("pay", "-pay"): return f"{r.randint(-30, 30)}" if r.random() < .5 else f"{r.randint(-9999, 9999)}.{r.randint(0, 99):02d}"
    if key == "qty": return str(r.randint(-10, 42))
    if key == "dtos(born)": return f"dtos(ctod('{r.randint(1, 12):02d}/{r.randint(1, 28):02d}/{r.randint(1950, 2030)}'))" if r.random() < .5 else "dtos(born)"
    if key == "born": return f"ctod('{r.randint(1, 12):02d}/{r.randint(1, 28):02d}/{r.randint(1950, 2030)}')" if r.random() < .5 else "born"
    if DB and key.startswith("left"): return f"\"{word()[:2]}\""       # (a longer one is cut by Clipper and us, and not found by dBASE)
    if DB and w == 6 and key != "code": return f"\"{word()[:6]}\""
    if key == "code" and DB: return f"\"{word()[:5]}\""
    if key.startswith("dto"): return f"\"{r.choice(['', '19', '200', '1975', '2'])}\""
    if key.startswith("str"): return f"str({r.randint(-9, 40)}, 4)"
    return f"\"{word()}\"" if r.random() < .8 else r.choice(["name", "trim(name)"])
def state():
    if DB: print(f'? "{i}", recno(), eof(), bof() .and. .not. eof(), found(), deleted(), lastrec(), trim(name), pay, ' + ("qty, born" if cur == 1 else "code") + (', iif(eof(), "", trim(two->name)), iif(eof(), 0, two->pay)' if rel else "")); return
    print(f'? "{i}", recno(), eof(), bof(), found(), deleted(), lastrec(), trim(name), pay, ' + ("qty, born" if cur == 1 else "code") + (", trim(two->name), two->pay" if rel else ""))
def walk(back=False):                                   # all of it in order: only the numbers
    print("? 'walk'\n" + ("go bottom\ndo while .not. bof()" if back else "go top\ndo while .not. eof()") + "\n?? recno()\nskip" + (" -1" if back else "") + "\nenddo")
def fresh():                                            # Harbour moves with a record that is not in a UNIQUE index in ways of its own
    if order[cur] and uniq.get(ix[cur][order[cur] - 1][0]): print("go top")
def top():
    if order[cur] and uniq.get(ix[cur][order[cur] - 1][0]): return True
for i in range(L):
    k = r.randint(0, 40)
    if k < 6:
        key = r.choice(KEYS[cur]); nfile += 1; n = f"x{nfile}"; u = r.random() < .15
        if DB and u: print(f"index on {key} to {n} unique"); walk(); print("set index to"); ix[cur] = []; order[cur] = 0; state(); continue     # dBASE forgets what is appended then
        print(f"index on {key} to {n}" + (" unique" if u else "")); ix[cur] = [(n, key)]; uniq[n] = u; order[cur] = 1
        if DB: print("go top")
        if r.random() < .5: walk(r.random() < .3)
    elif k == 6 and ix[cur]:                            # several at once; they must be up to date, so they are made now
        many = []
        for _ in range(r.randint(2, 4)): key = r.choice(KEYS[cur]); nfile += 1; n = f"x{nfile}"; print(f"index on {key} to {n}"); many.append((n, key)); uniq[n] = False
        print("set index to " + ", ".join(n for n, _ in many)); ix[cur] = many; order[cur] = 1
    elif k == 7 and (not DB or ix[cur]): order[cur] = r.randint(DB, len(ix[cur])); print(f"set order to {order[cur]}"); fresh()
    elif k < 13 and order[cur]:
        soft = r.random() < .3 and not DB
        if soft: print("set softseek on")
        print(f"seek {value(ix[cur][order[cur] - 1][1])}")
        if soft: print("set softseek off")
    elif k < 15: print("go top" if k == 13 else "go bottom")
    elif k < 19:
        n = r.choice(['', '', '-1', '2', '-3', '10', '-40', '0'])
        print(f"if .not. {'bof' if '-' in n else 'eof'}()\nskip {n}\nendif" if DB else f"skip {n}")
    elif k == 19 and not top(): print(f"if lastrec() > 0\ngo max(1, min({r.randint(1, size + 5)}, lastrec()))\nendif")
    elif k < 23:
        for _ in range(r.choice([1, 1, 3, 12])): num1 += 1; print(f"append blank\nreplace id with {num1}, name with \"{word()}\", pay with {r.randint(-99, 999)}.{r.randint(0, 99):02d}")
        if rel: print("skip 0")            # (where a new record leads, Harbour says in ways of its own)
        fresh()
    elif k < 26: print(f"replace {r.choice(['name with ' + chr(34) + word() + chr(34), 'pay with pay + 7', 'pay with ' + str(r.randint(0, 9))])}"); fresh()
    elif k < 28 and DB:                                 # (with order 0 dBASE does not keep its indexes up)
        print(f"set index to\nreplace all name with left(name, 2), pay with -pay for {cond()}")
        for n, key in ix[cur]: print(f"index on {key} to {n}")
        if ix[cur]: print("set index to " + ", ".join(n for n, _ in ix[cur]) + f"\nset order to {order[cur]}")
        print("go top")
    elif k < 28:                                        # many keys change; in natural order, as what is met in a changing order is another matter
        print(f"set order to {order[cur] if DB else 0}\nreplace all {r.choice(['name with ' + chr(34) + word() + chr(34), 'pay with -pay', 'pay with ' + str(r.randint(0, 9)), 'name with upper(name)', 'name with left(name, 2)'])}" + (f" for {cond()}" if r.random() < .8 else "") + f"\nset order to {order[cur]}\ngo top")
    elif k == 28: print(f"delete for {cond()}\ngo top")
    elif k == 29: print(f"recall all\ngo top")
    elif k == 30 and r.random() < .5: print("pack\ngo top")
    elif k == 31: deleted = not deleted; print(f"set deleted {'on' if deleted else 'off'}"); print("go top")
    elif k == 32: print("set filter to " + (cond() if r.random() < .5 else "")); print("go top")
    elif k == 33: print(f"count to n for {cond()}\n? n\ngo top")
    elif k == 34: walk(r.random() < .3); print("go top")
    elif k == 35 and cur == 1:
        if rel: rel = None; print("set relation to")
        else:
            nfile += 1; rel = r.choice(["name", "pay"]); print(f"select 2\nindex on {rel} to x{nfile}\nselect 1\nset relation to {rel} into two\ngo top"); ix[2] = [(f"x{nfile}", rel)]; order[2] = 1; uniq[f"x{nfile}"] = False
    elif k == 36 and not rel: cur = 3 - cur; print(f"select {cur}")
    elif k == 37:
        nfile += 1; ks = r.sample(["name", "pay"] + (["qty", "born"] if cur == 1 else ["code"]), r.randint(1, 2))
        if DB: print("go top\ncount to n\nif n > 1")
        print(f"sort on {', '.join(q + r.choice(['', '', ' /d', ' /a'] + ([' /c', ' /cd'] if q in ('name', 'code') else [])) for q in ks)}, id to s{nfile}" + (f" for {cond()}" if r.random() < .4 else "") + ("\nendif" if DB else "") + "\ngo top")
    elif k == 38 and order[cur] and ix[cur][order[cur] - 1][1] in ("name", "pay", "born"): nfile += 1; print(f"total on {ix[cur][order[cur] - 1][1]} to s{nfile} fields pay" + (f" for {cond()}" if r.random() < .4 else "") + "\ngo top")
    elif k == 39 and order[cur]: print("reindex"); print("go top")
    elif k == 40 and not DB and cur == 1 and not rel and size < 100:
        nfile += 2
        print(f"set order to 0\ngo top\njoin with two to s{nfile} for {r.choice(['name = two->name', 'pay < two->pay', 'left(name, 1) = left(two->name, 1)'])} fields id, name, two->code\nset order to {order[cur]}\ngo top\nselect 2\ngo top\nselect 1")
    else: print("* ")
    state()
for cur in 1, 2: print(f"select {cur}\nset filter to\nset deleted off"); walk()
print("close databases")

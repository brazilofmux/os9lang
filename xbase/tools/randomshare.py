#!/usr/bin/env python3
# randomshare.py SEED HOW_MANY STEPS FOLDER: programs w1.prg ... for several processes that use one table at the same time, with
# setup.prg and check.prg. Each says at its end what it did: check.prg says what is in the table, and sharecheck.py compares
import random, sys
seed, many, steps, folder = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
r = random.Random(seed)
def write(name, s): open(f"{folder}/{name}.prg", "w").write(s)
write("setup", """set talk off
set safety off
create acc (code C 6, n N 8, x N 6, y N 6, by N 2, note M)
for i = 1 to 40
append blank
replace code with "K" + str(mod(i * 7, 40), 3), x with i, y with 1000 - i
next
index on code to acode
index on str(x, 6) + code to ax
use
""")
for w in range(1, many + 1):
    o = [f"""set talk off
set exclusive off
begun = time()
store 0 to added, apps, dels, busy, bad, memos, again
do while .t.
use acc index acode, ax
if .not. neterr()
exit
endif
enddo"""]
    o.append(f"set alternate to r{w}\nset alternate to")         # they wait for each other
    for i in range(1, many + 1): o.append(f'do while .not. file("r{i}.txt")\nenddo')
    times = max(1, steps // 200)
    o.append(f"for again = 1 to {times}")
    for i in range(steps // times):
        k = r.randrange(12)
        go = r.choice([f"go {r.randrange(1, 41)}", f'set order to 1\nseek "K{r.randrange(40):3d}"', f"go top\nskip {r.randrange(30)}"])
        if k < 4:
            m = r.randrange(1, 9)
            o.append(f"set order to {r.randrange(3)}\n{go}\nif .not. eof()\nif rlock()\nif x + y <> 1000\nbad = bad + 1\nendif\nreplace n with n + {m}, x with x + {m}, y with 1000 - x\nadded = added + {m}\n{'unlock' if r.randrange(3) else ''}\nelse\nbusy = busy + 1\nendif\nendif")
        elif k < 6:
            o.append(f"append blank\nif neterr()\nbusy = busy + 1\nelse\nreplace code with \"W{w}{i:3d}\" + chr(64 + again), x with {r.randrange(900)}, by with {w}, y with 1000 - x\napps = apps + 1\n{'unlock' if r.randrange(3) else ''}\nendif")
        elif k == 6:
            o.append(f"if flock()\nreplace all n with n + 1 for recno() <= 40\nadded = added + 40\nunlock\nelse\nbusy = busy + 1\nendif")
        elif k == 7:
            o.append(f"{go}\nif .not. eof() .and. .not. deleted()\nif rlock() .and. .not. deleted()\ndelete\ndels = dels + 1\nendif\nunlock\nendif")
        elif k == 8:
            o.append(f"{go}\nif .not. eof()\nif rlock()\nreplace note with \"{w}:\" + replicate(\"{chr(96 + w)}\", {r.randrange(1, 200)})\nmemos = memos + 1\nendif\nunlock\nendif")
        elif k == 9:
            o.append("count for x + y <> 1000 .and. x + y <> 0 to c\nbad = bad + c")
        elif k == 10:      # the order of an index, gone through while the others change it
            o.append(f"set order to {r.randrange(1, 3)}\ngo top\nc = 0\nl = ' '\ndo while .not. eof() .and. c < 15\nc = c + 1\nskip\nenddo")
        else:
            o.append("go bottom\nif len(note) > 0\nif left(note, 1) <> ' ' .and. substr(note, 2, 1) <> ':'\nbad = bad + 1\nendif\nendif")
    o.append(f'next\nuse\n? "did", {w}, added, apps, dels, busy, bad, memos\n? "from", begun, "to", time()\n')
    write(f"w{w}", "\n".join(o))
write("check", """set talk off
use acc index acode, ax
sum n to s
count for deleted() to d
count for by > 0 to a
count for x + y <> 1000 to bad
? "has", s, a, d, bad
for i = 1 to 2
set order to i
go top
c = 0
last = " "
do while .not. eof()
k = iif(i = 1, code, str(x, 6) + code)
if k < last
? "order", recno()
endif
last = k
c = c + 1
skip
enddo
if c <> reccount()
? "index", i, c, reccount()
endif
next
set order to 0
go top
do while .not. eof()
if len(note) > 0
if substr(note, 2, 1) <> ":" .or. replicate(substr(note, 3, 1), len(note) - 2) <> substr(note, 3) .or. asc(substr(note, 3, 1)) - 96 <> val(left(note, 1))
? "memo", recno(), note
endif
endif
skip
enddo
? "done"
""")

#!/usr/bin/env python3
"""layout.py FOLDER OUT PAGES...: which functions share a page, and which are in every page, for c3 -p.

FOLDER has: *.no, what c2n wrote (for the sizes); NAME.t, traces: two bytes for each call and return, the function that runs then; NAME.i, their
names; pages, the search (../../basic/tools/pages.c). For each number of pages, and for several sizes of what is in every page, it searches for
SECS seconds, JOBS at once, and the one with the least cost is written to OUT.

What it costs, in units of 75 cycles: a call or a return to a page that is in a window 2, to another one 5. In the same page it is nearly nothing,
so small functions that are called often are worth a copy in each page. But what these call that is not in every page always costs a call."""
import collections, glob, os, re, subprocess, sys
T, out = sys.argv[1:3]; counts = [int(x) for x in sys.argv[3:]]; CAP = 7670; SECS = os.environ.get("SECS", "40"); JOBS = int(os.environ.get("JOBS", "14"))
def sizes(f):                                   # of the functions, from what c2 wrote: see there
    b = open(f, "rb").read(); g = lambda i, n=2: int.from_bytes(b[i:i + n], "big"); i = g(4, 4) + 6; r = {}
    while g(i):
        kind = b[i + 2]; size = g(i + 3); i += 5
        if kind == 3: continue
        i += 8; i += 2 + 2 * g(i)
        if kind & 15 == 1: e = b.index(0, i); r[b[i:e].decode()] = size; i = e + 1
    return r
size = {}
for f in glob.glob(T + "/*.no"):
    for n, k in sizes(f).items(): size[n] = max(k, size.get(n, 0))
traces = []
for f in sorted(glob.glob(T + "/*.t")):
    ids = {int(m[1]): m[2] for m in re.finditer(r"@(\d+) (\S+)", open(f[:-1] + "i", errors="replace").read())}
    b = open(f, "rb").read(); traces.append([ids[b[i] * 256 + b[i + 1]] for i in range(0, len(b) - 1, 2)])
calls = collections.Counter()                   # (from, to)
for t in traces:
    st = []
    for n in t:
        if len(st) > 1 and st[-2] == n: st.pop()
        else:
            if st: calls[st[-1], n] += 1
            st.append(n)
names = sorted({n for t in traces for n in t} & set(size))
def every(limit):                               # one after the other, that which gains the most for its size
    E = []; room = limit
    while 1:
        best = None
        for n in names:
            if n in E or size[n] > room or n == "main": continue
            gain = sum(k * (2 if a in E else 1.2) for (a, b), k in calls.items() if b == n and a != n) - sum(k * 1.0 for (a, b), k in calls.items() if a == n and b in size and b not in E and b != n)
            if gain > 0 and (not best or gain / size[n] > best[0]): best = gain / size[n], n
        if not best: return E
        E.append(best[1]); room -= size[best[1]]
jobs = []; seen = set()
for limit in (0, 200, 400, 700, 1000, 1400):
    E = every(limit); fixed = sum(size[n] for n in E); rest = [n for n in names if n not in E]; num = {n: i + 1 for i, n in enumerate(rest)}
    for pages in counts:
        if (tuple(E), pages) in seen: continue
        seen.add((tuple(E), pages)); d = f"{T}/{limit}_{pages}"; load = [0] * pages; ok = 1
        with open(d + ".s", "w") as f:
            for n in sorted(rest, key=lambda n: -size[n]):
                k = min(range(pages), key=lambda k: load[k]); load[k] += size[n]; f.write(f"{num[n]} {size[n]} {k}\n")
        if max(load) > CAP - fixed: continue
        extra = 0; files = []
        for j, t in enumerate(traces):
            o = bytearray(); last = None; st = []
            for n in t:
                if n in num: o += num[n].to_bytes(2, "big")
            open(f"{d}.{j}", "wb").write(o); files.append(f"{d}.{j}")
        extra = sum(2 * k for (a, b), k in calls.items() if a in E and b in num)        # (half of them were counted, or more)
        for seed in (1, 2): jobs.append((E, pages, rest, extra, subprocess.Popen([T + "/pages", d + ".s", str(CAP - fixed), str(pages), str(seed), SECS] + files, stdout=subprocess.PIPE, text=True, env=dict(os.environ, CROSS="2", MISS="3", WINDOWS=os.environ.get("WINDOWS", "2")))))
        while sum(j[4].poll() is None for j in jobs) >= JOBS: jobs[[j[4].poll() is None for j in jobs].index(True)][4].wait()
best = None
for E, pages, rest, extra, p in jobs:
    text = p.stdout.read().split("\n"); p.wait(); cost = int(text[0].split()[0]) + extra
    print(f"{pages} pages, {sum(size[n] for n in E):5} bytes in each: {cost}")
    cost = int(cost * (1 + pages / 100))        # (a page more is 7680 bytes more to load)
    if not best or cost < best[0]: best = cost, E, pages, [(rest[int(a) - 1], int(b)) for a, b in (l.split() for l in text[1:-1])]
cost, E, pages, where = best
with open(out, "w") as f:
    if E: print(*E, file=f)
    for k in range(pages): print("page", *[n for n, p in where if p == k], file=f)
print("in every page:", *E)

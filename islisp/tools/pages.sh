#!/bin/bash
# pages.sh [PAGES]: which functions share a page of code: written to src/pages. As ../c/tools/pages.sh, which says more: the fewest
# changes of page, and calls from one to another, while the programs of tests/pages/ are compiled and run, with 3 windows. The machine is one of the functions.
# Build first and after
cd "$(dirname "$0")/.." || exit 1
N=${1:-6}; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; export WINDOWS=3 CROSS=1 ISLISP=build/islisp.img
cat > "$T/hook.c" <<'C'
#include <stdio.h>
#include <dlfcn.h>
#include <stdlib.h>
#define NO __attribute__((no_instrument_function))
static void *seen[1024]; static int ids[1024], n, st[10000], d; static FILE *f;
static NO int idof(void *p) { unsigned h = ((unsigned long)p >> 2) & 1023; while (seen[h] && seen[h] != p) h = (h + 1) & 1023;
    if (!seen[h]) { Dl_info i; seen[h] = p; ids[h] = ++n; dladdr(p, &i); fprintf(stderr, "@%d %s\n", n, i.dli_sname ? i.dli_sname : "?"); } return ids[h]; }
static NO void put(int k) { if (!f) f = fopen(getenv("TRACE"), "wb"); putc(k >> 8, f); putc(k & 255, f); }
NO void __cyg_profile_func_enter(void *a, void *b) { int k = idof(a); st[++d] = k; put(k); }
NO void __cyg_profile_func_exit(void *a, void *b) { d--; if (d > 0) put(st[d]); }
C
for f in lib/graph lib/sound tools/gmodel; do clang -w -O0 -finstrument-functions -Dgkey=gpicture -Ibuild/inc -c -o "$T/m_${f#*/}.o" ../c/$f.c || exit 1; done
cc -O3 -o "$T/pages" ../basic/tools/pages.c -lm && clang -w -O0 -DBUILD=$(cat src/*.[ch] | cksum | awk '{ print $1 % 32000 + 1 }') -Ibuild/inc -finstrument-functions -o "$T/tr" src/{cells,run,num,seq,objects,read,print,stream,image,draw,compile,main,model}.c "$T/hook.c" "$T"/m_*.o || exit 1
for p in tests/pages/*.lsp; do TRACE="$T/$(basename $p .lsp).t" "$T/tr" $p 2> "$T/$(basename $p .lsp).i" > /dev/null; done
python3 - "$T" $N <<'E2' || exit 1
import glob, re, sys
T, pages = sys.argv[1], int(sys.argv[2])
def sizes(f):                                   # of the functions, from what c2 wrote: see there
    b = open(f, "rb").read(); g = lambda i, n=2: int.from_bytes(b[i:i + n], "big"); i = g(4, 4) + 6; r = {}
    while g(i):
        kind = b[i + 2]; size = g(i + 3); i += 5
        if kind == 3: continue
        i += 8; i += 2 + 2 * g(i)
        if kind & 15 == 1: e = b.index(0, i); r[b[i:e].decode()] = size; i = e + 1
    return r
size = {}
for f in glob.glob("build/*.o") + ["../c/build/l_graphn.o"]: size.update(sizes(f))
ids = {t[:-2]: {int(m[1]): m[2] for m in re.finditer(r"@(\d+) (\S+)", open(t[:-1] + "i", errors="replace").read())} for t in glob.glob(T + "/*.t")}
own = {n for d in ids.values() for n in d.values()}
each = open("src/pages").read().split("page")[0].split()         # these are in every page: they stay so
names = sorted(n for n in size if (n in own or n == "lm") and n not in each); num = {n: i + 1 for i, n in enumerate(names)}
load = [0] * pages
with open(T + "/sizes", "w") as f:
    for n in sorted(names, key=lambda n: -size[n]):
        k = min(range(pages), key=lambda k: load[k]); load[k] += size[n]; f.write(f"{num[n]} {size[n]} {k}\n")
print(sum(load), "bytes,", max(load), "in a page")
room = 7670 - sum(size[n] for n in each); open(T + "/room", "w").write(str(room))
if max(load) > room: sys.exit("more pages, please")
open(T + "/names", "w").write("\n".join(names))
for p in ids:
    b = open(p + ".t", "rb").read(); o = bytearray(); was = 0
    for i in range(0, len(b), 2):
        k = ids[p][b[i] * 256 + b[i + 1]]
        if k in each: continue
        k = num.get(k, num["lm"])       # what the CoCo does not have is in model.c
        if k != was: o += bytes((k >> 8, k & 255)); was = k
    open(p + ".tr", "wb").write(o); print(p.split("/")[-1], len(o) // 2, "calls and returns")
    if len(o) < 5000: sys.exit("that program did not run: build first")
E2
for j in 1 2 3 4 5 6 7 8; do "$T/pages" "$T/sizes" $(cat "$T/room") "$N" $j "${SECS:-40}" "$T"/*.tr > "$T/r$j" & done; wait
r=$(for j in 1 2 3 4 5 6 7 8; do echo "$(head -1 "$T/r$j") $j"; done | sort -n | head -1); echo "page changes (now, before, search): $r"
python3 - "$T" "${r##* }" "$N" <<'E2' > "$T/new" && [ -s "$T/new" ] && mv "$T/new" "src/pages"
import sys
T, j, n = sys.argv[1:]; names = open(T + "/names").read().split(); page = {}
for l in open(f"{T}/r{j}").read().split("\n")[1:-1]:
    a, b = map(int, l.split()); page.setdefault(b, []).append(names[a - 1])
print(*open("src/pages").read().split("page")[0].split())
for k in range(int(n)): print("page", *page.get(k, []))
E2

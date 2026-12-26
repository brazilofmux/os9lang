#!/bin/bash
# pages.sh PAGES: which functions of c1 share a page, written to src/c1.pages. A change of page takes about 2,600
# cycles. This counts them while c1 compiles c1, c2 and c3 (with a copy that notes each call and return) and looks
# for the layout with the fewest: 8 searches of SECS=40 seconds at once. To be done again when a function that is
# called often is new, or much larger. Build first and after.
cd "$(dirname "$0")/.." || exit 1
N=${1:-4}; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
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
cc -O3 -o "$T/pages" ../basic/tools/pages.c -lm && clang -w -O0 -finstrument-functions -Isrc -Ibuild -o "$T/c1" src/c1.c "$T/hook.c" || exit 1
build/c1 -S -Iinclude -Isrc -Ibuild src/c1.c "$T/t" && python3 ../pascal/tools/pasm.py -C -l -c src/c1.pages "$T/t" build/c.lib "$T/x" > "$T/lst" || exit 1
for p in c1 c2 c3; do TRACE="$T/$p.t" "$T/c1" -Iinclude -Isrc -Ibuild src/$p.c "$T/p" 2> "$T/$p.i"; done
python3 - "$T" <<'P'
import re, sys
T = sys.argv[1]; size, page = {}, {}
for l in open(T + "/lst"):
    m = re.match(r"(\d+):\w+\s+(\d+) bytes, frame\s+\d+\s+(\S+)", l)
    if m and m[3] not in size: size[m[3]] = int(m[2]); page[m[3]] = int(m[1])
ids = {p: {int(m[1]): m[2] for m in re.finditer(r"@(\d+) (\S+)", open(f"{T}/{p}.i", errors="replace").read())} for p in ("c1", "c2", "c3")}
own = {n for d in ids.values() for n in d.values()}
names = sorted(n for n in size if n in own); num = {n: i + 1 for i, n in enumerate(names)}
open(T + "/sizes", "w").writelines(f"{num[n]} {size[n]} {page[n]}\n" for n in names); open(T + "/names", "w").write("\n".join(names))
for p in ids:
    b = open(f"{T}/{p}.t", "rb").read(); o = bytearray()
    for i in range(0, len(b), 2): k = num[ids[p][b[i] * 256 + b[i + 1]]]; o += bytes((k >> 8, k & 255))
    open(f"{T}/{p}.tr", "wb").write(o)
P
for j in 1 2 3 4 5 6 7 8; do "$T/pages" "$T/sizes" 7670 "$N" $j "${SECS:-40}" "$T"/*.tr > "$T/r$j" & done; wait
r=$(for j in 1 2 3 4 5 6 7 8; do echo "$(head -1 "$T/r$j") $j"; done | sort -n | head -1); echo "page changes (now, before, search): $r"
python3 - "$T" "${r##* }" "$N" <<'P' > "$T/new" && [ -s "$T/new" ] && mv "$T/new" src/c1.pages
import sys
T, j, n = sys.argv[1:]; names = open(T + "/names").read().split(); page = {}
for l in open(f"{T}/r{j}").read().split("\n")[1:-1]:
    a, b = map(int, l.split()); page.setdefault(b, []).append(names[a - 1])
for k in range(int(n)): print("page", *page.get(k, []))
P

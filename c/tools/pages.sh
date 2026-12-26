#!/bin/bash
# pages.sh c1|c2|c2n|c3 PAGES: which functions of a part of the compiler, in native code, share a page, written to src/PART.pages.
# A change of page takes about 2,600 cycles. This counts them while the part compiles c1, c2 and c3 (with a copy that
# notes each call and return) and looks for the layout with the fewest: 8 searches of SECS=40 seconds at once. To be
# done again when a function that is called often is new, or much larger. Build first and after. OUT=folder: write there.
cd "$(dirname "$0")/.." || exit 1
P=$1; N=${2:-4}; OUT=${OUT:-src}; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
D=; s=$P; [ "$P" = c2n ] && { s=c2; D=-DNATIVE; }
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
cc -O3 -o "$T/pages" ../basic/tools/pages.c -lm && clang -w -O0 $D -finstrument-functions -Isrc -Ibuild -o "$T/tr" src/$s.c "$T/hook.c" || exit 1
for p in c1 c2 c3; do
    build/c1 -Iinclude -Isrc -Ibuild src/$p.c "$T/$p.p"; build/c2 "$T/$p.p" "$T/$p.o"
    case $P in c1) a="-Iinclude -Isrc -Ibuild src/$p.c $T/x";; c3) a="$T/$p.o build/clib $T/x";; *) a="$T/$p.p $T/x";; esac
    TRACE="$T/$p.t" "$T/tr" $a 2> "$T/$p.i"
done
build/c1 -Iinclude -Isrc -Ibuild $D src/$s.c "$T/p" && build/c2n "$T/p" "$T/no" || exit 1
python3 - "$T" $N <<'E2' || exit 1
import re, sys
T, pages = sys.argv[1], int(sys.argv[2])
def sizes(f):                                   # of the functions, from what c2 wrote: see there
    b = open(f, "rb").read(); g = lambda i, n=2: int.from_bytes(b[i:i + n], "big"); i = g(4, 4) + 6; r = {}
    while g(i):
        kind = b[i + 2]; size = g(i + 3); i += 5
        if kind == 3: continue
        i += 8; i += 2 + 2 * g(i)
        if kind & 15 == 1: e = b.index(0, i); r[b[i:e].decode()] = size; i = e + 1
    return r
size = sizes(T + "/no")
ids = {p: {int(m[1]): m[2] for m in re.finditer(r"@(\d+) (\S+)", open(f"{T}/{p}.i", errors="replace").read())} for p in ("c1", "c2", "c3")}
own = {n for d in ids.values() for n in d.values()}
names = sorted(n for n in size if n in own); num = {n: i + 1 for i, n in enumerate(names)}
load = [0] * pages
with open(T + "/sizes", "w") as f:
    for n in sorted(names, key=lambda n: -size[n]):
        k = min(range(pages), key=lambda k: load[k]); load[k] += size[n]; f.write(f"{num[n]} {size[n]} {k}\n")
if max(load) > 7670: sys.exit("more pages, please")
open(T + "/names", "w").write("\n".join(names))
for p in ids:
    b = open(f"{T}/{p}.t", "rb").read(); o = bytearray()
    for i in range(0, len(b), 2): k = num[ids[p][b[i] * 256 + b[i + 1]]]; o += bytes((k >> 8, k & 255))
    open(f"{T}/{p}.tr", "wb").write(o)
E2
for j in 1 2 3 4 5 6 7 8; do "$T/pages" "$T/sizes" 7670 "$N" $j "${SECS:-40}" "$T"/*.tr > "$T/r$j" & done; wait
r=$(for j in 1 2 3 4 5 6 7 8; do echo "$(head -1 "$T/r$j") $j"; done | sort -n | head -1); echo "$P: page changes (now, before, search): $r"
python3 - "$T" "${r##* }" "$N" <<'E2' > "$T/new" && [ -s "$T/new" ] && mv "$T/new" "$OUT/$P.pages"
import sys
T, j, n = sys.argv[1:]; names = open(T + "/names").read().split(); page = {}
for l in open(f"{T}/r{j}").read().split("\n")[1:-1]:
    a, b = map(int, l.split()); page.setdefault(b, []).append(names[a - 1])
for k in range(int(n)): print("page", *page.get(k, []))
E2

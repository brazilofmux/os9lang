#!/bin/bash
# pages.sh c1|c2|c2n|c3 "PAGES...": which functions of a part of the compiler, in native code, share a page, and which are in every page: written
# to src/PART.pages. It notes each call and return while the part compiles c1, c2 and c3, and for c2, c2n and c3 also a COBOL program; layout.py
# does the rest. To be done again when a function that is called often is new, or much larger. Build first and after. OUT=folder: write there.
cd "$(dirname "$0")/.." || exit 1
P=$1; N=${2:-4 5}; OUT=${OUT:-src}; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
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
if [ "$P" != c1 ] && [ -x ../cobol/build/cob1 ]; then
    ../cobol/build/cob1 ../cobol/tests/arith.cob "$T/cob.p"; build/c2n "$T/cob.p" "$T/cob.o"
    if [ "$P" = c3 ]; then a="$T/cob.o ../cobol/build/coblib $T/x"; else a="$T/cob.p $T/x"; fi; TRACE="$T/cob.t" "$T/tr" $a 2> "$T/cob.i"
fi
build/c1 -Iinclude -Isrc -Ibuild $D src/$s.c "$T/p" && build/c2n "$T/p" "$T/p.no" || exit 1
python3 tools/layout.py "$T" "$OUT/$P.pages" $N

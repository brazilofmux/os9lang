#!/bin/sh
# Pascal's runtime for crun, build/p7lib, from lib/rt: in native code. After ../c/tools/build.sh
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
C=../c; o=; rm -f build/p7lib
for f in lib/rt/*.c; do n=build/rt_$(basename "$f" .c); $C/build/c1 "-I$C/include" "$f" build/rt.p2 && $C/build/c2n build/rt.p2 $n.o || { echo "$f failed"; exit 1; }; o="$o $n.o"; done
$C/build/c3 -l build/p7lib $o

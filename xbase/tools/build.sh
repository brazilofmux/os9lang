#!/bin/sh
# Build xBase: build/xbase for this computer, and build/xbase.pc for the CoCo: C's P-code, made by our C (build that first)
cd "$(dirname "$0")/.." && mkdir -p build || exit 1; C=../c
rm -f build/xbase build/xbase.pc build/command build/*.o
S="num text memo form report date vars expr run out cmd disk table share ndx sort data order array prog pict screen get word edit design main os"
m=; for f in $S; do m="$m src/$f.c"; done
clang -std=c89 -Wall -Wextra -Wno-unused-parameter -Wno-comment -Wno-empty-body -Wno-implicit-fallthrough -Wno-misleading-indentation -Wno-sign-compare -Wno-dangling-else -Wno-deprecated-declarations -g -O1 \
    -fsanitize=address,undefined -fno-sanitize-recover=all -o build/xbase $m || exit 1
o=; for f in $S; do $C/build/c1 -DOS9 -I$C/include src/$f.c build/t.p && $C/build/c2n build/t.p build/$f.o || { echo "in $f.c"; exit 1; }; o="$o build/$f.o"; done
printf 'NAME\tmacro\n\tfcs\t/xbase/\n\tendm\nPROG\tmacro\n\tfcc\t"@xbase0 "\n\tendm\n' > build/command.inc
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c 'cd /w/xbase/build && lwasm -3 -f os9 -I . -o command ../../c/engine/command.asm'
[ -s build/command ] || exit 1
$C/build/c3 $([ -f src/pages ] && echo -p src/pages) $o $C/build/clib build/xbase.pc && ls -l build/xbase.pc || exit 1
# the same for a 6809: build/9/xbase.pc
mkdir -p build/9 && rm -f build/9/*; o=
for f in $S; do $C/build/c1 -DOS9 -I$C/include src/$f.c build/t.p && $C/build/c2n -9 build/t.p build/9/$f.o || { echo "in $f.c"; exit 1; }; o="$o build/9/$f.o"; done
$C/build/c3 $([ -f src/pages ] && echo -p src/pages) $o $C/build/clib9 build/9/xbase.pc && ls -l build/9/xbase.pc

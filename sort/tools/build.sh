#!/bin/sh
# Build dsort: build/dsort for this computer; for the CoCo build/dsort.pc (build/9/dsort.pc for a 6809) and the command build/command.
# Build C first (../c/tools/build.sh)
cd "$(dirname "$0")/.." && mkdir -p build/9 || exit 1; C=../c
rm -f build/dsort build/dsort.pc build/command build/*.o build/9/*
S="src/dsort.c ../cobol/lib/sorter.c ../xbase/src/sort.c ../xbase/src/disk.c"; I="-I../cobol/lib -I../xbase/src"
clang -std=c89 -Wall -Wextra -Wno-comment -Wno-sign-compare -Wno-parentheses -Wno-dangling-else -Wno-misleading-indentation -Wno-deprecated-declarations -Wno-unused-parameter -g -O1 \
    -fsanitize=address,undefined -fno-sanitize-recover=all $I -o build/dsort $S || exit 1
o=; q=; for f in $S; do n=$(basename $f .c)
    $C/build/c1 -DOS9 $I -I$C/include $f build/t.p && $C/build/c2n build/t.p build/$n.o && $C/build/c2n -9 build/t.p build/9/$n.o || { echo "in $f"; exit 1; }; o="$o build/$n.o"; q="$q build/9/$n.o"; done
printf 'NAME\tmacro\n\tfcs\t/dsort/\n\tendm\nPROG\tmacro\n\tfcc\t"@dsort0 "\n\tendm\n' > build/command.inc
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c 'cd /w/sort/build && lwasm -3 -f os9 -I . -o command ../../c/engine/command.asm'
[ -s build/command ] || exit 1
$C/build/c3 -p src/pages $o $C/build/clib build/dsort.pc && $C/build/c3 -p src/pages $q $C/build/clib9 build/9/dsort.pc && ls -l build/dsort.pc build/9/dsort.pc

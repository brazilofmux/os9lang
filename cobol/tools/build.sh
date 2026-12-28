#!/bin/sh
# Build the COBOL compiler: build/cob1 for this computer, build/cob1.pc for the CoCo, and the runtime, build/coblib. Build C first (../c/tools/build.sh)
cd "$(dirname "$0")/.." && mkdir -p build || exit 1; C=../c
rm -f build/r_*.o build/cob1 build/coblib build/cobol build/cob1.pc
python3 - <<'P' || exit 1
import re
w = sorted(open("src/words.txt").read().split())
open("build/words.h", "w").write("".join(f'W({x.replace("-", "_")}, "{x}")\n' for x in w))
P
S="text gen data screen expr files tables report sort fd func more special calls verbs main"; m=; for f in $S; do m="$m src/$f.c"; done
clang -std=c89 -Wall -Wextra -Wno-comment -Wno-sign-compare -Wno-deprecated-declarations -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=all -Ibuild -I$C/src -I$C/include/.. -Itools/host -o build/cob1 $m || exit 1
X="../xbase/src/disk.c ../xbase/src/ndx.c ../xbase/src/sort.c"        # xBase's: table.c needs them
o=; for f in lib/*.c $X; do n=build/r_$(basename "$f" .c).o; $C/build/c1 -DOS9 -DTREE -I$C/include -I../xbase/src "$f" build/t.p && $C/build/c2n build/t.p "$n" || { echo "$f failed"; exit 1; }; o="$o $n"; done
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c 'cd /w/cobol/build; rm -f num; timeout 60 lwasm -3 -f raw --pragma=nodollarlocal,autobranchlength -I ../../c/build -I ../../c/engine -I ../../engine -l -o num ../lib/num.asm > num.lst'
[ -s build/num ] && python3 $C/tools/asmobj.py cb_n build/num build/r_n.o var cb_ws > /dev/null || { echo "num.asm failed"; exit 1; }
o="$o build/r_n.o"
l="$C/build/l_gfx.o $C/build/l_farasm.o"; for f in $C/lib/*.c; do l="$l $C/build/l_$(basename "$f" .c)n.o"; done
$C/build/c3 -l build/coblib $o $l
# the same for a 6809: build/coblib9 (../engine/to9.py)
mkdir -p build/9; rm -f build/9/* build/coblib9; python3 ../engine/to9.py -I ../c/engine lib/num.asm build/9/num.asm || exit 1
podman run -i --rm localhost/cmoc:latest sh -c 'mkdir /tmp/9 && cd /tmp/9 && cat > num.asm && timeout 60 lwasm -9 -f raw --pragma=nodollarlocal -l -o num num.asm > num.lst; tar cf - num num.lst' < build/9/num.asm | tar xf - -C build/9
[ -s build/9/num ] && python3 $C/tools/asmobj.py cb_n build/9/num build/9/r_n.o var cb_ws > /dev/null || { echo "num.asm failed for the 6809"; exit 1; }
o=build/9/r_n.o; for f in lib/*.c $X; do n=build/9/r_$(basename "$f" .c).o; $C/build/c1 -DOS9 -DTREE -I$C/include -I../xbase/src "$f" build/t.p && $C/build/c2n -9 build/t.p "$n" || { echo "$f failed"; exit 1; }; o="$o $n"; done
l="$C/build/l_gfx9.o $C/build/l_farasm9.o"; for f in $C/lib/*.c; do l="$l $C/build/l_$(basename "$f" .c)9.o"; done
$C/build/c3 -l9 build/coblib9 $o $l
[ -n "$HOSTONLY" ] && exit 0
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c 'cd /w/cobol/build; timeout 60 lwasm -3 -f os9 -DCOBOL -o cobol ../../c/engine/cc.asm'
[ -s build/cobol ] || { echo "cobol failed"; exit 1; }      # the command
rm -rf build/coco; python3 tools/messages.py build/coco > /dev/null || exit 1
o=; q=; for f in $S messages; do $C/build/c1 -DOS9 -DMESSAGES -Ibuild -Isrc -I$C/src -I$C/include build/coco/$f.c build/t.p && $C/build/c2n build/t.p build/$f.o && $C/build/c2n -9 build/t.p build/9/$f.o || { echo "in $f.c"; exit 1; }; o="$o build/$f.o"; q="$q build/9/$f.o"; done
$C/build/c3 $([ -f src/pages ] && echo -p src/pages) $o $C/build/clib build/cob1.pc && $C/build/c3 $([ -f src/pages ] && echo -p src/pages) $q $C/build/clib9 build/9/cob1.pc && ls -l build/cob1.pc

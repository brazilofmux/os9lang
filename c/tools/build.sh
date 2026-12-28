#!/bin/sh
# Build the compiler (build/c1, c2 and c3, with clang), the engine (build/crun) and the library: build/clib
# for c3, build/c.lib for pasm.py, which does what c2 and c3 do. Then the same programs for the CoCo
# (build/*.pc), with the command c89.
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
rm -f build/gfx build/far build/c1 build/c2 build/c2n build/c3 build/crun build/crunlib build/crunerr build/c89 build/c.lib build/clib build/*.pc
python3 ../pascal/tools/pasm.py -C --inc build/tables.inc || exit 1
CF="-std=c89 -pedantic -Wall -Wextra -Wno-comment -Wno-sign-compare -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=all"
for p in c1 c2 c3; do
    clang $CF -o build/$p -Isrc -Ibuild src/$p.c || exit 1
done
clang -DNATIVE $CF -o build/c2n -Isrc -Ibuild src/c2.c || exit 1       # c2 that makes native code
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c '
    cd /w/c/build && timeout 60 lwasm -3 -f os9 -I . -I ../engine -I ../../engine -l -o crun ../engine/crun.asm > crun.lst && os9 ident crun && lwasm -3 -f os9 -o c89 ../engine/cc.asm &&
    timeout 60 lwasm -3 -f raw --pragma=nodollarlocal -I . -I ../engine -I ../../engine -l -o crunlib ../engine/crunlib.asm > crunlib.lst &&
    timeout 60 lwasm -3 -f raw --pragma=nodollarlocal -I . -I ../engine -I ../../engine -l -o crunerr ../engine/crunerr.asm > crunerr.lst &&
    timeout 60 lwasm -3 -f raw --pragma=nodollarlocal,autobranchlength -I . -I ../engine -I ../../engine -l -o gfx ../lib/gfx.asm > gfx.lst &&
    timeout 60 lwasm -3 -f raw --pragma=nodollarlocal,autobranchlength -I . -I ../engine -I ../../engine -l -o far ../lib/far.asm > far.lst' | grep -a "size\|rror"
[ -s build/crun ] && [ "$(wc -c < build/crun)" -le 7680 ] || { echo "crun is too large, or missing"; exit 1; }
[ -s build/crunlib ] && [ "$(wc -c < build/crunlib)" -le 7680 ] && [ -s build/crunerr ] || { echo "crunlib is too large, or missing"; exit 1; }
python3 -c 'a = open("build/crunlib", "rb").read(); open("build/crunlib", "wb").write(a.ljust(7680, b"\0") + open("build/crunerr", "rb").read())'     # the page, and what follows it
python3 tools/versions.py || exit 1
# the same for a 6809, in build/9: engine/to9.py writes the sources without the 6309's instructions
mkdir -p build/9 && rm -f build/9/* && python3 ../engine/to9.py engine/crun.asm build/9/crun.asm && python3 ../engine/to9.py engine/crunerr.asm build/9/crunerr.asm || exit 1
for k in 1 2 3; do python3 ../engine/to9.py -D LIB$k engine/crunlib.asm build/9/crunlib$k.asm || exit 1; done
for f in gfx far; do python3 ../engine/to9.py -I engine lib/$f.asm build/9/$f.asm || exit 1; done
(cd build/9 && tar cf - *.asm) | podman run -i --rm localhost/cmoc:latest sh -c '
    mkdir /tmp/9 && cd /tmp/9 && tar xf - && timeout 60 lwasm -9 -f os9 -l -o crun crun.asm > crun.lst
    for f in crunlib1 crunlib2 crunlib3 crunerr gfx far; do timeout 60 lwasm -9 -f raw --pragma=nodollarlocal -l -o $f $f.asm > $f.lst; done; tar cf - crun crun*[123r] gfx far *.lst' | tar xf - -C build/9
python3 -c 'import sys
r = lambda f: open("build/9/" + f, "rb").read()
p = [r("crunlib%d" % k) for k in (1, 2, 3)]
if len(r("crun")) > 7680 or max(map(len, p)) > 7680: sys.exit("crun or crunlib for the 6809 is too large")
open("build/9/crunlib", "wb").write(b"".join(a.ljust(7680, b"\0") for a in p) + r("crunerr"))' || exit 1
[ -s build/gfx ] && python3 tools/asmobj.py _gfx build/gfx build/l_gfx.o && [ -s build/far ] && python3 tools/asmobj.py _far build/far build/l_farasm.o &&
    python3 tools/asmobj.py _gfx build/9/gfx build/l_gfx9.o && python3 tools/asmobj.py _far build/9/far build/l_farasm9.o || exit 1
for f in lib/*.c; do build/c1 -S -Iinclude "$f" build/lib.p && cat build/lib.p >> build/c.lib || { echo "$f failed"; rm -f build/c.lib; exit 1; }; done
o=; m=; q=; r=
for f in lib/*.c; do n=build/l_$(basename "$f" .c); build/c1 -Iinclude "$f" build/lib.p && build/c2 build/lib.p $n.o && build/c2n build/lib.p ${n}n.o && { [ $f != lib/sound.c ] || build/c1 -DM6809 -Iinclude $f build/lib.p; } && build/c2n -9 build/lib.p ${n}9.o || { echo "$f failed"; exit 1; }; case $f in */graph.c|*/sound.c) o="$o ${n}n.o"; r="$r ${n}9.o";; *) o="$o $n.o"; r="$r $n.o";; esac; m="$m ${n}n.o"; q="$q ${n}9.o"; done    # (drawing and sound are native code in both)
build/c3 -l build/clib $o build/l_gfx.o build/l_farasm.o; build/c3 -l build/nlib $m build/l_gfx.o build/l_farasm.o; build/c3 -l9 build/clib9 $r build/l_gfx9.o build/l_farasm9.o; build/c3 -l9 build/lib9 $q build/l_gfx9.o build/l_farasm9.o
for p in c1 c2 c2n c3 cc0; do      # in native code
    l=; [ -f src/$p.pages ] && l="-p src/$p.pages"; s=$p; [ $p = c2n ] && { s=c2; l="$l -DNATIVE"; }
    tools/cc.sh -n $l -Ibuild src/$s.c -o build/$p.pc && tools/cc.sh -9 -DM6809 $l -Ibuild src/$s.c -o build/9/$p.pc || exit 1
done

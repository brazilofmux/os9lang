#!/bin/sh
# Build the compiler (build/p7, with Free Pascal) and the engine (build/prun).
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
S=src; rm -f build/prun build/reals build/pc
# G: the generator, pcode (for prun) or crun (for C's engine: build/p7n; ../docs/one-runner.md)
parts() { cat $S/head.pas $S/$1 $S/$G/const.pas $2 $S/types.pas $S/$G/type.pas $S/vars.pas \
    $S/$G/var.pas $S/scan.pas $S/$G/gen.pas $S/parse.pas; }
# the numbers of the instructions, oo and the name, from C's compiler
python3 -c "import re; t = re.sub(r'/\*.*?\*/', '', open('../c/src/ops.h').read(), flags=re.S)
for i, n in enumerate(re.findall(r'O\((\w+),', t)): print('   oo%s = %d;' % (n, i + 1))" > build/ops.pas
G=pcode; parts sizes.pas > build/p7.pas; parts sizes6309.pas > build/p7c.pas
G=crun; parts sizes.pas build/ops.pas > build/p7n.pas
for f in p7 p7n; do
    (cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -o$f $f.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
done
build/p7 lib/math.pas build/math.p && build/p7 build/p7c.pas build/p7c.p || exit 1
python3 tools/pasm.py --inc build/tables.inc && python3 tools/pasm.py --lib build/mathlib.p || exit 1
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c '
    cd /w/pascal/build && lwasm -3 -f raw -I ../engine -I ../../engine -l -o reals ../engine/reals.asm > reals.lst &&
    lwasm -3 -f os9 -I . -I ../engine -I ../../engine -l -o prun ../engine/prun.asm > prun.lst && os9 ident prun &&
    lwasm -3 -f os9 -o pc ../engine/pc.asm' | grep -a "size\|rror\|CRC"
for f in reals prun pc; do [ -s build/$f ] || { echo "build: no build/$f"; exit 1; }; done
# p7 and the assembler for the CoCo, compiled by p7; and the assembler for here
A=src/asm; python3 tools/pasm.py --pas build/optab.pas || exit 1
awk '/^procedure errortexts/ {e = 1} {print > (e ? "build/errtab.pas" : "build/mnetab.pas")}' build/optab.pas
cat $A/head.pas build/optab.pas.const $A/body.pas $A/arith.pas $A/mnem.pas build/mnetab.pas $A/work.pas $A/fuse.pas $A/out.pas build/errtab.pas $A/main.pas > build/pasm.pas
(cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -opasm pasm.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
build/p7 build/pasm.pas build/pasm.p || exit 1
python3 tools/pasm.py -c src/p7.calls build/p7c.p build/p7.pc && python3 tools/pasm.py -c src/asm/pasm.calls build/pasm.p build/pasm.pc

#!/bin/sh
# Build the compiler (build/bc here, bc.pc for the CoCo) and the engine (build/brun).
# Pascal must have been built.
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
P=../pascal; [ -f $P/build/p7 ] || { echo "build Pascal first: pascal/tools/build.sh"; exit 1; }
rm -f build/funcs build/strs build/dbls build/files build/extra build/brun build/bc build/bc.pc
cp src/bc.pas build/bc.pas
(cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -obc bc.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
$P/build/p7 src/bc.pas build/bc.p && python3 $P/tools/pasm.py build/bc.p build/bc.pc || exit 1
python3 $P/tools/pasm.py -B --inc build/tables.inc || exit 1
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c '
    cd /w/basic/build && for m in funcs strs dbls files extra; do timeout 60 lwasm -3 -f raw --pragma=nodollarlocal -I . -I ../engine -I ../../engine -l -o $m ../engine/$m.asm > $m.lst || exit; done; ls -l funcs strs dbls files extra &&
    timeout 60 lwasm -3 -f os9 -I . -I ../engine -I ../../engine -l -o brun ../engine/brun.asm > brun.lst && os9 ident brun' | grep -a "size\|rror\|root"
# a module can be at $E000, and from $FE00 on is not its own
[ -f build/brun ] && [ -f build/funcs ] && [ -f build/strs ] && [ -f build/dbls ] && [ -f build/files ] && [ -f build/extra ] && { [ "$(wc -c < build/brun)" -le 7680 ] || { echo "brun is too large"; exit 1; }; }

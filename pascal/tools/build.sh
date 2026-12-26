#!/bin/sh
# Build the compiler (build/p7, with Free Pascal) and the engine (build/prun).
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
S=src; rm -f build/prun build/reals
cat $S/head.pas $S/pcode/const.pas $S/types.pas $S/pcode/type.pas $S/vars.pas \
    $S/pcode/var.pas $S/scan.pas $S/pcode/gen.pas $S/parse.pas > build/p7.pas
(cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -op7 p7.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
build/p7 lib/math.pas build/math.p || exit 1
python3 tools/pasm.py --inc build/tables.inc || exit 1
podman run --rm --user 0:0 -v "$PWD":/w localhost/cmoc:latest sh -c '
    cd /w/build && lwasm -3 -f raw -I ../engine -l -o reals ../engine/reals.asm > reals.lst &&
    lwasm -3 -f os9 -I . -I ../engine -l -o prun ../engine/prun.asm > prun.lst && os9 ident prun' | grep -a "size\|rror\|CRC"

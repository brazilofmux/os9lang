#!/bin/sh
# Build the compiler (build/bc here, bc.pc for the CoCo) and the engine (build/brun).
# Pascal must have been built.
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
P=../pascal; [ -f $P/build/p7 ] || { echo "build Pascal first: pascal/tools/build.sh"; exit 1; }
rm -f build/bccmd build/brunlib build/funcs build/strs build/dbls build/files build/extra build/brun build/bc build/bc.pc build/bcasm build/bcasm.pc
python3 $P/tools/pasm.py -B --codes build/codes || exit 1
awk '/^ *{codes}$/ {while ((getline l < "build/codes") > 0) print l; next} {print}' src/bc.pas > build/bc.pas
(cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -obc bc.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
$P/build/p7 build/bc.pas build/bc.p && python3 $P/tools/pasm.py -c src/bc.pages build/bc.p build/bc.pc || exit 1
python3 $P/tools/pasm.py -B --inc build/tables.inc || exit 1
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c '
    cd /w/basic/build && for m in funcs strs dbls files extra; do timeout 60 lwasm -3 -f raw --pragma=nodollarlocal -I . -I ../engine -I ../../engine -l -o $m ../engine/$m.asm > $m.lst || exit; done; ls -l funcs strs dbls files extra &&
    timeout 60 lwasm -3 -f os9 -I . -I ../engine -I ../../engine -l -o brun ../engine/brun.asm > brun.lst && os9 ident brun &&
    timeout 60 lwasm -3 -f os9 -DBASIC -o bccmd ../../pascal/engine/pc.asm' | grep -a "size\|rror\|root"
# a module can be at $E000, and from $FE00 on is not its own
[ -f build/brun ] && [ "$(wc -c < build/brun)" -le 7680 ] || { echo "brun is too large, or missing"; exit 1; }
python3 $P/tools/pasm.py -B --lib build/brunlib
# a test of running from memory
$P/build/p7 tests/runner.pas build/runner.p && python3 $P/tools/pasm.py build/runner.p build/runner.pc || exit 1
# the assembler, in Pascal: build/bcasm for here, bcasm.pc for the CoCo
A=src/asm; B=$P/src/asm; python3 $P/tools/pasm.py -B --pas build/optab.pas || exit 1
awk '/^procedure errortexts/ {e = 1} {print > (e ? "build/errtab.pas" : "build/optable.pas")}' build/optab.pas
cat $A/head.pas build/optab.pas.const $A/body.pas $B/arith.pas build/optable.pas $A/spec.pas $A/work.pas $B/fuse.pas $A/final.pas $A/out1.pas $A/num.pas $A/out2.pas build/errtab.pas $A/main.pas > build/bcasm.pas
# (Free Pascal's temporary files can get the same name: here they are arguments 4 to 9)
sed 's/^program bcasm(output, main, sub, obj)/program bcasm(output, main, sub, obj, bytes, lits, dats, fixes, lines, digs)/' build/bcasm.pas > build/bcasmx.pas
(cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -obcasm bcasmx.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
$P/build/p7 build/bcasm.pas build/bcasm.p && python3 $P/tools/pasm.py -c src/asm/bcasm.pages build/bcasm.p build/bcasm.pc || exit 1
# the test of basic's compiler and assembler for lines, build/lines for here, lines.pc for the CoCo
for m in mac ext; do
    mkdir -p build/$m && cp src/basic/$m.pas build/$m/blocks.pas
    # (the messages for a program's file do not fit on the CoCo: FILE is for here)
    if [ $m = mac ]; then cp build/errtab.pas build/mac/messages.pas; else printf 'procedure errortexts;\nbegin end;\n' > build/ext/messages.pas; fi
    python3 tools/parts.py src/bc.pas src/basic.pas src/basic build/$m $A $B build > build/l$m.pas || exit 1
    perl -ne 'BEGIN {open F, "build/optab.pas.const"; @c = <F>} print /^ *\{codes\}$/ ? @c : $_' -i build/l$m.pas
done
sed -i.x -e 's/^program basic(input, output, out)/program basic(input, output, out, digs)/' -e 's/linesmax = 450/linesmax = 1000/' \
    -e "s/^      i := newplace(t, x); temp := i;/&  if i > 0 then writeln(output, '~', gadr[i], ' ', size(t, x));/" \
    -e "s/^   phase := scanning; li := 0/&; writeln(output, '~')/" \
    -e "s/^   running := false; quiet := false; phase := typing;/&  if framed then writeln(output, '~ run');/" build/lmac.pas  # (what is kept where, for edits.py)
(cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -olines lmac.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
$P/build/p7 build/lext.pas build/lines.p && python3 $P/tools/pasm.py -m -c src/basic/lines.pages build/lines.p build/lines.pc || exit 1

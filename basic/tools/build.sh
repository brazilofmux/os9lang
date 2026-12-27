#!/bin/sh
# Build the compiler (build/bc here, bc.pc for the CoCo) and the engine (build/brun).
# Pascal and C must have been built, and pascal/tools/rt.sh: the compilers and basic are programs in Pascal, for crun.
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
P=../pascal; [ -f $P/build/p7 ] || { echo "build Pascal first: pascal/tools/build.sh"; exit 1; }
[ -f $P/build/p7lib ] || { echo "build C, and then pascal/tools/rt.sh"; exit 1; }
# forcrun FILE.pas PROGRAM [PAGES]: with PROGRAM's list of native routines, if there is one (what is there is P-code otherwise)
forcrun() { n=$3.native; g=c2; [ -f "$n" ] && g="c2n -f $n"; rm -f "$2"; l=; [ -f "$3.pages" ] && l="-p $3.pages"
    $P/build/p7n "$1" "$2.p" && ../c/build/$g "$2.p" "$2.o" && ../c/build/c3 $l "$2.o" $P/build/p7lib "$2"; }
rm -f build/bccmd build/basiccmd build/brunlib build/funcs build/strs build/dbls build/files build/extra build/graph build/graph2 build/music build/brun build/bc build/bc.pc build/bcasm build/bcasm.pc
python3 $P/tools/pasm.py -B --codes build/codes || exit 1
awk '/^ *{codes}$/ {while ((getline l < "build/codes") > 0) print l; next} {print}' src/bc.pas > build/bc.pas
(cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -obc bc.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
forcrun build/bc.pas build/bc.pc src/bc || exit 1
python3 $P/tools/pasm.py -B --inc build/tables.inc || exit 1
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c '
    cd /w/basic/build && for m in funcs strs dbls files extra graph graph2 music; do timeout 60 lwasm -3 -f raw --pragma=nodollarlocal -I . -I ../engine -I ../../engine -l -o $m ../engine/$m.asm > $m.lst || exit; done; ls -l funcs strs dbls files extra graph graph2 music &&
    timeout 60 lwasm -3 -f os9 -I . -I ../engine -I ../../engine -l -o brun ../engine/brun.asm > brun.lst && os9 ident brun &&
    timeout 60 lwasm -3 -f os9 -DBASIC -o bccmd ../../pascal/engine/pc.asm && timeout 60 lwasm -f os9 -o basiccmd ../engine/basic.asm' | grep -a "size\|rror\|root"
# a module can be at $E000, and from $FE00 on is not its own
[ -f build/brun ] && [ "$(wc -c < build/brun)" -le 7680 ] || { echo "brun is too large, or missing"; exit 1; }
python3 $P/tools/pasm.py -B --lib build/brunlib
# a test of running from memory
forcrun tests/runner.pas build/runner.pc tests/runner || exit 1
# the assembler, in Pascal: build/bcasm for here, bcasm.pc for the CoCo
A=src/asm; B=$P/src/asm; python3 $P/tools/pasm.py -B --pas build/optab.pas || exit 1
awk '/^procedure errortexts/ {e = 1} {print > (e ? "build/errtab.pas" : "build/optable.pas")}' build/optab.pas
cat $A/head.pas build/optab.pas.const $A/body.pas $B/arith.pas build/optable.pas $A/spec.pas $A/work.pas $B/fuse.pas $A/final.pas $A/out1.pas $A/num.pas $A/out2.pas build/errtab.pas $A/main.pas > build/bcasm.pas
# (Free Pascal's temporary files can get the same name: here they are arguments 4 to 9)
sed 's/^program bcasm(output, main, sub, obj)/program bcasm(output, main, sub, obj, bytes, lits, dats, fixes, lines, digs)/' build/bcasm.pas > build/bcasmx.pas
(cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -obcasm bcasmx.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
forcrun build/bcasm.pas build/bcasm.pc src/asm/bcasm || exit 1
# basic: build/basic for here (it runs nothing), basic.pc for the CoCo; and the test of its
# compiler and assembler for lines, build/lines and lines.pc
for w in prompt test; do for m in mac ext; do
    d=build/$w$m; mkdir -p $d && cp src/basic/$m.pas $d/blocks.pas && cp src/basic/${w}vars.pas $d/vars.pas && cp src/basic/${w}1.pas $d/front1.pas && cp src/basic/${w}2.pas $d/front2.pas
    # (the messages for a program's file do not fit on the CoCo: FILE is for here)
    if [ $m = mac ]; then cp build/errtab.pas $d/messages.pas; else printf 'procedure errortexts;\nbegin end;\n' > $d/messages.pas; fi
    python3 tools/parts.py src/bc.pas src/basic.pas src/basic $d $A $B build > $d.pas || exit 1
    perl -ne 'BEGIN {open F, "build/optab.pas.const"; @c = <F>} print /^ *\{codes\}$/ ? @c : $_' -i $d.pas
    [ $w = prompt ] && sed -i.x 's/^program basic(input, output, out)/program basic(output)/' $d.pas
done; done
# (Free Pascal's temporary files can get the same name: here it is the last argument)
sed -i.x 's/^program basic(output)/program basic(output, digs)/' build/promptmac.pas
sed -i.x -e 's/^program basic(input, output, out)/program basic(input, output, out, digs)/' -e 's/linesmax = 450/linesmax = 1000/' \
    -e "s/^      i := newplace(t, x); temp := i;/&  if i > 0 then writeln(output, '~', gadr[i], ' ', size(t, x));/" \
    -e "s/^   phase := scanning; li := 0/&; writeln(output, '~')/" \
    -e "s/^   running := false; quiet := false; phase := typing;/&  if framed then writeln(output, '~ run');/" build/testmac.pas  # (what is kept where, for edits.py)
for w in test:lines prompt:basic; do n=${w#*:}; w=${w%:*}
    (cd build && fpc -Miso -Sa -Cr -Co -O1 -gl -vew -o$n ${w}mac.pas > fpc.log 2>&1) || { grep -i "error\|fatal" build/fpc.log; exit 1; }
    forcrun build/${w}ext.pas build/$n.pc src/basic/basic || exit 1
done

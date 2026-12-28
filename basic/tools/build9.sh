#!/bin/sh
# brun and brunlib for a 6809, in build/9: ../engine/to9.py writes the sources without the 6309's instructions. build.sh has run.
# A part must know what the others need after a call of its routines, so they are translated until that stays the same (needs)
cd "$(dirname "$0")/../engine" || exit 1
B=../build/9; mkdir -p $B && rm -f $B/brun $B/brunlib $B/*.asm $B/needs*; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
L="brun funcs strs dbls dfun files extra graph graph2 graph3 music"
D=r_dsin,r_dcos,r_dtan,r_datn,r_dexp,r_dlog,r_dpow,r_dsqr           # these are a page of their own
how() { case $1 in funcs) echo "-D AUX -D AUX1 funcs.asm";; dbls) echo "-r $D dbls.asm";; dfun) echo "-D AUX -R $D dbls.asm";;
    graph2) echo "-D AUX1 -r g_draw,g_pus graph2.asm";; graph3) echo "-D AUX1 -R g_draw,g_pus graph2.asm";; *) echo "$1.asm";; esac; }
: > "$W/needs"
for pass in 1 2 3 4 5 6; do
    for f in $L; do cp "$W/needs" "$W/n.$f"; { python3 ../../engine/to9.py -N "$W/n.$f" $(how $f) $B/$f.asm > "$W/m.$f" 2>&1 || touch "$W/bad"; } & done; wait
    [ -f "$W/bad" ] && { for f in $L; do echo "$f: $(tail -5 "$W/m.$f")"; done; exit 1; }
    cat "$W"/n.* | sort -u | python3 -c '
import sys
d = {}
for l in sys.stdin: n, *v = l.split(); d.setdefault(n, set()).update(v[0] if v else "")
for n in sorted(d): print(n, "".join(sorted(d[n])))' > "$W/new"
    cmp -s "$W/new" "$W/needs" && break; mv "$W/new" "$W/needs"
done
[ $pass = 6 ] && { echo "brun for a 6809: the parts do not agree"; exit 1; }
(cd $B && tar cf - $(for f in $L; do echo $f.asm; done)) | podman run -i --rm localhost/cmoc:latest sh -c '
    mkdir /tmp/9 && cd /tmp/9 && tar xf - && timeout 60 lwasm -9 -f os9 -l -o brun brun.asm > brun.lst
    for f in "$@"; do [ $f = brun ] || timeout 60 lwasm -9 -f raw --pragma=nodollarlocal -l -o $f $f.asm > $f.lst; done; tar cf - *.lst $(ls | grep -v "[.]")' sh $L | tar xf - -C $B
for f in $L; do [ -s $B/$f ] || { echo "$f for a 6809 is missing"; exit 1; }; done
[ "$(wc -c < $B/brun)" -le 7680 ] || { echo "brun for a 6809 is too large"; exit 1; }
echo "brun for a 6809: $((7680 - $(wc -c < $B/brun))) bytes free"
python3 ../../pascal/tools/pasm.py -B --lib9 $B/brunlib
# the commands: bc's compiler and assembler, basic, and the tests' lines and runner, from what build.sh has made. brunlib has ten parts, from 54 on
cd ../build && [ -f promptext.pas ] || exit 1; P=../../pascal; C=../../c/build
forcrun9() { n=$3.native; g="c2n -9 -f /dev/null"; [ -f "$n" ] && g="c2n -9 -f $n"; l=; [ -f "$3.pages" ] && l="-p $3.pages"; rm -f "9/$2"
    sed -e 's/^   liblast = 6;  /   liblast = 9;  /' -e 's/^   libpg = 56;  /   libpg = 54;  /' "$1" > 9/$2.pas
    $P/build/p7n 9/$2.pas 9/$2.p && $C/$g 9/$2.p 9/$2.o && $C/c3 $l 9/$2.o $P/build/p7lib9 9/$2; }
S=../src; forcrun9 bc.pas bc.pc $S/bc & forcrun9 bcasm.pas bcasm.pc $S/asm/bcasm & forcrun9 promptext.pas basic.pc $S/basic/basic &
forcrun9 testext.pas lines.pc $S/basic/basic & forcrun9 ../tests/runner.pas runner.pc ../tests/runner & wait
for f in bc bcasm basic lines runner; do [ -s 9/$f.pc ] || { echo "$f for a 6809 is missing"; exit 1; }; done; ls -l 9/*.pc

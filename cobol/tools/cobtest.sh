#!/bin/bash
# The command cobol on the (emulated) CoCo: compiles, links, leaves nothing behind, and stops at an error; and what it writes must be
# what cob1 writes here. After build.sh. PROGS=folder: also all *.cob of it.
# ONLY="names": these programs of tests and examples. Without it there are seven sessions at once, as a disk has no room for more
# CPU=9: all that on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1
if [ -z "$ONLY$PROGS" ]; then
    A=$(mktemp -d); trap 'rm -rf "$A"' EXIT; k=0
    for t in "flow evaluate tables copy arith cond edit decl" "flow display screens screens2 files print rc" "flow altkey fromxb" "flow roster longfile" "flow sorts locks" "flow reports1 reports2 reports3" "flow funcs strings parts init searches calls"; do
        k=$((k+1)); (ONLY="$t" bash tools/cobtest.sh > "$A/$k" 2>&1; echo $? > "$A/$k.s") & done; wait; cat "$A"/?; [ "$(cat "$A"/*.s | tr -d '\n')" = 0000000 ]; exit
fi
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W/p" "$W/x"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
N=; [ "$CPU" = 9 ] && N=9; C=../c/build; cp $C/$N/{crun,crunlib} build/cobol "$W/"; cp build/coblib$N "$W/coblib"; for p in cc0 c2n c3; do cp $C/$N/$p.pc "$W/$p"; done; cp build/$N/cob1.pc "$W/cob1"
T=${ONLY:-flow}; for n in $T; do cp $(ls tests/$n.cob examples/$n.cob 2>/dev/null) "$W/p/"; done; cp tests/*.cpy "$W/p/"; cp tests/wrong.cob tests/several.cob tests/several.w/*.cob "$W/p/"
[ -n "$PROGS" ] && for f in "$PROGS"/*.cob; do n=$(basename "$f" .cob); build/cob1 "-I$PROGS" "$f" "$W/x/t" > /dev/null 2>&1 && cp "$f" "$W/p/" && T="$T $n"; done; [ -n "$PROGS" ] && cp "$PROGS"/*.cpy "$W/p/" 2>/dev/null
{ echo "cobol wrong"; for n in $T; do echo "cobol $n"; done; echo "crun flow >flow.x"; echo "cobol -c others"; echo "cobol several logger others.o"; echo "crun several >sev.x"; echo "/dd/cmds/del sev.log"; echo "cobol nothere"; echo cobol; echo "echo ==dir"; echo "/dd/cmds/dir"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS; os9 makdir d.dsk,CC; os9 copy coblib d.dsk,CC/coblib
    for f in crun crunlib cobol cc0 cob1 c2n c3; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; os9 copy -l go d.dsk,go; os9 copy -l p/* d.dsk, ' || exit 1
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
[ "$CPU" = 9 ] && { cp "$NOS9" "$W/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$W/run.ini"; }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout ${WAIT:-300} \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-90000}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >out >>out.e
" > "$W/log" 2>&1; rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; os9 copy -r -l d.dsk,out out; os9 copy -r -l d.dsk,out.e out.e; os9 copy -r -l d.dsk,flow.x flow.x; os9 copy -r -l d.dsk,sev.x sev.x; for f in $0; do os9 copy -r d.dsk,$f x/$f; done' "$T"
tr '\r' '\n' < "$W/out.e" > "$W/oe"; bad=0
for n in $T; do
    d=tests; [ -f tests/$n.cob ] || d=examples; [ -f $d/$n.cob ] || d=$PROGS
    (cd $d; "$OLDPWD/build/cob1" $n.cob "$W/t.p") && $C/c2n ${N:+-9} "$W/t.p" "$W/t.o" && $C/c3 "$W/t.o" build/coblib$N "$W/t" >/dev/null
    cmp "$W/t" "$W/x/$n" && echo "PASS  $n" || { echo "FAIL  $n"; bad=1; }
done
diff "$W/flow.x" tests/flow.exp && echo "PASS  flow runs" || bad=1
head -$(grep -c "" "$W/sev.x") tests/several.exp | diff "$W/sev.x" - && [ $(grep -c "" "$W/sev.x") -gt 15 ] && echo "PASS  several files" || { echo "FAIL  several files"; bad=1; }
for s in $(sed 's/ .*//' tests/wrong.err | grep :); do grep -q "$s" "$W/oe" || { echo "FAIL  no error $s"; bad=1; }; done
grep -q "cannot open nothere.cob" "$W/oe" && grep -q "Usage: cobol" "$W/oe" && echo "PASS  a missing file, and usage" || { echo "FAIL  a missing file, and usage"; bad=1; }
have=$(sed -n '/==dir/,$p' "$W/out" | grep -v "Directory\|==" | tr -s ' \n' '\n\n' | grep . | LC_ALL=C sort | tr '\n' ' ')
want=$( (cd "$W/p"; ls; echo $T several others.o sev.x CC CMDS flow.x go out out.e) | tr ' ' '\n' | LC_ALL=C sort | tr '\n' ' ')
[ "$have" = "$want" ] && echo "PASS  nothing else is left" || { echo "FAIL  files: $have"; bad=1; }
[ $bad = 0 ] || head -40 "$W/oe"
exit $bad

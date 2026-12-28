#!/bin/bash
# The command pc on the (emulated) CoCo: compiles, links, leaves nothing behind, and
# stops at an error. After rt.sh; cctest.sh is the same for c89.
# CPU=9: all that on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
N=; [ "$CPU" = 9 ] && N=9; C=../c/build; cp $C/$N/{crun,crunlib} $C/c89 build/pc "$W/"; cp build/p7lib$N "$W/p7lib"; for p in cc0 c2 c2n c3; do cp $C/$N/$p.pc "$W/$p"; done; cp build/$N/p7n.pc "$W/p7n"
cp tests/m1/bools.pas "$W/s.pas"; cp tests/m3/reals.pas "$W/r.pas"
printf 'program x(output);\nbegin writeln(1 end.\n' > "$W/bad.pas"
printf 'program x(output);\nvar a: array[1..3] of integer; i: integer;\nbegin i := 4;\na[i] := 1 end.\n' > "$W/idx.pas"
echo none > "$W/names"; cp "$W/s.pas" "$W/t.pas"
{ for c in "pc s" "crun s" "pc bad.pas" "pc r.PAS" "crun r" "pc -f names t -o tt" "crun tt" "pc idx" "crun idx" "pc nothere" "pc" "pc s t" "pc -g s"; do echo "echo ==$c"; echo "$c"; done; echo "echo ==dir"; echo "/dd/cmds/dir"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS; os9 makdir d.dsk,CC; os9 copy p7lib d.dsk,CC/p7lib
    for f in crun crunlib pc cc0 c2 c2n c3 p7n; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; for f in go names s.pas t.pas r.pas bad.pas idx.pas; do os9 copy -l $f d.dsk,$f; done' || exit 1
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
[ "$CPU" = 9 ] && { cp "$NOS9" "$W/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$W/run.ini"; }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout ${WAIT:-110} \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-40000}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >out >>out.e
" > "$W/log" 2>&1; rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; os9 copy -r -l d.dsk,out out; os9 copy -r -l d.dsk,out.e out.e'
part() { sed -n "/^==$1\$/,/^==/p" "$W/out" | grep -v '^=='; }; bad=0
check() { if [ "$2" = "$3" ]; then echo "PASS  $1"; else echo "FAIL  $1: $3"; bad=1; fi; }
err() { tr '\r' '\n' < "$W/out.e" | grep -a -c -- "$1"; }
check "pc s says nothing" "" "$(part 'pc s')"
check "s runs" "$(grep -v '^exit' tests/m1/bools.exp)" "$(part 'crun s')"
check "an error is reported" 'p7: line 2: ")" expected' "$(part 'pc bad.pas')"
check "pc r.PAS says nothing" "" "$(part 'pc r.PAS')"
check "r runs" "$(grep -v '^exit' tests/m3/reals.exp)" "$(part 'crun r')"
check "options, and -o" "$(grep -v '^exit' tests/m1/bools.exp)" "$(part 'crun tt')"
check "the files" "CC CMDS bad.pas go idx idx.pas names out out.e r r.pas s s.pas t.pas tt" "$(part dir | grep -v Directory | tr -s ' \n' '\n\n' | grep . | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
check "a run-time error" 1 "$(err "crun: line 4: index out of range")"
check "a missing file, and usage" "1 3" "$(err "pc: cannot open nothere.pas") $(err "Usage: pc")"
[ $bad = 0 ] || tr '\r' '\n' < "$W/out.e" | head -20
exit $bad

#!/bin/bash
# The command pc on the (emulated) CoCo: compiles, assembles, leaves nothing
# behind, and stops at an error.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
cp build/{prun,pc,mathlib.p,reals} "$W/"; cp build/p7.pc "$W/p7"; cp build/pasm.pc "$W/p7asm"
cp tests/m1/bools.pas "$W/s.pas"; cp tests/m3/reals.pas "$W/r.pas"
printf 'program x(output);\nbegin writeln(1 end.\n' > "$W/bad.pas"
{ for c in "pc s" "prun s" "pc bad.pas" "pc r.PAS" "prun r" "pc nothere" "pc"; do echo "echo ==$c"; echo "$c"; done; echo "echo ==dir"; echo "/dd/cmds/dir"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS
    os9 copy -l mathlib.p d.dsk,CMDS/p7math; os9 copy reals d.dsk,CMDS/p7reals; for f in prun pc p7 p7asm; do os9 copy $f d.dsk,CMDS/$f; done
    for f in prun pc p7 p7asm p7math p7reals; do os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; for f in go s.pas r.pas bad.pas; do os9 copy -l $f d.dsk,$f; done' || exit 1
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
VCC_INI="$W/run.ini" VCC_DISK1="$W/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout 110 \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-40000}" "DOS
$(p 60)chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >out >>out.e
" > "$W/log" 2>&1; rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; os9 copy -r -l d.dsk,out out; os9 copy -r -l d.dsk,out.e out.e'
part() { sed -n "/^==$1\$/,/^==/p" "$W/out" | grep -v '^=='; }; bad=0
check() { if [ "$2" = "$3" ]; then echo "PASS  $1"; else echo "FAIL  $1: $3"; bad=1; fi; }
check "pc s says nothing" "" "$(part 'pc s')"
check "s runs" "$(grep -v '^exit' tests/m1/bools.exp)" "$(part 'prun s')"
check "an error is reported" 'p7: line 2: ")" expected' "$(part 'pc bad.pas')"
check "pc r.PAS says nothing" "" "$(part 'pc r.PAS')"
check "r runs" "$(grep -v '^exit' tests/m3/reals.exp)" "$(part 'prun r')"
check "the files" "CMDS bad.pas go out out.e r r.pas s s.pas" "$(part dir | grep -v Directory | tr -s ' \n' '\n\n' | grep . | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
check "a missing file, and usage" "1 1 1" "$(tr '\r' '\n' < "$W/out.e" | grep -a -c '#008') $(tr '\r' '\n' < "$W/out.e" | grep -a -c '#216') $(tr '\r' '\n' < "$W/out.e" | grep -a -c Usage)"
exit $bad

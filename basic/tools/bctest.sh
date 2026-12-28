#!/bin/bash
# The command bc on the (emulated) CoCo: compiles, assembles, leaves nothing
# behind, and stops at an error.
# CPU=9: on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1
N=; [ "$CPU" = 9 ] && N=9
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
cp ../c/build/$N/crun{,lib} build/$N/{brun,brunlib} "$W/"; cp build/bccmd "$W/bc"; cp build/$N/bc.pc "$W/bc1"; cp build/$N/bcasm.pc "$W/bcasm"
cp tests/s2/data.bas "$W/s.bas" 2>/dev/null || cp tests/*/data.bas "$W/s.bas"; cp tests/s3/strings.bas "$W/r.bas"; cp tests/s7/gfxkinds.bas "$W/g.bas"; cp tests/s7/gfxmore.bas "$W/h.bas"
printf 'PRINT "a"\nPRINT (1\n' > "$W/bad.bas"
{ for c in "bc s" "brun s" "bc bad.bas" "bc r.BAS" "brun r" "bc g" "brun g" "bc h" "brun h" "bc nothere" "bc"; do echo "echo ==$c"; echo "$c"; done; echo "echo ==dir"; echo "/dd/cmds/dir"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS
    for f in crun crunlib brun brunlib bc bc1 bcasm; do os9 copy $f d.dsk,CMDS/$f; done
    for f in crun crunlib brun brunlib bc bc1 bcasm; do os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; for f in go s.bas r.bas g.bas h.bas bad.bas; do os9 copy -l $f d.dsk,$f; done' || exit 1
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
[ "$CPU" = 9 ] && { cp "$NOS9" "$W/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$W/run.ini"; }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout 110 \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-40000}" "DOS
$(p 60)${CPU:+
$(p 20)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >out >>out.e
" > "$W/log" 2>&1; rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; os9 copy -r -l d.dsk,out out; os9 copy -r -l d.dsk,out.e out.e'
part() { sed -n "/^==$1\$/,/^==/p" "$W/out" | grep -v '^=='; }; bad=0
check() { if [ "$2" = "$3" ]; then echo "PASS  $1"; else echo "FAIL  $1: $3"; bad=1; fi; }
check "bc s says nothing" "" "$(part 'bc s')"
check "s runs" "$(cat tests/*/data.exp)" "$(part 'brun s')"
check "an error is reported" "$(build/bc "$W/bad.bas" "$W/bad.p" "$W/bad.q")" "$(part 'bc bad.bas')"
check "bc r.BAS says nothing" "" "$(part 'bc r.BAS')"
check "r runs" "$(cat tests/*/strings.exp)" "$(part 'brun r')"
check "g runs" "$(cat tests/s7/gfxkinds.exp)" "$(part 'brun g')"
check "h runs" "$(cat tests/s7/gfxmore.exp)" "$(part 'brun h')"
check "the files" "CMDS bad.bas g g.bas go h h.bas out out.e r r.bas s s.bas" "$(part dir | grep -v Directory | tr -s ' \n' '\n\n' | grep . | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
check "a missing file, and usage" "1 1 1" "$(tr '\r' '\n' < "$W/out.e" | grep -a -c '#008') $(tr '\r' '\n' < "$W/out.e" | grep -a -c '#216') $(tr '\r' '\n' < "$W/out.e" | grep -a -c Usage)"
exit $bad

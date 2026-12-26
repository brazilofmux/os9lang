#!/bin/bash
# The compiler on the (emulated) CoCo must write what it writes here, for every
# program in tests, and those in EXTRA; but errdeep, which has 26 parentheses in one
# another: there the stack of the CoCo's compiler is too small.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W/s" "$W/p" "$W/r"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"; run=
for f in tests/*/*.bas ${EXTRA:+"$EXTRA"/*.bas}; do n=$(basename "$f" .bas); [ $n = errdeep ] && continue; cp "$f" "$W/s/$n.bas"; build/bc "$f" "$W/p/$n.p" > "$W/p/$n.m"; run="$run $n"; done
cp build/bc.pc "$W/bc"; cp ../pascal/build/prun "$W/"
{ for n in $run; do echo "prun bc $n.bas $n.p >$n.m"; done; echo "echo all done >done.x"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS
    os9 copy prun d.dsk,CMDS/prun; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/prun; os9 copy bc d.dsk,bc; os9 copy -l go d.dsk,go
    for f in s/*; do os9 copy -l $f d.dsk,$(basename $f); done' || exit 1
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
VCC_INI="$W/run.ini" VCC_DISK1="$W/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout 110 \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-120000}" "DOS
$(p 60)chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >>go.e
" > "$W/log" 2>&1; rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; for n in $0; do os9 copy -l d.dsk,$n.p r/$n.p; os9 copy -l d.dsk,$n.m r/$n.m; done 2>/dev/null; os9 copy -l d.dsk,done.x r/done.x 2>/dev/null' "$run"
[ -f "$W/r/done.x" ] || { echo "the session did not finish"; sed '/^ *$/d' "$W/screen" | tail -5; }
same=0; bad=0
for n in $run; do if cmp -s "$W/p/$n.p" "$W/r/$n.p" && cmp -s "$W/p/$n.m" "$W/r/$n.m"; then same=$((same+1)); else bad=$((bad+1)); echo "DIFFERS  $n"; fi; done
echo "$same the same, $bad not"; [ $bad = 0 ]

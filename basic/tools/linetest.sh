#!/bin/bash
# basic's compiler and assembler for lines on the (emulated) CoCo: random editing (tests/edits.py)
# of the programs of tests must have there the messages and the programs that it has here.
#   tools/linetest.sh [SEED [FILE.bas ...]]    JOBS=10 sessions at once, FRAMES=150000 each at most, KEEP=folder
# CPU=9: on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1
N=; [ "$CPU" = 9 ] && N=9
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W/all"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"; JOBS=${JOBS:-10}; seed=${1:-1}; shift; [ $# -gt 0 ] || set -- tests/s[1-9]*/*.bas
python3 tests/edits.py make "$seed" "$W/all" "$@" || exit 1
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
session() { # NUMBER
    local d="$W/s$1"; rm -rf "$d"; mkdir -p "$d"; cp ../c/build/$N/crun ../c/build/$N/crunlib build/$N/lines.pc "$d/"; : > "$d/go"
    for f in "$W"/all/i*; do n=${f##*/i}; [ $((n % JOBS)) = "$1" ] || continue; cp "$f" "$d/i$n"; echo "crun lines.pc o$n <i$n >m$n" >> "$d/go"; done
    echo "echo all done >done.x" >> "$d/go"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS; for f in crun crunlib; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done
        os9 copy lines.pc d.dsk,lines.pc; for f in go i*; do os9 copy -l $f d.dsk,$f; done' || return
    cp -c "$(get VHDImage)" "$d/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$d/hd.vhd"; cp "$(get 'Disk#0')" "$d/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$d/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$d/boot.dsk|" "$INI" > "$d/run.ini"
    [ "$CPU" = 9 ] && { cp "$NOS9" "$d/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$d/run.ini"; }
    VCC_INI="$d/run.ini" VCC_DISK1="$d/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$d/screen" timeout 170 "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-150000}" "DOS
$(p 60)${CPU:+
$(p 20)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go
" > "$d/log" 2>&1; rm -f "$d/hd.vhd"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; for f in i*; do n=${f#i}; os9 copy d.dsk,o$n o$n; os9 copy -l d.dsk,m$n m$n; done; os9 copy d.dsk,done.x done.x' > /dev/null 2>&1
}
for j in $(seq 0 $((JOBS-1))); do session "$j" & done; wait
good=0; bad=0; runs=0; made=0
for f in "$W"/all/i*; do
    n=${f##*/i}; d=$W/s$((n % JOBS)); build/lines "$W/x" "$W/d" < "$f" | grep -v "^~" > "$W/m"
    if [ ! -f "$d/done.x" ]; then [ -n "$(find "$d" -name told)" ] || { echo "FAIL  session $((n % JOBS)) did not finish"; touch "$d/told"; }; fi
    e=$(python3 tests/edits.py cmp "$W/x" "$d/o$n" 2>&1); if [ $? = 0 ] && cmp -s "$W/m" "$d/m$n"; then good=$((good+1)); set -- $e; runs=$((runs+$1)); made=$((made+$2)); else bad=$((bad+1)); echo "FAIL  $n: $(echo "$e" | tail -1)"; fi
done
echo "$good sessions the same ($runs RUNs, $made programs), $bad not"; [ "$bad" = 0 ]

#!/bin/bash
# Pictures: each program of pictures runs on the emulated CoCo 3, and what the screen
# shows must be, dot for dot, what another BASIC drew: the sums in pictures/sums
# (tools/picture.py). A program ends with its picture, and then waits for a key.
#   tools/pictest.sh [NAME ...]    JOBS=6 at once, KEEP=folder; CPU=9: on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1; T=$PWD
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W"
VCC=${VCC:-$HOME/vcc}; INI=${INI:-$HOME/.config/vcc/vcc.ini}; N=; [ "$CPU" = 9 ] && N=9; export W VCC INI T N CPU NOS9
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
one() { # NAME
    local n=$1 d="$W/$1" want got; want=$(sed -n "s/^$1 //p" "$T/pictures/sums"); rm -rf "$d"; mkdir -p "$d"
    "$T/build/bc" "$T/pictures/$n.bas" "$d/p" "$d/q" > "$d/msg" && python3 "$T/../pascal/tools/pasm.py" -B "$d/p" "$d/q" "$d/out" > "$d/msg" || { echo "FAIL  $n: $(head -1 "$d/msg")"; return; }
    cp "$T/build/$N/brun" "$T/build/$N/brunlib" "$d/"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS
        for f in brun brunlib; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; os9 copy out d.dsk,out'
    cp -c "$(get VHDImage)" "$d/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$d/hd.vhd"; cp "$(get 'Disk#0')" "$d/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$d/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$d/boot.dsk|" "$INI" > "$d/run.ini"
    [ "$CPU" = 9 ] && { cp "$NOS9" "$d/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$d/run.ini"; }
    VCC_INI="$d/run.ini" VCC_DISK1="$d/d.dsk" VCC_FRAMESKIP=1 VCC_SHOT_FILE="$d/shot.bmp" VCC_SHOT_TEXT="$d/screen" timeout 110 \
        "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-${CPU:+4}9000}" "DOS
$(p 60)${CPU:+
$(p 20)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)brun out
" > "$d/log" 2>&1; rm -f "$d/hd.vhd"
    got=$(python3 "$T/tools/picture.py" "$d/shot.bmp" "${want% *}")
    [ "$got" = "$want" ] && echo "same  $n" || echo "FAIL  $n: $got, not $want"
}
export -f one get p
[ $# -gt 0 ] || set -- $(sed 's/ .*//' pictures/sums)
printf '%s\n' "$@" | xargs -P "${JOBS:-6}" -I{} bash -c 'one {}' > "$W/all"; grep -v "^same" "$W/all"
echo "$(grep -c "^same" "$W/all") pictures the same, $(grep -vc "^same" "$W/all") not"

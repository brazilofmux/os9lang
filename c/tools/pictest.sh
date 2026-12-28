#!/bin/bash
# Pictures: each line of pictures/list is a name, a program of pictures and its -D options. It runs on the emulated CoCo 3, and
# what the screen shows must be, dot for dot, what lib/graph.c draws on the Mac with tools/gmodel.c.
#   tools/pictest.sh [NAME ...]    JOBS=6 at once, KEEP=folder, LIST=another list, NATIVE=1
#   ENG=9: what a 6809 gets; CPU=9: on a 6809, too, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1; T=$PWD; LIST=${LIST:-pictures/list}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W/inc"
VCC=${VCC:-$HOME/vcc}; INI=${INI:-$HOME/.config/vcc/vcc.ini}; [ "$CPU" = 9 ] && ENG=9; export W VCC INI T LIST NATIVE CPU ENG NOS9
cp include/graph.h lib/gfx.h "$W/inc/"
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
one() { # NAME
    local n=$1 d="$W/$1" l want got; l=$(sed -n "s/^$1 //p" "$LIST"); rm -rf "$d"; mkdir -p "$d"
    clang -w -g -fsanitize=address,undefined -I"$W/inc" ${l#* } -o "$d/mac" "$T/pictures/${l%% *}" "$T/lib/graph.c" "$T/tools/gmodel.c" 2> "$d/msg" &&
        "$d/mac" > "$d/mac.ppm" 2>> "$d/msg" || { echo "FAIL  $n, on the Mac: $(head -3 "$d/msg")"; return; }
    want=$(python3 "$T/../basic/tools/picture.py" "$d/mac.ppm")
    "$T/tools/cc.sh" ${ENG:+-9} ${NATIVE:+-n} ${l#* } "$T/pictures/${l%% *}" -o "$d/out" > "$d/msg" 2>&1 || { echo "FAIL  $n: $(head -3 "$d/msg")"; return; }
    cp "$T/build/${ENG:+9/}crun" "$T/build/${ENG:+9/}crunlib" "$d/"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS
        for f in crun crunlib; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; os9 copy out d.dsk,out'
    cp -c "$(get VHDImage)" "$d/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$d/hd.vhd"; cp "$(get 'Disk#0')" "$d/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$d/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$d/boot.dsk|" "$INI" > "$d/run.ini"
    [ "$CPU" = 9 ] && { cp "$NOS9" "$d/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$d/run.ini"; }
    VCC_INI="$d/run.ini" VCC_DISK1="$d/d.dsk" VCC_FRAMESKIP=1 VCC_SHOT_FILE="$d/shot.bmp" VCC_SHOT_TEXT="$d/screen" timeout 110 \
        "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-16000}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)crun out
" > "$d/log" 2>&1; rm -f "$d/hd.vhd"
    got=$(python3 "$T/../basic/tools/picture.py" "$d/shot.bmp" "${want% *}")
    [ "$got" = "$want" ] && echo "same  $n" || echo "FAIL  $n: $got, not $want"
}
export -f one get p
[ $# -gt 0 ] || set -- $(sed 's/ .*//' "$LIST")
printf '%s\n' "$@" | xargs -P "${JOBS:-6}" -I{} bash -c 'one {}' > "$W/all"; grep -v "^same" "$W/all"
echo "$(grep -c "^same" "$W/all") pictures the same, $(grep -vc "^same" "$W/all") not"; ! grep -qv "^same" "$W/all"

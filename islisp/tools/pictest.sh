#!/bin/bash
# Pictures: each line of pictures/list is a name and what mix.lsp's function gets. It runs on the emulated CoCo 3, and what the screen
# shows must be, dot for dot, what the islisp of this computer draws with ../c/tools/gmodel.c.
#   tools/pictest.sh [NAME ...]    JOBS=8 at once, KEEP=folder
cd "$(dirname "$0")/.." || exit 1; T=$PWD; LIST=pictures/list
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT
VCC=${VCC:-$HOME/vcc}; INI=${INI:-$HOME/.config/vcc/vcc.ini}; export W VCC INI T LIST MallocNanoZone=0
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
one() { # NAME
    local n=$1 d="$W/$1" want got; rm -rf "$d"; mkdir -p "$d"
    { cat pictures/mix.lsp; echo "(mix $(sed -n "s/^$1 //p" "$LIST"))"; } > "$d/t.lsp"
    GPICTURE=1 ISLISP=build/islisp.img build/islisp "$d/t.lsp" > "$d/mac.ppm" 2> "$d/msg" || { echo "FAIL  $n, on the Mac: $(head -3 "$d/msg" "$d/mac.ppm")"; return; }
    want=$(python3 "$T/../basic/tools/picture.py" "$d/mac.ppm")
    cp ../c/build/crun ../c/build/crunlib build/islisp.img "$d/"; cp build/islisp.pc "$d/islisp"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS
        for f in crun crunlib islisp islisp.img; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; os9 copy -l t.lsp d.dsk,t.lsp'
    cp -c "$(get VHDImage)" "$d/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$d/hd.vhd"; cp "$(get 'Disk#0')" "$d/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$d/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$d/boot.dsk|" "$INI" > "$d/run.ini"
    VCC_INI="$d/run.ini" VCC_DISK1="$d/d.dsk" VCC_FRAMESKIP=1 VCC_SHOT_FILE="$d/shot.bmp" VCC_SHOT_TEXT="$d/screen" timeout 110 \
        "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-9000}" "DOS
$(p 60)chd /d1
$(p 4)chx /d1/cmds
$(p 4)crun @islisp t.lsp
" > "$d/log" 2>&1; rm -f "$d/hd.vhd"
    got=$(python3 "$T/../basic/tools/picture.py" "$d/shot.bmp" "${want% *}")
    [ "$got" = "$want" ] && echo "same  $n" || echo "FAIL  $n: $got, not $want"
}
export -f one get p
[ $# -gt 0 ] || set -- $(sed 's/ .*//' "$LIST")
printf '%s\n' "$@" | xargs -P "${JOBS:-8}" -I{} bash -c 'one {}' > "$W/all"; grep -v "^same" "$W/all"
echo "$(grep -c "^same" "$W/all") pictures the same, $(grep -vc "^same" "$W/all") not"; ! grep -qv "^same" "$W/all"

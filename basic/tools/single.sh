#!/bin/bash
# single.sh [N]: the SINGLE arithmetic on the (emulated) CoCo, N operations held to
# exact arithmetic.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
cp ../engine/single.asm ../engine/sdiv.asm ../engine/srange.asm tests/stest.asm "$W/"; python3 tests/single.py make "${1:-45000}" "$W/in"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; timeout 20 lwasm -3 -f os9 -o stest stest.asm || exit 1
    os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 copy stest d.dsk,stest; os9 attr -q -e -r -w -pe -pr d.dsk,stest; os9 copy in d.dsk,in' || exit 1
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
VCC_INI="$W/run.ini" VCC_DISK1="$W/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout 110 \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-70000}" "DOS
$(p 60)chd /d1
$(p 4)chx /d1
$(p 4)stest <in >out
" > "$W/log" 2>&1; rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; os9 copy -r d.dsk,out out' && python3 tests/single.py check "$W/in" "$W/out"

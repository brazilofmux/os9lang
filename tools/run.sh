#!/bin/sh
# Run Forth source under NitrOS-9 in VCC, headless, and print its output.
#   tools/run.sh FRAMES FILE [FILE ...]
# The first file is the Forth's standard input; the others are put beside it
# for INCLUDE. Needs vcc-headless (VCC=folder), its vcc.ini with a NitrOS-9
# hard disk, and podman with the cmoc image. The machine's own disks are
# only copied. FORTH_ARGS goes on the command line, AFTER has shell lines to
# type afterwards (their output goes in out2), IDENT names saved modules to
# check, KEEPDISK a file for the disk. ENG=9: with the kernel for a 6809; CPU=9:
# on a 6809, too, with the NitrOS-9 disk that NOS9 names (80 tracks, two sides).
ROOT=$(cd "$(dirname "$0")/.." && pwd); VCC="${VCC:-$HOME/vcc}"
FRAMES=$1; shift; date=date
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"
cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
[ "$CPU" = 9 ] && { ENG=9; FRAMES=$((FRAMES * 2)); date=/dd/cmds/date; cp "$NOS9" "$W/boot.dsk" || exit 1; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$W/run.ini"; }
cp "$ROOT/build/${ENG:+9/}forth63" "$W/"; mkdir "$W/src"; first=$(basename "$1")
for f in "$@"; do
    [ -e "$W/src/$(basename "$f")" ] && { echo "run: two files named $(basename "$f")"; exit 1; }
    cp "$f" "$W/src/"
done
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c '
    cd /w && os9 format -e -t80 -ds -dd -q d1.dsk >/dev/null && os9 makdir d1.dsk,CMDS &&
    os9 copy forth63 d1.dsk,CMDS/forth63 && os9 attr -q -e -r -w -pe -pr d1.dsk,CMDS/forth63 &&
    for f in src/*; do os9 copy -l $f d1.dsk,$(basename $f); done' || exit 1
p() { printf '~%.0s' $(seq "$1"); }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d1.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" \
    timeout 100 "$VCC/build/vcc-headless" "$HOME/roms/coco3.rom" "$FRAMES" "DOS
$(p 60)${CPU:+
$(p 20)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)$date -t;forth63 $FORTH_ARGS <$first >out;$date -t
$AFTER" > "$W/log" 2>&1 || { tail -5 "$W/log"; echo "run: VCC failed"; exit 1; }
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w && os9 copy -l d1.dsk,out out; r=$?; os9 copy -l d1.dsk,out2 out2 2>/dev/null; for m in $0; do os9 copy d1.dsk,CMDS/$m $m && os9 ident $m; done; exit $r' "$IDENT" ||
    { echo "run: no output"; sed '/^ *$/d' "$W/screen"; exit 1; }
[ -n "$KEEPDISK" ] && cp "$W/d1.dsk" "$KEEPDISK"
cat "$W/out"; [ -f "$W/out2" ] && { echo "--- out2"; cat "$W/out2"; }; [ -n "$SHOW" ] && sed '/^ *$/d' "$W/screen"; exit 0

#!/bin/sh
# Make an OS-9 disk with the whole Forth on it: tools/disk.sh [DISK]
cd "$(dirname "$0")/.." || exit 1
OUT="${1:-build/forth.dsk}"; [ -e "$OUT" ] && { echo "disk: $OUT is there already"; exit 1; }
[ -f build/forth63 ] || tools/build.sh >/dev/null || exit 1
FORTH_ARGS="#32k" IDENT=forth KEEPDISK="$OUT" tools/run.sh 12000 forth/system.f forth/core.f forth/save.f \
    forth/overlay.f forth/ovsave.f forth/block.f forth/edit.f \
    forth/double.f forth/string.f forth/file.f forth/sieve.f | grep -a "Size\|size\|CRC\|? error"
ls -l "$OUT"

#!/bin/sh
# Assemble the Forth into build/forth63, and for a 6809 into build/9/forth63
# (with lwasm: see box.sh).
cd "$(dirname "$0")/.." && mkdir -p build/9 || exit 1
export BOX="$PWD/tools/box.sh"
"$BOX" "$PWD" sh -c '
    w=$PWD; make() { cd "$w/build/$1" && lwasm $2 --raw -l -m -o image.bin "$w/forth/kernel.asm" > kernel.lst &&
        lwasm $2 -f os9 -I . -o forth63 "$w/forth/boot.asm" && os9 ident forth63; }
    make . -3 && make 9 "-9 -DM6809"'

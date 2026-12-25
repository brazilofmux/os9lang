#!/bin/sh
# Assemble the Forth into build/forth63 (lwasm from the cmoc container).
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
podman run --rm --user 0:0 -v "$PWD":/w localhost/cmoc:latest sh -c '
    cd /w/build && lwasm -3 --raw -l -m -o image.bin ../forth/kernel.asm > kernel.lst &&
    lwasm -3 -f os9 -I . -o forth63 ../forth/boot.asm && os9 ident forth63'

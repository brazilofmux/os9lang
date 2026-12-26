#!/bin/sh
# Build the compiler (build/c1, with clang) and the engine (build/crun).
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
rm -f build/c1 build/crun
clang -std=c89 -pedantic -Wall -Wextra -Wno-comment -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=all -o build/c1 src/c1.c || exit 1
python3 ../pascal/tools/pasm.py -C --inc build/tables.inc || exit 1
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c '
    cd /w/c/build && timeout 60 lwasm -3 -f os9 -I . -I ../engine -I ../../engine -l -o crun ../engine/crun.asm > crun.lst && os9 ident crun' | grep -a "size\|rror"
[ -s build/crun ] && [ "$(wc -c < build/crun)" -le 7680 ] || { echo "crun is too large, or missing"; exit 1; }

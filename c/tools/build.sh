#!/bin/sh
# Build the compiler (build/c1, with clang), the engine (build/crun) and the library (build/c.lib).
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
rm -f build/c1 build/crun build/c.lib
clang -std=c89 -pedantic -Wall -Wextra -Wno-comment -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=all -o build/c1 src/c1.c || exit 1
python3 ../pascal/tools/pasm.py -C --inc build/tables.inc || exit 1
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c '
    cd /w/c/build && timeout 60 lwasm -3 -f os9 -I . -I ../engine -I ../../engine -l -o crun ../engine/crun.asm > crun.lst && os9 ident crun' | grep -a "size\|rror"
[ -s build/crun ] && [ "$(wc -c < build/crun)" -le 7680 ] || { echo "crun is too large, or missing"; exit 1; }
for f in lib/*.c; do build/c1 -Iinclude "$f" build/lib.p && cat build/lib.p >> build/c.lib || { echo "$f failed"; rm -f build/c.lib; exit 1; }; done

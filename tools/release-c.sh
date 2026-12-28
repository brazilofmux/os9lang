#!/bin/sh
# Make the C disks for a release from a fresh build: tools/release-c.sh FOLDER
# c-360k.dsk (40 tracks, two sides) and c-720k.dsk (80 tracks, two sides), which has the compiler's source, too
[ -n "$1" ] || { echo "release-c: into which folder?"; exit 1; }
mkdir -p "$1" && OUT=$(cd "$1" && pwd) && cd "$(dirname "$0")/../c" || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
tools/build.sh > "$W/log" || { cat "$W/log"; exit 1; }
mkdir "$W/CMDS" "$W/CC" "$W/SRC"
cp build/crun build/crunlib build/c89 "$W/CMDS/"; for p in c1 c2 c2n c3 cc0; do cp build/$p.pc "$W/CMDS/$p"; done
cp include/*.h "$W/CC/"; cp build/clib "$W/"
cp src/*.c src/*.h src/*.pages build/codes.h "$W/SRC/"
cp disk.txt "$W/readme"; cp ../LICENSE "$W/license"; cp examples/*.c "$W/"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c '
    cd /w; make() { d=$1; dirs=$2; shift 2
        os9 format -e "$@" -q $d -n"os9lang C" >/dev/null || exit 1
        for f in $dirs; do os9 makdir $d,$f || exit 1; done
        for f in CMDS/*; do os9 copy $f $d,$f && os9 attr -q -e -r -w -pe -pr $d,$f || exit 1; done
        os9 copy clib $d,CC/clib || exit 1
        for f in readme license *.c CC/* $(case $dirs in *SRC) echo SRC/*;; esac); do os9 copy -l $f $d,$f || exit 1; done
        os9 dcheck $d | tail -3; os9 free $d | tail -2; }
    make c-360k.dsk "CMDS CC" -t40 -ds -dd; make c-720k.dsk "CMDS CC SRC" -t80 -ds -dd; for f in "" ,CMDS ,CC ,SRC; do os9 dir -e c-720k.dsk$f; done' || exit 1
cp "$W"/c-360k.dsk "$W"/c-720k.dsk "$OUT/"; ls -l "$OUT"

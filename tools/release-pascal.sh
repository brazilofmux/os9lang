#!/bin/sh
# Make the Pascal disks for a release from a fresh build: tools/release-pascal.sh FOLDER
# pascal-360k.dsk (40 tracks, two sides) and pascal-720k.dsk (80 tracks, two sides)
[ -n "$1" ] || { echo "release-pascal: into which folder?"; exit 1; }
mkdir -p "$1" && OUT=$(cd "$1" && pwd) && cd "$(dirname "$0")/../pascal" || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
tools/build.sh > "$W/log" || { cat "$W/log"; exit 1; }
cp build/prun build/pc "$W/"; cp build/p7.pc "$W/p7"; cp build/pasm.pc "$W/p7asm"; cp build/reals "$W/p7reals"
cp build/mathlib.p "$W/p7math"; cp disk.txt "$W/readme"; cp ../LICENSE "$W/license"; cp examples/*.pas "$W/"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c '
    cd /w; make() { d=$1; shift
        os9 format -e "$@" -q $d -n"os9lang Pascal" >/dev/null && os9 makdir $d,CMDS || exit 1
        os9 copy -l p7math $d,CMDS/p7math || exit 1
        for f in pc prun p7 p7asm p7reals; do os9 copy $f $d,CMDS/$f || exit 1; done
        for f in pc prun p7 p7asm p7math p7reals; do os9 attr -q -e -r -w -pe -pr $d,CMDS/$f || exit 1; done
        for f in readme license *.pas; do os9 copy -l $f $d,$f || exit 1; done
        os9 dcheck $d | tail -3; os9 free $d | tail -2; }
    make pascal-360k.dsk -t40 -ds -dd; make pascal-720k.dsk -t80 -ds -dd; os9 dir -e pascal-360k.dsk; os9 dir -e pascal-360k.dsk,CMDS' || exit 1
cp "$W"/pascal-360k.dsk "$W"/pascal-720k.dsk "$OUT/"; ls -l "$OUT"

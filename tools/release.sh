#!/bin/sh
# Make the disks for a release from a fresh build: tools/release.sh FOLDER
# forth-160k.dsk (35 tracks, one side) and forth-720k.dsk (80 tracks, two sides)
[ -n "$1" ] || { echo "release: into which folder?"; exit 1; }
mkdir -p "$1" && OUT=$(cd "$1" && pwd) && cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
tools/build.sh > /dev/null && tools/disk.sh "$W/all.dsk" > "$W/log" || { cat "$W/log"; exit 1; }
cp forth/disk.txt "$W/readme"; cp LICENSE "$W/license"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c '
    cd /w; make() { d=$1; shift
        os9 format -e "$@" -q $d -n"os9lang Forth" >/dev/null && os9 makdir $d,CMDS || exit 1
        for f in forth forth.ovl forth63; do os9 copy all.dsk,CMDS/$f $d,CMDS/$f && os9 attr -q -e -r -w -pe -pr $d,CMDS/$f || exit 1; done
        for f in readme license; do os9 copy -l $f $d,$f || exit 1; done
        for f in block core double edit file overlay ovsave save sieve string system; do os9 copy all.dsk,$f.f $d,$f.f || exit 1; done
        os9 copy all.dsk,blocks $d,blocks || exit 1
        os9 dcheck $d | tail -3; os9 free $d | tail -2; }
    make forth-160k.dsk -t35 -ss -dd; make forth-720k.dsk -t80 -ds -dd; os9 dir -e forth-160k.dsk; os9 dir -e forth-160k.dsk,CMDS' || exit 1
cp "$W"/forth-160k.dsk "$W"/forth-720k.dsk "$OUT/"; ls -l "$OUT"

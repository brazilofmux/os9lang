#!/bin/sh
# Make the xBase disks for a release from a fresh build: tools/release-xbase.sh FOLDER
# xbase-360k.dsk (40 tracks, two sides) and xbase-720k.dsk (80 tracks, two sides): the same is on both
[ -n "$1" ] || { echo "release-xbase: into which folder?"; exit 1; }
mkdir -p "$1" && OUT=$(cd "$1" && pwd) && cd "$(dirname "$0")/../xbase" || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
{ ../c/tools/build.sh && tools/build.sh; } > "$W/log" 2>&1 || { cat "$W/log"; exit 1; }
mkdir "$W/CMDS"
cp ../c/build/crun ../c/build/crunlib "$W/CMDS/"; cp build/command "$W/CMDS/xbase"; cp build/xbase.pc "$W/CMDS/xbase0"
cp disk.txt "$W/readme"; cp ../LICENSE "$W/license"; cp examples/* "$W/"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c '
    cd /w; make() { d=$1; shift
        os9 format -e "$@" -q $d -n"os9lang xBase" >/dev/null || exit 1
        os9 makdir $d,CMDS || exit 1
        for f in CMDS/*; do os9 copy $f $d,$f && os9 attr -q -e -r -w -pe -pr $d,$f || exit 1; done
        for f in readme license *.prg; do os9 copy -l $f $d,$f || exit 1; done
        os9 copy members.frm $d,members.frm || exit 1
        os9 dcheck $d | tail -3; os9 free $d | tail -2; }
    make xbase-360k.dsk -t40 -ds -dd; make xbase-720k.dsk -t80 -ds -dd; for f in "" ,CMDS; do os9 dir -e xbase-720k.dsk$f; done' || exit 1
cp "$W"/xbase-360k.dsk "$W"/xbase-720k.dsk "$OUT/"; ls -l "$OUT"

#!/bin/sh
# Make the BASIC disks for a release from a fresh build: tools/release-basic.sh FOLDER
# basic-360k.dsk (40 tracks, two sides) and basic-720k.dsk (80 tracks, two sides)
[ -n "$1" ] || { echo "release-basic: into which folder?"; exit 1; }
mkdir -p "$1" && OUT=$(cd "$1" && pwd) && cd "$(dirname "$0")/../basic" || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
{ ../pascal/tools/build.sh && tools/build.sh; } > "$W/log" || { cat "$W/log"; exit 1; }
cp ../c/build/crun ../c/build/crunlib build/brun build/brunlib "$W/"; cp build/bccmd "$W/bc"; cp build/bc.pc "$W/bc1"; cp build/bcasm.pc "$W/bcasm"; cp build/basiccmd "$W/basic"; cp build/basic.pc "$W/basic1"
cp disk.txt "$W/readme"; cp ../LICENSE "$W/license"; cp examples/*.bas "$W/"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c '
    cd /w; make() { d=$1; shift
        os9 format -e "$@" -q $d -n"os9lang BASIC" >/dev/null && os9 makdir $d,CMDS || exit 1
        for f in bc brun brunlib crun crunlib bc1 bcasm basic basic1; do os9 copy $f $d,CMDS/$f || exit 1; done
        for f in bc brun brunlib crun crunlib bc1 bcasm basic basic1; do os9 attr -q -e -r -w -pe -pr $d,CMDS/$f || exit 1; done
        for f in readme license *.bas; do os9 copy -l $f $d,$f || exit 1; done
        os9 dcheck $d | tail -3; os9 free $d | tail -2; }
    make basic-360k.dsk -t40 -ds -dd; make basic-720k.dsk -t80 -ds -dd; os9 dir -e basic-360k.dsk; os9 dir -e basic-360k.dsk,CMDS' || exit 1
cp "$W"/basic-360k.dsk "$W"/basic-720k.dsk "$OUT/"; ls -l "$OUT"

#!/bin/sh
# Make a disk with Pascal alone from a fresh build: tools/release-pascal.sh FOLDER
# pascal-720k.dsk (80 tracks, two sides). The third disk of release-all.sh has the same programs.
[ -n "$1" ] || { echo "release-pascal: into which folder?"; exit 1; }
mkdir -p "$1" && OUT=$(cd "$1" && pwd) && cd "$(dirname "$0")/../pascal" || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
{ ../c/tools/build.sh && tools/build.sh && tools/rt.sh; } > "$W/log" 2>&1 || { cat "$W/log"; exit 1; }
C=../c/build; cp $C/crun $C/crunlib $C/c89 build/pc build/p7lib "$W/"; for p in cc0 c2 c2n c3; do cp $C/$p.pc "$W/$p"; done; cp build/p7n.pc "$W/p7n"
cp disk.txt "$W/readme"; cp ../LICENSE "$W/license"; cp examples/*.pas "$W/"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c '
    cd /w; d=pascal-720k.dsk; os9 format -e -t80 -ds -dd -q $d -n"os9lang Pascal" >/dev/null && os9 makdir $d,CMDS && os9 makdir $d,CC && os9 copy p7lib $d,CC/p7lib || exit 1
    for f in crun crunlib pc c89 cc0 p7n c2 c2n c3; do os9 copy $f $d,CMDS/$f && os9 attr -q -e -r -w -pe -pr $d,CMDS/$f || exit 1; done
    for f in readme license *.pas; do os9 copy -l $f $d,$f || exit 1; done
    os9 dcheck $d | tail -3; os9 free $d | tail -2' || exit 1
cp "$W/pascal-720k.dsk" "$OUT/"; ls -l "$OUT"

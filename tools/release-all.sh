#!/bin/sh
# Make the three disks with all languages from a fresh build: tools/release-all.sh FOLDER
# os9lang-1.dsk: C, Pascal and ISLISP; os9lang-2.dsk: BASIC, xBase and Forth (720K: 80 tracks, two sides). Together they need 1.1 MB.
# os9lang-3.dsk: Pascal for crun, by itself, as there is no room for it on 1
[ -n "$1" ] || { echo "release-all: into which folder?"; exit 1; }
mkdir -p "$1" && OUT=$(cd "$1" && pwd) && cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
ok() { n=$1; shift; "$@" > "$W/log.$n" 2>&1 || { cat "$W/log.$n"; echo "release-all: $n failed"; touch "$W/bad"; }; }
crunside() { ok c c/tools/build.sh; ok islisp islisp/tools/build.sh & ok xbase xbase/tools/build.sh & wait; }
prunside() { ok pascal pascal/tools/build.sh; }
forthside() { ok forth tools/build.sh; ok fdisk tools/disk.sh "$W/forth.dsk"; }
crunside & prunside & forthside & wait
ok rt pascal/tools/rt.sh        # (needs both)
ok basic basic/tools/build.sh   # (needs that)
[ -e "$W/bad" ] && exit 1
mkdir -p "$W/1/CMDS" "$W/1/CC" "$W/2/CMDS" "$W/3/CMDS" "$W/3/CC"; a=$W/1; b=$W/2; c=$W/3; P=pascal/build; B=basic/build
for d in $a $b; do cp c/build/crun c/build/crunlib "$d/CMDS/"; cp LICENSE "$d/license"; done; cp $P/prun "$a/CMDS/"
cp c/build/cc "$a/CMDS/"; for p in c1 c2 c2n c3 cc0; do cp c/build/$p.pc "$a/CMDS/$p"; done; cp c/include/*.h c/build/clib "$a/CC/"
cp $P/pc "$a/CMDS/"; cp $P/p7.pc "$a/CMDS/p7"; cp $P/pasm.pc "$a/CMDS/p7asm"; cp $P/reals "$a/CMDS/p7reals"; tr '\n' '\r' < $P/mathlib.p > "$a/CMDS/p7math"
cp islisp/build/command "$a/CMDS/islisp"; cp islisp/build/islisp.pc "$a/CMDS/islisp0"; cp islisp/build/islisp.img "$a/CMDS/"
cp $B/brun $B/brunlib "$b/CMDS/"; cp $B/bccmd "$b/CMDS/bc"; cp $B/bc.pc "$b/CMDS/bc1"; cp $B/bcasm.pc "$b/CMDS/bcasm"; cp $B/basiccmd "$b/CMDS/basic"; cp $B/basic.pc "$b/CMDS/basic1"
cp xbase/build/command "$b/CMDS/xbase"; cp xbase/build/xbase.pc "$b/CMDS/xbase0"
for f in block core double edit file overlay ovsave save sieve string system; do cp forth/$f.f "$b/"; done
cp c/examples/*.c pascal/examples/*.pas islisp/examples/*.lsp "$a/"; cp basic/examples/*.bas xbase/examples/* "$b/"
for l in c pascal islisp; do cp $l/disk.txt "$a/$l.txt"; done; for l in basic xbase forth; do cp $l/disk.txt "$b/$l.txt"; done
cp c/build/crun c/build/crunlib c/build/cc "$c/CMDS/"; for p in cc0 c2 c2n c3; do cp c/build/$p.pc "$c/CMDS/$p"; done; cp $P/p7n.pc "$c/CMDS/p7n"; cp $P/p7lib "$c/CC/"
cp pascal/examples/*.pas LICENSE "$c/"; mv "$c/LICENSE" "$c/license"; cp pascal/disk.txt "$c/pascal.txt"; cp tools/disks/3.txt "$c/readme"
cp tools/disks/1.txt "$a/readme"; cp tools/disks/2.txt "$b/readme"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c '
    cd /w; for f in forth forth.ovl forth63; do os9 copy forth.dsk,CMDS/$f 2/CMDS/$f || exit 1; done; os9 copy forth.dsk,blocks 2/blocks || exit 1
    make() { d=/w/$1; cd /w/$2 || exit 1; os9 format -e -t80 -ds -dd -q $d -n"$3" > /dev/null || exit 1
        for f in *; do [ -d $f ] && { os9 makdir $d,$f || exit 1; }; done
        for f in CMDS/*; do os9 copy $f $d,$f && os9 attr -q -e -r -w -pe -pr $d,$f || exit 1; done
        for f in * CC/*; do case $f in CMDS|CC|"CC/*") ;; */clib|*/p7lib|*.frm|blocks) os9 copy $f $d,$f || exit 1;; *) os9 copy -l $f $d,$f || exit 1;; esac; done
        for f in $(find * -type f); do os9 copy $d,$f /w/back || exit 1; case $f in CMDS/*|*/clib|*/p7lib|*.frm|blocks) ;; *) tr "\r" "\n" < /w/back > /w/back2; mv /w/back2 /w/back;; esac
            cmp $f /w/back || exit 1; rm -f /w/back; done    # read back
        os9 dcheck $d | tail -3; os9 free $d | tail -2; }
    make os9lang-1.dsk 1 "os9lang 1 C Pascal ISLISP"; make os9lang-2.dsk 2 "os9lang 2 BASIC xBase Forth"; make os9lang-3.dsk 3 "os9lang 3 Pascal native"' || exit 1
cp "$W"/os9lang-1.dsk "$W"/os9lang-2.dsk "$W"/os9lang-3.dsk "$OUT/"; ls -l "$OUT"

#!/bin/sh
# Make the four disks with all languages from a fresh build: tools/release-all.sh FOLDER
# os9lang-1.dsk: C and ISLISP; os9lang-2.dsk: BASIC, xBase and Forth; os9lang-3.dsk: Pascal; os9lang-4.dsk: COBOL and dsort (720K: 80 tracks, two sides)
# The same for a CoCo with a 6809: os9lang-6809-1.dsk: C and ISLISP; os9lang-6809-2.dsk: Pascal and xBase; os9lang-6809-3.dsk: COBOL and dsort; os9lang-6809-4.dsk: BASIC and Forth
# prun, for Pascal's older P-code, is only for tests here and on no disk
[ -n "$1" ] || { echo "release-all: into which folder?"; exit 1; }
mkdir -p "$1" && OUT=$(cd "$1" && pwd) && cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
ok() { n=$1; shift; "$@" > "$W/log.$n" 2>&1 || { cat "$W/log.$n"; echo "release-all: $n failed"; touch "$W/bad"; }; }
crunside() { ok c c/tools/build.sh; ok islisp islisp/tools/build.sh & ok xbase xbase/tools/build.sh & wait; }
pascalside() { ok pascal pascal/tools/build.sh; }
forthside() { ok forth tools/build.sh; ok fdisk tools/disk.sh "$W/forth.dsk" & ok fdisk9 env ENG=9 tools/disk.sh "$W/forth9.dsk" & wait; }
crunside & pascalside & forthside & wait
ok rt pascal/tools/rt.sh        # (needs both)
ok basic basic/tools/build.sh & ok cobol cobol/tools/build.sh & ok sort sort/tools/build.sh & wait     # (need that, C or xBase)
ok basic9 basic/tools/build9.sh
[ -e "$W/bad" ] && exit 1
mkdir -p "$W/1/CMDS" "$W/1/CC" "$W/2/CMDS" "$W/3/CMDS" "$W/3/CC"; a=$W/1; b=$W/2; c=$W/3; P=pascal/build; B=basic/build
for d in $a $b; do cp c/build/crun c/build/crunlib "$d/CMDS/"; cp LICENSE "$d/license"; done
cp c/build/c89 "$a/CMDS/"; for p in c1 c2 c2n c3 cc0; do cp c/build/$p.pc "$a/CMDS/$p"; done; cp c/include/*.h c/build/clib "$a/CC/"
cp islisp/build/command "$a/CMDS/islisp"; cp islisp/build/islisp.pc "$a/CMDS/islisp0"; cp islisp/build/islisp.img "$a/CMDS/"
cp $B/brun $B/brunlib "$b/CMDS/"; cp $B/bccmd "$b/CMDS/bc"; cp $B/bc.pc "$b/CMDS/bc1"; cp $B/bcasm.pc "$b/CMDS/bcasm"; cp $B/basiccmd "$b/CMDS/basic"; cp $B/basic.pc "$b/CMDS/basic1"
cp xbase/build/command "$b/CMDS/xbase"; cp xbase/build/xbase.pc "$b/CMDS/xbase0"
for f in block core double edit file overlay ovsave save sieve string system; do cp forth/$f.f "$b/"; done
cp c/examples/*.c islisp/examples/*.lsp "$a/"; cp basic/examples/*.bas xbase/examples/* "$b/"
for l in c islisp; do cp $l/disk.txt "$a/$l.txt"; done; for l in basic xbase forth; do cp $l/disk.txt "$b/$l.txt"; done
cp c/build/crun c/build/crunlib c/build/c89 $P/pc "$c/CMDS/"; for p in cc0 c2 c2n c3; do cp c/build/$p.pc "$c/CMDS/$p"; done; cp $P/p7n.pc "$c/CMDS/p7n"; cp $P/p7lib "$c/CC/"
cp pascal/examples/*.pas LICENSE "$c/"; mv "$c/LICENSE" "$c/license"; cp pascal/disk.txt "$c/pascal.txt"; cp tools/disks/3.txt "$c/readme"
cp tools/disks/1.txt "$a/readme"; cp tools/disks/2.txt "$b/readme"
# for a 6809: the same files from build/9, and the commands that only start crun
e=$W/4; f=$W/5; mkdir -p "$e/CMDS" "$e/CC" "$f/CMDS" "$f/CC"; N=c/build/9
for d in $e $f; do cp $N/crun $N/crunlib c/build/c89 "$d/CMDS/"; for p in c2 c2n c3 cc0; do cp $N/$p.pc "$d/CMDS/$p"; done; cp LICENSE "$d/license"; done
cp $N/c1.pc "$e/CMDS/c1"; cp c/include/*.h "$e/CC/"; cp c/build/clib9 "$e/CC/clib"
cp islisp/build/command "$e/CMDS/islisp"; cp islisp/build/9/islisp.pc "$e/CMDS/islisp0"; cp islisp/build/islisp.img "$e/CMDS/"
cp $P/pc "$f/CMDS/"; cp $P/9/p7n.pc "$f/CMDS/p7n"; cp $P/p7lib9 "$f/CC/p7lib"
cp xbase/build/command "$f/CMDS/xbase"; cp xbase/build/9/xbase.pc "$f/CMDS/xbase0"
cp c/examples/*.c islisp/examples/*.lsp "$e/"; cp pascal/examples/*.pas xbase/examples/* "$f/"
# COBOL, for both
g=$W/6; h=$W/7; for d in $g $h; do n=; [ $d = $h ] && n=9; mkdir -p "$d/CMDS" "$d/CC"; q=c/build/$n; cp $q/crun $q/crunlib cobol/build/cobol "$d/CMDS/"; for p in c2n c3 cc0; do cp $q/$p.pc "$d/CMDS/$p"; done
    cp cobol/build/$n/cob1.pc "$d/CMDS/cob1"; cp cobol/build/coblib$n "$d/CC/coblib"; cp sort/build/command "$d/CMDS/dsort"; cp sort/build/$n/dsort.pc "$d/CMDS/dsort0"
    cp cobol/examples/*.cob cobol/examples/*.prg cobol/examples/sales.txt cobol/examples/best.srt "$d/"; cp LICENSE "$d/license"; cp sort/disk.txt "$d/dsort.txt"; done
cp cobol/disk.txt "$g/cobol.txt"; cp tools/disks/4.txt "$g/readme"; cp tools/disks/6809-3.txt "$h/readme"
# BASIC and Forth for a 6809
i=$W/8; mkdir -p "$i/CMDS"; cp $N/crun $N/crunlib $B/9/brun $B/9/brunlib "$i/CMDS/"; cp $B/bccmd "$i/CMDS/bc"; cp $B/9/bc.pc "$i/CMDS/bc1"; cp $B/9/bcasm.pc "$i/CMDS/bcasm"
cp $B/basiccmd "$i/CMDS/basic"; cp $B/9/basic.pc "$i/CMDS/basic1"; cp basic/examples/*.bas "$i/"; cp LICENSE "$i/license"; cp tools/disks/6809-4.txt "$i/readme"
for x in block core double edit file overlay ovsave save sieve string system; do cp forth/$x.f "$i/"; done
text() { sed -e 's/on the 6309$/on the 6809/' -e 's/CoCo 3 with a 6309 and 512K/CoCo 3 with 512K/' -e 's/native 6309 code/native 6809 code/' -e 's/native code for the 6309/native code for the 6809/' \
    -e 's/it takes some 5 seconds/it takes some 10 seconds/' $1/disk.txt > "$2/$1.txt" || exit 1; ! grep -n 6309 "$2/$1.txt" || { echo "release-all: $1.txt speaks of the 6309"; exit 1; }; }
# (what is slower or smaller there: measured)
basic9() { text basic "$i"; for r in "40 seconds for 200 lines/a minute for 200 lines" "more than 50K may/more than 30K may" "small program, not$/small program, some" "^quite three minutes for/four minutes for" "60K; about a minute/60K; about two minutes"; do
    grep -q "${r%%/*}" "$1" || { echo "release-all: basic.txt has no ${r%%/*}"; exit 1; }; sed "s/$r/" "$1" > "$W/t" && mv "$W/t" "$1"; done; }
text c "$e"; text islisp "$e"; text pascal "$f"; text xbase "$f"; text cobol "$h"; basic9 "$i/basic.txt"; text forth "$i"; cp tools/disks/6809-1.txt "$e/readme"; cp tools/disks/6809-2.txt "$f/readme"
# (0.10 and 0.11 had no texts on os9lang-6809-2)
has() { d=$1; shift; for x in readme license "$@"; do [ -s "$W/$d/$x" ] || { echo "release-all: disk $d has no $x"; exit 1; }; done; }
has 1 c.txt islisp.txt; has 2 basic.txt xbase.txt forth.txt; has 3 pascal.txt; has 4 c.txt islisp.txt; has 5 pascal.txt xbase.txt; has 6 cobol.txt dsort.txt; has 7 cobol.txt dsort.txt; has 8 basic.txt forth.txt
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c '
    cd /w; for f in forth forth.ovl forth63; do os9 copy forth.dsk,CMDS/$f 2/CMDS/$f || exit 1; done; os9 copy forth.dsk,blocks 2/blocks || exit 1
    for f in forth forth.ovl forth63; do os9 copy forth9.dsk,CMDS/$f 8/CMDS/$f || exit 1; done; os9 copy forth9.dsk,blocks 8/blocks || exit 1
    make() { d=/w/$1; cd /w/$2 || exit 1; os9 format -e -t80 -ds -dd -q $d -n"$3" > /dev/null || exit 1
        for f in *; do [ -d $f ] && { os9 makdir $d,$f || exit 1; }; done
        for f in CMDS/*; do os9 copy $f $d,$f && os9 attr -q -e -r -w -pe -pr $d,$f || exit 1; done
        for f in * CC/*; do case $f in CMDS|CC|"CC/*") ;; */clib|*/p7lib|*/coblib|*.frm|blocks) os9 copy $f $d,$f || exit 1;; *) os9 copy -l $f $d,$f || exit 1;; esac; done
        for f in $(find * -type f); do os9 copy $d,$f /w/back || exit 1; case $f in CMDS/*|*/clib|*/p7lib|*/coblib|*.frm|blocks) ;; *) tr "\r" "\n" < /w/back > /w/back2; mv /w/back2 /w/back;; esac
            cmp $f /w/back || exit 1; rm -f /w/back; done    # read back
        os9 dcheck $d | tail -3; os9 free $d | tail -2; }
    make os9lang-1.dsk 1 "os9lang 1 C ISLISP"; make os9lang-2.dsk 2 "os9lang 2 BASIC xBase Forth"; make os9lang-3.dsk 3 "os9lang 3 Pascal"
    make os9lang-6809-1.dsk 4 "os9lang 6809 1 C ISLISP"; make os9lang-6809-2.dsk 5 "os9lang 6809 2 Pascal xBase"
    make os9lang-4.dsk 6 "os9lang 4 COBOL dsort"; make os9lang-6809-3.dsk 7 "os9lang 6809 3 COBOL dsort"; make os9lang-6809-4.dsk 8 "os9lang 6809 4 BASIC Forth"' || exit 1
cp "$W"/os9lang-[1-4].dsk "$W"/os9lang-6809-[1-4].dsk "$OUT/"; ls -l "$OUT"

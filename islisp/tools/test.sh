#!/bin/bash
# tools/test.sh [NAME ...]: the programs in tests/, on this computer and under NitrOS-9 in VCC, headless, each in an emulator of its
# own, 8 at once. NAME.lsp is run, NAME.inp is typed at the prompt; NAME.exp is what must come out. On this computer that is
# done again with a collection at every allocation, with all moved each time, with that and new blocks now and then, and without the image.
# Then each NAME.lsp once more in a session of its own, by compile-file, and what that has made is loaded: both must give the same. MAC=1: only here.
# RANDOM_FROM=n: 16 more programs by randomlisp.py, from number n. FRAMES says how long a session may be
# ENG=9: what a 6809 gets; CPU=9: on a 6809, too, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; export W MallocNanoZone=0
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"; [ "$CPU" = 9 ] && ENG=9; export VCC INI CPU NOS9 FRAMES=${FRAMES:-$((${CPU:+2 *} 14000))}
[ -f build/islisp ] && [ -f build/islisp.pc ] || { echo "build it first"; exit 1; }
if [ $# = 0 ]; then set -- $(cd tests; ls *.lsp *.inp | sed 's/\..*//'); fi
for n in "$@"; do mkdir "$W/$n"; cp tests/$n.* "$W/$n/"; done
[ -n "$RANDOM_FROM" ] && for i in $(seq 16); do n=random$i; mkdir "$W/$n"; python3 tools/randomlisp.py $((RANDOM_FROM+i-1)) 22 > "$W/$n/$n.lsp"; echo 22 > "$W/$n/$n.exp"; set -- "$@" $n; done
for n in "$@"; do [ -f "$W/$n/$n.lsp" ] && { mkdir "$W/$n.c"; cp "$W/$n/$n.lsp" "$W/$n/$n.exp" "$W/$n.c/"; set -- "$@" $n.c; }; done
cp build/islisp build/islisp.img build/${ENG:+9/}islisp.pc ../c/build/${ENG:+9/}crun ../c/build/${ENG:+9/}crunlib "$W/"
one() { n=$1; cd "$W/$n" || exit; n=${n%.c}
    if [ $1 != $n ]; then
        echo '(compile-file "t" "t.o")' > c; cp $n.lsp t; export ISLISP=../islisp.img
        ../islisp c > got0 2>&1; ../islisp t.o > got1 2>&1; rm -f t.o
        for k in 0 1; do cmp -s got$k $n.exp || { echo "FAIL  $n compiled here, $k: $(diff got$k $n.exp | head -4)"; exit; }; done
    else for k in 0 1 2 3 4; do
        export ISLISP=../islisp.img; [ $k = 4 ] && ISLISP=/none      # without the image: that is all made then
        if [ -f $n.lsp ]; then if [ $k = 0 ] || [ $k = 4 ]; then cp $n.lsp x; else { echo "(%always $k)"; cat $n.lsp; } > x; fi; ../islisp x > got$k 2>&1
        elif [ $k = 0 ] || [ $k = 4 ]; then ../islisp < $n.inp > got$k 2>&1; else continue; fi
        cmp -s got$k $n.exp || { echo "FAIL  $n here, $k: $(diff got$k $n.exp | head -4)"; exit; }
    done; fi
    [ -n "$MAC" ] && { echo "ok $n"; exit; }
    get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
    cp -c "$(get VHDImage)" hd.vhd 2>/dev/null || cp "$(get VHDImage)" hd.vhd; cp "$(get 'Disk#0')" boot.dsk
    sed -e "s|^VHDImage=.*|VHDImage=$W/$1/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/$1/boot.dsk|" "$INI" > run.ini
    [ "$CPU" = 9 ] && { cp "$NOS9" boot.dsk; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' run.ini; }
    [ -f $n.lsp ] && { cp $n.lsp t; c="crun islisp t >x"; }; [ -f $n.inp ] && { cp $n.inp t; c="crun islisp <t >x"; }
    f=$(sed -n '1s/.*(FRAMES=\([0-9]*\))$/\1/p' t); [ -n "$f" ] && FRAMES=$((f * ${SLOW:-1}))         # it says so if it takes long
    [ $1 != $n ] && FRAMES=$((FRAMES * 2)) && c=$(printf 'crun islisp c >x\ncrun islisp t.o >x2')
    printf '%s\n' "$c" "echo done >y" > go
    podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w/$0; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS
        for f in crun crunlib islisp.img; do os9 copy ../$f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; os9 copy ../islisp.pc d.dsk,islisp; os9 copy -l t d.dsk,t; os9 copy -l go d.dsk,go; [ ! -f c ] || os9 copy -l c d.dsk,c' $1
    VCC_INI=run.ini VCC_DISK1=d.dsk VCC_FRAMESKIP=100 VCC_SHOT_TEXT=screen timeout 100 "$VCC/build/vcc-headless" ~/roms/coco3.rom "$FRAMES" "DOS
$(p 60)${CPU:+$(date +%Y/%m/%d) 12:00:00
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go
$(p 30)/dd/cmds/mfree
" > log 2>&1; rm -f hd.vhd
    podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w/$0; os9 copy -l d.dsk,x got; os9 copy d.dsk,y y; [ ! -f c ] || os9 copy -l d.dsk,x2 x2' $1; [ $1 != $n ] && { cmp -s got $n.exp && mv x2 got; n=$1; cp ${n%.c}.exp $n.exp; } > /dev/null 2>&1
    if [ ! -f y ]; then echo "FAIL  $n did not finish: $(sed '/^ *$/d' screen | tail -5)"; elif cmp -s got $n.exp; then echo "ok $n"; else echo "FAIL  $n: $(diff got $n.exp | head -6)"; fi; }
export -f one
printf '%s\n' "$@" | xargs -P 8 -I{} bash -c 'one {}' > "$W/all"
grep -v "^ok" "$W/all"; echo "$(grep -c '^ok' "$W/all") of $# passed"; ! grep -qv "^ok" "$W/all"

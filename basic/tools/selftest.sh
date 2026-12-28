#!/bin/bash
# The compiler and the assembler on the (emulated) CoCo must write what they, or
# pasm.py, write here, for every program in tests, or those in ONLY=folder, where
# there can be P-code too (.p). JOBS=8 sessions run at once. A program that
# bcasm has no room for must be refused there as here.
# CPU=9: on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1
N=; [ "$CPU" = 9 ] && N=9
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W/p" "$W/r"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"; run=; JOBS=${JOBS:-8}; k=0
for j in $(seq "$JOBS"); do rm -rf "$W/$j"; mkdir -p "$W/$j/s" "$W/$j/r"; done
shopt -s nullglob; if [ -n "$ONLY" ]; then set -- "$ONLY"/*.bas "$ONLY"/*.p; else set -- tests/*/*.bas; fi
for f in "$@"; do
    n=$(basename "$f"); n=${n%.*}; k=$((k+1)); cp "$f" "$W/$((k % JOBS + 1))/s/"; run="$run $n"
    case $f in *.bas) build/bc "$f" "$W/p/$n.p" "$W/p/$n.q" > "$W/p/$n.m";; *) cp "$f" "$W/p/$n.p"; cp "${f%.p}.q" "$W/p/$n.q"; cp "${f%.p}.q" "$W/$((k % JOBS + 1))/s/"; : > "$W/p/$n.m";; esac
    if [ -s "$W/p/$n.p" ]; then
        build/bcasm "$W/p/$n.p" "$W/p/$n.q" "$W/p/$n.x" "$W"/t1 "$W"/t2 "$W"/t3 "$W"/t4 "$W"/t5 "$W"/t6 > "$W/p/$n.a" 2>&1
        rm -f "$W/p/$n.x"; [ -s "$W/p/$n.a" ] || python3 ../pascal/tools/pasm.py -B "$W/p/$n.p" "$W/p/$n.q" "$W/p/$n.x"
    fi; done
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
session() { # NUMBER
    local d="$W/$1" names; names=$(cd "$d/s" && ls | sed 's/\.[a-z]*$//' | sort -u); cp build/$N/bc.pc "$d/bc"; cp build/$N/bcasm.pc "$d/bcasm"; cp ../c/build/$N/crun ../c/build/$N/crunlib "$d/"
    { for n in $names; do [ -f "$d/s/$n.bas" ] && echo "crun bc $n.bas $n.p $n.q >$n.m"
        [ -f "$W/p/$n.a" ] && echo "crun bcasm $n.p $n.q $n.x >$n.a"; done; echo "echo all done >done.x"; } > "$d/go"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS
        for f in crun crunlib; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; os9 copy bc d.dsk,bc; os9 copy bcasm d.dsk,bcasm; os9 copy -l go d.dsk,go
        for f in s/*; do case $f in *.bas) os9 copy -l $f d.dsk,$(basename $f);; *) os9 copy $f d.dsk,$(basename $f);; esac; done' || return
    cp -c "$(get VHDImage)" "$d/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$d/hd.vhd"; cp "$(get 'Disk#0')" "$d/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$d/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$d/boot.dsk|" "$INI" > "$d/run.ini"
    [ "$CPU" = 9 ] && { cp "$NOS9" "$d/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$d/run.ini"; }
    VCC_INI="$d/run.ini" VCC_DISK1="$d/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$d/screen" timeout 110 \
        "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-90000}" "DOS
$(p 60)${CPU:+
$(p 20)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >>go.e
" > "$d/log" 2>&1; rm -f "$d/hd.vhd"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; for n in $0; do os9 copy d.dsk,$n.p r/$n.p; os9 copy d.dsk,$n.q r/$n.q; os9 copy -l d.dsk,$n.m r/$n.m; os9 copy d.dsk,$n.x r/$n.x; os9 copy -l d.dsk,$n.a r/$n.a; done 2>/dev/null
        os9 copy -l d.dsk,done.x r/done.x 2>/dev/null; os9 free d.dsk | sed -n "s/ Free sectors.*//p" > free' "$names"
}
for j in $(seq "$JOBS"); do session "$j" & done; wait
same=0; bad=0
for j in $(seq "$JOBS"); do
    [ -f "$W/$j/r/done.x" ] || { bad=$((bad+1)); echo "session $j did not finish"; sed '/^ *$/d' "$W/$j/screen" | tail -5; }
    [ "$(tr -dc 0-9 < "$W/$j/free")" -ge 40 ] || { bad=$((bad+1)); echo "session $j: its disk is full"; }
    cp "$W/$j"/r/* "$W/r/"
done
for n in $run; do [ -f "$W/r/$n.m" ] || : > "$W/r/$n.m"; good=1
    for x in p q m x a; do [ ! -f "$W/p/$n.$x" ] || cmp -s "$W/p/$n.$x" "$W/r/$n.$x" || good=; done
    if [ -n "$good" ]; then same=$((same+1)); else bad=$((bad+1)); echo "DIFFERS  $n"; fi; done
echo "$same the same, $bad not"; [ $bad = 0 ]

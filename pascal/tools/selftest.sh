#!/bin/bash
# p7 and pasm on the (emulated) CoCo must do what p7 and pasm.py do here: compile
# and assemble each program of tests/ with both; the P-code, the messages and
# the program must be the same.
#   tools/selftest.sh [FILE.pas ...]     KEEP=folder keeps everything
# RUN=crun: the same for crun, with p7n, c2n and c3; with CPU=9 on a 6809, booted from the disk NOS9.
# The programs are shared out over JOBS sessions of NitrOS-9 at once.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W"
export W VCC="${VCC:-$HOME/vcc}" INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}" FRAMES="${FRAMES:-150000}" RUN CPU NOS9 N= NINE=; [ "$CPU" = 9 ] && N=9 && NINE=-9
JOBS=${JOBS:-10}; [ $# -gt 0 ] || set -- tests/*/*.pas; k=0
for f in "$@"; do n=$(basename "$f" .pas)
    if [ $(wc -c < "$f") -gt 30000 ]; then s=$W/s$n            # its P-code fills a disk
    else s=$W/s$((k % JOBS)); k=$((k+1)); fi; mkdir -p "$s/in" "$s/mac"
    [ -f "${f%.pas}.pas16" ] && f=${f%.pas}.pas16
    cp "$f" "$s/in/$n.pas"; 
    if [ "$RUN" = crun ]; then C=../c/build; build/p7n "$f" "$s/mac/$n.p" > "$s/mac/$n.m" 2>&1 && $C/c2n $NINE "$s/mac/$n.p" "$s/mac/$n.o" 2> "$s/mac/$n.pm" &&
        $C/c3 "$s/mac/$n.o" build/p7lib$N "$s/mac/$n.x" 2>> "$s/mac/$n.pm"; continue; fi
    build/p7 "$f" "$s/mac/$n.p" > "$s/mac/$n.m" 2>&1
    grep -q '^\* p7: 0 err' "$s/mac/$n.p" && python3 tools/pasm.py "$s/mac/$n.p" "$s/mac/$n.x" > "$s/mac/$n.pm" 2>&1; done
one() {
    s=$1; T=-l; [ "$RUN" = crun ] && T=        # (its .p is not a text)
    mkdir -p "$s/out" "$s/cmds" "$s/data"
    if [ "$RUN" = crun ]; then C=../c/build; cp $C/$N/crun $C/$N/crunlib "$s/cmds/"; cp build/$N/p7n.pc "$s/data/p7"; for p in c2n c3; do cp $C/$N/$p.pc "$s/data/$p"; done; cp build/p7lib$N "$s/data/p7lib"
    else cp build/prun "$s/cmds/"; cp build/p7.pc "$s/data/p7"; cp build/pasm.pc "$s/data/pasm"; tr '\n' '\r' < build/mathlib.p > "$s/data/mathlib"; cp build/reals "$s/data/"; fi
    { for f in "$s"/in/*.pas; do n=$(basename "$f" .pas)
        if [ "$RUN" = crun ]; then echo "crun p7 $n.pas $n.p >$n.m"; [ -f "$s/mac/$n.o" ] && echo "crun c2n $NINE${NINE:+ }$n.p $n.o #40k >>$n.pm"
            [ -f "$s/mac/$n.x" ] && { echo "crun c3 $n.o p7lib $n.x #40k"; echo "/dd/cmds/del $n.o"; }; continue; fi
        echo "prun p7 $n.pas $n.p >$n.m"
        [ "$s" = "$W/s$n" ] && echo "/dd/cmds/del p7 $n.pas"        # room for more
        [ -f "$s/mac/$n.x" ] && echo "prun pasm $n.p $n.x mathlib reals >$n.pm"; done; echo "echo all done >done.x"; } > "$s/go"
    podman run --rm --user 0:0 -v "$s":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null
        os9 makdir d.dsk,CMDS; for f in cmds/*; do os9 copy $f d.dsk,CMDS/${f#*/}; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/${f#*/}; done
        for f in data/*; do os9 copy $f d.dsk,${f#*/}; done; os9 copy -l go d.dsk,go; for f in in/*; do os9 copy -l $f d.dsk,$(basename $f); done' || exit 1
    get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
    cp -c "$(get VHDImage)" "$s/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$s/hd.vhd"; cp "$(get 'Disk#0')" "$s/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$s/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$s/boot.dsk|" "$INI" > "$s/run.ini"
    [ "$CPU" = 9 ] && { cp "$NOS9" "$s/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$s/run.ini"; }
    VCC_INI="$s/run.ini" VCC_DISK1="$s/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$s/screen" timeout ${WAIT:-300} \
        "$VCC/build/vcc-headless" ~/roms/coco3.rom "$FRAMES" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >>go.e
" > "$s/log" 2>&1; rm -f "$s/hd.vhd"
    podman run --rm --user 0:0 -e T="$T" -v "$s":/w localhost/cmoc:latest sh -c 'cd /w; for f in in/*; do n=$(basename $f .pas); os9 copy $T d.dsk,$n.p out/$n.p; os9 copy -l d.dsk,$n.m out/$n.m; os9 copy d.dsk,$n.x out/$n.x; os9 copy -l d.dsk,$n.pm out/$n.pm; done 2>/dev/null; os9 copy -l d.dsk,go.e go.e; os9 copy -l d.dsk,done.x done.x' 2>/dev/null
    [ -f "$s/done.x" ] || echo "FAIL  $(basename "$s"): the session did not finish"
    for f in "$s"/in/*; do n=$(basename "$f" .pas)
        if cmp -s "$s/mac/$n.p" "$s/out/$n.p" && cmp -s "$s/mac/$n.m" "$s/out/$n.m" &&
            { [ ! -f "$s/mac/$n.x" ] || cmp -s "$s/mac/$n.x" "$s/out/$n.x"; }; then echo "PASS  $n"
        else echo "FAIL  $n: $(cat "$s/out/$n.m" "$s/out/$n.pm" 2>/dev/null | tr '\n' ' ' | cut -c1-90)"; fi; done
}
export -f one
ls -d "$W"/s* | xargs -P $((JOBS+1)) -I{} bash -c 'one {}' > "$W/result"
grep FAIL "$W/result" | sort; echo "$(grep -c PASS "$W/result") the same, $(grep -c FAIL "$W/result") not"; ! grep -q FAIL "$W/result"

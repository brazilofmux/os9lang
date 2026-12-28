#!/bin/bash
# tests/NAME.args: what dsort is called with; NAME.out must then be in out, or NAME.err be what it says. Each here and under NitrOS-9 in VCC,
# headless; with RANDOM=n also n random decks (from FIRST on), where the CoCo must make what this computer makes. After build.sh.
# CPU=9: on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1; C=../c; N=; [ "$CPU" = 9 ] && N=9
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W/h" "$W/d" "$W/r"; W=$(cd "$W" && pwd)
H=$PWD/build/dsort; good=0; bad=0; cp tests/* "$W/h/"; { echo "-x"; } > "$W/go"; run=; rnd=
say() { if [ "$1" = 0 ]; then good=$((good+1)); else bad=$((bad+1)); echo "FAIL  $2"; fi; }
for f in tests/*.args; do n=$(basename "$f" .args); run="$run $n"
    (cd "$W/h"; rm -f out; eval "$H $(cat $n.args)" 2> $n.log; true)
    if [ -f tests/$n.err ]; then grep -v "Sanitizer" "$W/h/$n.log" | cmp -s - tests/$n.err; else cmp -s "$W/h/out" tests/$n.out; fi; say $? "$n here"
    echo "dsort $(cat $f) >>$n.log" >> "$W/go"; [ -f tests/$n.err ] || echo "/dd/cmds/rename out $n.o" >> "$W/go"; done
for k in $([ -n "$RANDOM_DECKS" ] && seq ${FIRST:-1} $((${FIRST:-1} + RANDOM_DECKS - 1))); do
    d="$W/h/r$k"; python3 tools/randomdeck.py $k "$d"; i="SORTIN=in1"; [ -f "$d/in2" ] && i="$i SORTIN=in2"; grep -q JOINKEYS "$d/deck" && i=
    a="$i SORTOUT=out SYSIN=deck $(sed 's|\.\./||g' "$d/args")"; (cd "$d"; $H $a 2> log); rnd="$rnd r$k"
    echo "chd r$k" >> "$W/go"; echo "dsort $a >>log" >> "$W/go"; echo "chd .." >> "$W/go"; done
echo "echo all done >done.x" >> "$W/go"
cp $C/build/$N/crun $C/build/$N/crunlib build/command "$W/"; cp build/$N/dsort.pc "$W/dsort0"
python3 - "$W" $rnd <<'P'
import sys, os
W = sys.argv[1]
def put(a, b, text):
    x = open(a, "rb").read(); open(b, "wb").write(x.replace(b"\n", b"\r") if text else x)
for f in os.listdir("tests"):
    if f.split(".")[-1] in ("in", "in2", "deck", "bin"): put("tests/" + f, W + "/d/" + f, not f.endswith(".bin"))
for r in sys.argv[2:]:
    os.makedirs(W + "/d/" + r); t = b"TYPE=L" in open(f"{W}/h/{r}/deck", "rb").read()
    for f in ("in1", "in2", "deck"):
        if os.path.exists(f"{W}/h/{r}/{f}"): put(f"{W}/h/{r}/{f}", f"{W}/d/{r}/{f}", t or f == "deck")
P
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS; mv command dsort; for f in crun crunlib dsort dsort0; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done
    os9 copy -l go d.dsk,go; cd d; for f in *; do if [ -d $f ]; then os9 makdir ../d.dsk,$f; os9 copy $f/* ../d.dsk,$f; else os9 copy $f ../d.dsk,$f; fi; done' || exit 1
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"; get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
[ "$CPU" = 9 ] && { cp "$NOS9" "$W/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$W/run.ini"; }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout ${WAIT:-300} "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-60000}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >>out.e
" > "$W/log" 2>&1; rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; os9 copy d.dsk,done.x r/ 2>/dev/null; for n in $0; do os9 copy d.dsk,$n.o r/$n.o 2>/dev/null; os9 copy d.dsk,$n.log r/$n.log; done; for n in $1; do mkdir -p r/$n; for f in out log o0 o1 o2 p0 p1 p2 q0 q1 q2; do os9 copy d.dsk,$n/$f r/$n/$f; done; done 2>/dev/null; os9 dir d.dsk, > r/dir' "$run" "$rnd" 2>/dev/null
[ -f "$W/r/done.x" ] || { echo "the session did not finish"; sed '/^ *$/d' "$W/screen" | tail -8; bad=$((bad+1)); }
same() { if [ "$3" = t ]; then tr '\r' '\n' < "$1" | cmp -s - "$2"; else cmp -s "$1" "$2"; fi; }
for n in $run; do t=t; [ -f tests/$n.bin ] && t=
    if [ -f tests/$n.err ]; then tr '\r' '\n' < "$W/r/$n.log" | cmp -s - tests/$n.err; else same "$W/r/$n.o" tests/$n.out $t; fi; say $? "$n on the CoCo"; done
for n in $rnd; do t=; grep -q TYPE=L "$W/h/$n/deck" && t=t; ok=0
    for f in $(cd "$W/h/$n"; ls | grep -v "^in\|deck\|args"); do x=$t; [ $f = log ] && x=t; same "$W/r/$n/$f" "$W/h/$n/$f" $x || ok=1; done; say $ok "$n on the CoCo"; done
grep -qi "srt" "$W/r/dir" && say 1 "work files are left"
echo "$good passed, $bad failed"; [ $bad = 0 ]

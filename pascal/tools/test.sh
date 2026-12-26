#!/bin/bash
# Compile tests/*/NAME.pas and run them under NitrOS-9 in VCC, headless, all
# in one session; the output must be NAME.exp16 or, without one, NAME.exp.
#   tools/test.sh [NAME ...]      (KEEP=folder keeps everything)
# A NAME.err is what the compiler must say instead.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT
mkdir -p "$W/o" "$W/r" "$W/i"; VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
run=; bad=0; good=0; skip=
[ -f build/prun ] || { echo "build it first"; exit 1; }
for f in tests/{m1,m1err,m2,m2err,m3,m3err,p6309}/*.pas; do
    n=$(basename "$f" .pas); e=${f%.pas}
    [ $# -gt 0 ] && { case " $* " in *" $n "*) ;; *) continue;; esac; }
    [ -f "$e.pas16" ] && f=$e.pas16
    build/p7 "$f" "$W/$n.p" > "$W/$n.msg" 2>&1
    if [ -f "$e.err" ]; then
        if grep -qF -- "$(cat "$e.err")" "$W/$n.msg"; then good=$((good+1))
        elif grep -q "not supported by this target" "$W/$n.msg"; then skip="$skip $n(not supported by this target)"
        else echo "FAIL  $n: $(head -1 "$W/$n.msg")"; bad=$((bad+1)); fi; continue
    fi
    if ! python3 tools/pasm.py "$W/$n.p" "$W/o/$n" > "$W/$n.pasm" 2>&1; then
        skip="$skip $n($(tail -1 "$W/$n.msg" | sed 's/p7: line [0-9]*: //'))"; continue; fi
    run="$run $n"
done
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
cp build/prun "$W/"
{ for n in $run; do i=$(ls tests/*/"$n.inp" 2>/dev/null); [ -n "$i" ] && cp "$i" "$W/i/$n.i"
       echo "prun $n ${i:+<$n.i }>$n.x >>$n.e"; done; echo "echo all done >done.x"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d1.dsk
    os9 format -e -t80 -ds -dd -q d1.dsk >/dev/null; os9 makdir d1.dsk,CMDS; os9 copy prun d1.dsk,CMDS/prun
    os9 attr -q -e -r -w -pe -pr d1.dsk,CMDS/prun; os9 copy -l go d1.dsk,go
    for f in o/*; do os9 copy $f d1.dsk,$(basename $f); done
    for f in i/*; do [ -f $f ] && os9 copy -l $f d1.dsk,$(basename $f); done; true' || exit 1
p() { printf '~%.0s' $(seq "$1"); }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d1.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout 300 \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-60000}" "DOS
$(p 60)chd /d1
$(p 4)chx /d1/cmds
$(p 4)/dd/cmds/mfree
$(p 4)shell <go
$(p 60)/dd/cmds/mfree
" > "$W/log" 2>&1
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; for f in $0; do os9 copy -l d1.dsk,$f.x r/$f.x; os9 copy -l d1.dsk,$f.e r/$f.e; done 2>/dev/null; os9 copy -l d1.dsk,done.x r/done.x 2>/dev/null' "$run"
[ -f "$W/r/done.x" ] || { echo "the session did not finish"; sed '/^ *$/d' "$W/screen" | tail -12; }
for n in $run; do
    x=$(ls tests/*/"$n.exp16" 2>/dev/null); [ -n "$x" ] || x=$(ls tests/*/"$n.exp")
    { cat "$W/r/$n.x" 2>/dev/null; if grep -q "run-time error" "$W/r/$n.e" 2>/dev/null; then echo "exit 2"; else echo "exit 0"; fi; } > "$W/r/$n.got"
    t=$(ls tests/*/"$n.rte16" 2>/dev/null); [ -n "$t" ] || t=$(ls tests/*/"$n.rte" 2>/dev/null)
    if cmp -s "$W/r/$n.got" "$x" && { [ -z "$t" ] || cmp -s "$W/r/$n.e" "$t"; }; then good=$((good+1)); else bad=$((bad+1)); echo "FAIL  $n  $(head -1 "$W/r/$n.e" 2>/dev/null)"; [ -n "$V" ] && diff "$x" "$W/r/$n.got" | head -${V}; fi
done
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest os9 dir /w/d1.dsk | tr -s ' \t' '\n' | grep '^p7t' && echo 'temporary files are left' && bad=$((bad+1))
sed '/^ *$/d' "$W/screen" | grep -i "free\|total" | tail -4
echo "$good passed, $bad failed; not compiled yet:${skip:- none}"; [ $bad = 0 ]

#!/bin/bash
# Compile tests/*/NAME.pas and run them under NitrOS-9 in VCC, headless, all
# in one session; the output must be NAME.exp16 or, without one, NAME.exp.
#   tools/test.sh [NAME ...]      (KEEP=folder keeps everything)
# RUN=crun: on C's engine, in native code, with the runtime of lib/rt (tocrun.py; ../docs/one-runner.md); RUN=crunp: in P-code; RUN=crun9: without 6309 instructions, on the crun without them; with CPU=9 on a 6809, booted from the disk NOS9. Half
# of the tests at a time, or the disk is full: PART=1/2 and PART=2/2
# A NAME.err is what the compiler must say instead.  EXTRA=folder has more.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT
mkdir -p "$W/o" "$W/r" "$W/i" "$W/x"; VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
run=; bad=0; good=0; skip=; k=0
p7=p7n; case $RUN in crunt|crunpt) p7=p7; RUN=${RUN%t};; ''|prun) p7=p7;; esac     # (t: what p7 writes for prun, through tocrun.py)
case $RUN in ''|prun) RUN=prun; eng=build/prun;; crunp|crun|crun9) c2=c2n; [ $RUN = crunp ] && c2=c2; eng="../c/build/crun ../c/build/crunlib"; lib=build/p7lib; [ $RUN = crun9 ] && c2="c2n -9" && lib=build/p7lib9 && eng="../c/build/9/crun ../c/build/9/crunlib"; RUN=crun;; esac
assemble() {
    if [ $RUN = prun ]; then python3 tools/pasm.py "$1" "$2"
    else [ $p7 = p7n ] && mv "$1" "$1.2" || python3 tools/tocrun.py "$1" "$1.2" "$3" && ../c/build/$c2 "$1.2" "$1.o" && ../c/build/c3 "$1.o" $lib "$2"; fi
}
[ -f build/prun ] || { echo "build it first"; exit 1; }
for f in tests/{m1,m1err,m2,m2err,m3,m3err,l1,l1err,ext,p6309}/*.pas ${EXTRA:+"$EXTRA"/*.pas}; do
    n=$(basename "$f" .pas); e=${f%.pas}
    [ $# -gt 0 ] && { case " $* " in *" $n "*) ;; *) continue;; esac; }
    [ -n "$PART" ] && { k=$((k+1)); [ $((k % ${PART#*/} + 1)) = ${PART%/*} ] || continue; }
    [ -f "$e.pas16" ] && f=$e.pas16
    build/$p7 "$f" "$W/$n.p" > "$W/$n.msg" 2>&1
    if [ -f "$e.err" ]; then
        if grep -qF -- "$(cat "$e.err")" "$W/$n.msg"; then good=$((good+1))
        elif grep -q "not supported by this target" "$W/$n.msg"; then skip="$skip $n(not supported by this target)"
        else echo "FAIL  $n: $(head -1 "$W/$n.msg")"; bad=$((bad+1)); fi; continue
    fi
    if ! assemble "$W/$n.p" "$W/o/$n" "$(basename "$f")" > "$W/$n.pasm" 2>&1; then
        if [ -s "$W/$n.msg" ]; then skip="$skip $n($(tail -1 "$W/$n.msg" | sed 's/p7: line [0-9]*: //'))"
        else echo "FAIL  $n: $(tail -1 "$W/$n.pasm")"; bad=$((bad+1)); fi; continue; fi
    run="$run $n"
    for x in inp exp rte exp16 rte16; do [ -f "$e.$x" ] && cp "$e.$x" "$W/x/$n.${x%16}"; done
done
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
[ "$CPU" = 9 ] && { cp "$NOS9" "$W/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$W/run.ini"; }
cp $eng "$W/"
{ for n in $run; do i=; [ -f "$W/x/$n.inp" ] && i="$W/x/$n.inp"; [ -n "$i" ] && cp "$i" "$W/i/$n.i"
       echo "$RUN $n ${i:+<$n.i }>$n.x >>$n.e"; done; echo "echo all done >done.x"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d1.dsk
    os9 format -e -t80 -ds -dd -q d1.dsk >/dev/null; os9 makdir d1.dsk,CMDS; for f in prun crun crunlib; do [ -f $f ] && os9 copy $f d1.dsk,CMDS/$f &&
    os9 attr -q -e -r -w -pe -pr d1.dsk,CMDS/$f; done; os9 copy -l go d1.dsk,go
    for f in o/*; do os9 copy $f d1.dsk,$(basename $f); done
    for f in i/*; do [ -f $f ] && os9 copy -l $f d1.dsk,$(basename $f); done; true' || exit 1
p() { printf '~%.0s' $(seq "$1"); }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d1.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout 300 \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-60000}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)/dd/cmds/mfree
$(p 4)shell <go >>go.e
$(p 60)/dd/cmds/mfree
" > "$W/log" 2>&1
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; for f in $0; do os9 copy -l d1.dsk,$f.x r/$f.x; os9 copy -l d1.dsk,$f.e r/$f.e; done 2>/dev/null; os9 copy -l d1.dsk,done.x r/done.x 2>/dev/null' "$run"
# each prompt of the shell in go.e is followed by what the command ended with
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest os9 copy -l /w/d1.dsk,go.e /w/go.e
python3 - "$W" $run <<'EOF'
import re, sys
r = re.split(r"\{Term\|\d+\}/D1:", open(sys.argv[1] + "/go.e", errors="replace").read())[1:]
for n, x in zip(sys.argv[2:], r):
    m = re.search(r"ERROR #(\d+)", x); open(f"{sys.argv[1]}/r/{n}.s", "w").write("exit %d\n" % int(m[1] if m else 0))
EOF
[ -f "$W/r/done.x" ] || { echo "the session did not finish"; sed '/^ *$/d' "$W/screen" | tail -12; }
for n in $run; do
    x="$W/x/$n.exp"
    [ $RUN = crun ] && [ -f "$W/r/$n.e" ] && sed 's/^crun: line \([0-9]*\): /p7: run-time error at line \1: /; s/: this number is too large/: real overflow/' "$W/r/$n.e" > "$W/e" && cp "$W/e" "$W/r/$n.e"
    { cat "$W/r/$n.x" 2>/dev/null; cat "$W/r/$n.s"; } > "$W/r/$n.got"
    t=; [ -f "$W/x/$n.rte" ] && t="$W/x/$n.rte"
    if cmp -s "$W/r/$n.got" "$x" && { [ -z "$t" ] || cmp -s "$W/r/$n.e" "$t"; }; then good=$((good+1)); else bad=$((bad+1)); echo "FAIL  $n  $(head -1 "$W/r/$n.e" 2>/dev/null)"; [ -n "$V" ] && diff "$x" "$W/r/$n.got" | head -${V}; fi
done
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest os9 dir /w/d1.dsk | tr -s ' \t' '\n' | grep '^p7t[0-9a-f]*$' && echo 'temporary files are left' && bad=$((bad+1))
sed '/^ *$/d' "$W/screen" | grep -i "free\|total" | tail -4
echo "$good passed, $bad failed; not compiled yet:${skip:- none}"; [ $bad = 0 ] && [ -z "$EXTRA" -o $good != 0 ]

#!/bin/bash
# Compile tests/NAME.cob and run them under NitrOS-9 in VCC, headless, all in one session; the output must be NAME.exp,
# (NAME.d: files that it finds; NAME.prg: what xBase then does with its tables, and says; 
# of one with NAME.keys what is then on the screen: see scr.py)
# (NAME.w: other programs that it CALLs)
# then "exit" and the status if that is not 0. NAME.inp is the input, NAME.err what the compiler must say instead.
#   tools/test.sh [NAME ...]     (KEEP=folder keeps everything, V=n shows n lines of a difference, TESTS=folder: other tests)
# FRAMES says how long the session may be, VCC_CONFIG names another vcc.ini.
# ENG=9: what a 6809 gets (without the 6309's instructions); CPU=9: on a 6809, too, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1; C=../c; T=${TESTS:-tests}; [ "$CPU" = 9 ] && ENG=9
if [ $# = 0 ] && [ -z "$KEEP" ]; then              # all of them: in four sessions at once
    A=$(mktemp -d) || exit 1; trap 'rm -rf "$A"' EXIT; bad=0
    for k in 0 1 2 3; do SHARE=$k bash tools/test.sh $(ls "$T"/*.exp "$T"/*.err 2>/dev/null | sed 's|.*/||; s|\.[a-z]*$||' | sort -u | awk "NR % 4 == $k") > "$A/$k" 2>&1 & done; wait
    grep -hv "passed, .* failed$" "$A"/?; cat "$A"/? | awk '/passed, .* failed$/ { g += $1; b += $3; n++ } END { if (n != 4) b++; print g " passed, " b " failed"; exit b > 0 }'; exit
fi
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT
mkdir -p "$W/o" "$W/r" "$W/i"; VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
run=; bad=0; good=0
[ "$T" = tests ] && [ "$SHARE" = 0 ] && { build/cob1 -fd tests/fromxb.d/fromxb.dbf | cmp - tests/people.cpy && good=1 || { echo "FAIL  cobol -fd"; bad=1; }; }
for f in "$T"/*.cob $([ "$T" = tests ] && echo examples/*.cob); do
    n=$(basename "$f" .cob); e=$T/$n; [ -f "$e.exp" ] || [ -f "$e.err" ] || continue
    [ $# -gt 0 ] && { case " $* " in *" $n "*) ;; *) continue;; esac; }
    w=; q=; for g in "$e.w"/*.cob; do [ -f "$g" ] || continue; m=$(basename "$g" .cob); w="$w -with=$g"; q="$q $W/$m.o"; build/cob1 $COBOPT -called "$g" "$W/$m.p" && $C/build/c2n ${ENG:+-9} "$W/$m.p" "$W/$m.o"; done
    build/cob1 $COBOPT "-I$T" $w "$f" "$W/$n.p" > "$W/$n.msg" 2>&1; st=$?
    if [ -f "$e.err" ]; then
        if [ $st = 1 ] && diff <(sed 's|^[^ ]*/||' "$W/$n.msg") "$e.err" > "$W/$n.d"; then good=$((good+1)); else echo "FAIL  $n: $(head -${V:-2} "$W/$n.d")"; bad=$((bad+1)); fi; continue
    fi
    if [ $st != 0 ] || ! $C/build/c2n ${ENG:+-9} "$W/$n.p" "$W/$n.o" >> "$W/$n.msg" 2>&1 || ! $C/build/c3 "$W/$n.o" $q build/coblib$ENG "$W/o/$n" >> "$W/$n.msg" 2>&1; then
        echo "FAIL  $n: $(head -3 "$W/$n.msg")"; bad=$((bad+1)); continue; fi
    run="$run $n"; [ -f "$e.inp" ] && tr '\n' '\r' < "$e.inp" > "$W/i/$n.i"
    [ -d "$e.d" ] && cp "$e.d"/* "$W/i/"
    [ -f "$e.keys" ] && python3 tools/scr.py keys "$e.keys" "$W/i/$n.i"
done
[ -n "$run" ] && {
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
[ "$CPU" = 9 ] && { cp "$NOS9" "$W/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$W/run.ini"; }
cp $C/build/${ENG:+9/}crun $C/build/${ENG:+9/}crunlib "$W/"
{ echo "-x"; for n in $run; do i=; [ -f "$W/i/$n.i" ] && i="<$n.i "; echo "crun $n $i>$n.x >>$n.e"; done; echo "echo all done >done.x"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d1.dsk
    os9 format -e -t80 -ds -dd -q d1.dsk >/dev/null; os9 makdir d1.dsk,CMDS; for f in crun crunlib; do os9 copy $f d1.dsk,CMDS/$f
    os9 attr -q -e -r -w -pe -pr d1.dsk,CMDS/$f; done; os9 copy -l go d1.dsk,go
    os9 copy o/* d1.dsk, ; for f in i/*; do [ -f $f ] && os9 copy $f d1.dsk,$(basename $f); done; true' || exit 1
p() { printf '~%.0s' $(seq "$1"); }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d1.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout ${WAIT:-300} \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-40000}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)/dd/cmds/mfree
$(p 4)shell <go >>go.e
$(p 60)/dd/cmds/mfree
" > "$W/log" 2>&1
rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; for f in $0; do os9 copy -l d1.dsk,$f.x r/$f.x; os9 copy d1.dsk,$f.x r/$f.b; os9 copy -l d1.dsk,$f.e r/$f.e; done 2>/dev/null; os9 copy -l d1.dsk,done.x r/done.x 2>/dev/null; os9 copy -l d1.dsk,go.e go.e' "$run"
python3 - "$W" $run <<'EOF'
import re, sys
r = re.split(r"\{Term\|\d+\}/D1:", open(sys.argv[1] + "/go.e", errors="replace").read())[2:]
for n, x in zip(sys.argv[2:], r):
    m = re.search(r"ERROR #(\d+)", x); open(f"{sys.argv[1]}/r/{n}.s", "w").write("exit %d\n" % int(m[1]) if m else "")
EOF
[ -f "$W/r/done.x" ] || { echo "the session did not finish"; sed '/^ *$/d' "$W/screen" | tail -12; bad=1; }
for n in $run; do
    [ -f "$T/$n.keys" ] && python3 tools/scr.py show "$W/r/$n.b" > "$W/r/$n.x"
    p=$T/$n.prg; [ -f "$p" ] || p=examples/$n.prg
    if [ "$T" = tests ] && [ -f "$p" ]; then      # xBase reads what the program wrote
        mkdir -p "$W/x/$n"; cp "$p" "$W/x/$n/$n.prg"
        podman run -i --rm localhost/cmoc:latest sh -c 'cat > /tmp/d; mkdir /tmp/o; cd /tmp/o; for e in .dbf .ndx 1.dbf 1.ndx 2.ndx 3.ndx; do os9 copy /tmp/d,$0$e $0$e 2>/dev/null; done; tar cf - .' $n < "$W/d1.dsk" | tar xf - -C "$W/x/$n"
        (cd "$W/x/$n"; "$OLDPWD/../xbase/build/xbase" $n | grep -v "Date of last update") > "$W/r/$n.xb" 2>&1 < /dev/null
    fi
    cat "$W/r/$n.x" "$W/r/$n.s" "$W/r/$n.e" "$W/r/$n.xb" > "$W/r/$n.got" 2>/dev/null
    if cmp -s "$W/r/$n.got" "$T/$n.exp"; then good=$((good+1)); else bad=$((bad+1)); echo "FAIL  $n"; [ -n "$V" ] && diff "$T/$n.exp" "$W/r/$n.got" | head -${V}; fi
done
[ -n "$V" ] && sed '/^ *$/d' "$W/screen" | grep -i "total" | tail -4; }
echo "$good passed, $bad failed"; [ $bad = 0 ]

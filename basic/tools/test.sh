#!/bin/bash
# Compile tests/*/NAME.bas and run them under NitrOS-9 in VCC, headless, all in
# one session. The output must be NAME.exp; a last line there that begins with
# "Error in line" is what the program says as it fails.
#   tools/test.sh [NAME ...]      (KEEP=folder keeps everything, V=n shows n lines)
# A NAME.err is what the compiler must say instead. EXTRA=folder has more.
# ORACLE=command also holds the .exp files to another BASIC, run on each program.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT
mkdir -p "$W/o" "$W/r" "$W/x"; VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
[ -f build/brun ] || { echo "build it first"; exit 1; }
run=; bad=0; good=0; fail() { echo "FAIL  $1"; bad=$((bad+1)); }
for f in tests/*/*.bas ${EXTRA:+"$EXTRA"/*.bas}; do
    n=$(basename "$f" .bas); e=${f%.bas}
    [ $# -gt 0 ] && { case " $* " in *" $n "*) ;; *) continue;; esac; }
    build/bc "$f" "$W/$n.p" > "$W/$n.msg" 2>&1
    if [ -f "$e.err" ]; then
        if cmp -s "$e.err" "$W/$n.msg"; then good=$((good+1)); else fail "$n: $(head -1 "$W/$n.msg")"; fi; continue; fi
    if [ -n "$ORACLE" ] && ! $ORACLE "$f" 2>/dev/null | cmp -s - "$e.exp"; then fail "$n.exp is not what the other BASIC prints"; fi
    python3 ../pascal/tools/pasm.py -B "$W/$n.p" "$W/o/$n" > "$W/$n.pasm" 2>&1 || { fail "$n: $(cat "$W/$n.msg" "$W/$n.pasm" | head -1)"; continue; }
    cp "$e.exp" "$W/x/"; run="$run $n"
done
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
if [ -n "$run" ]; then
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
cp build/brun "$W/"; { for n in $run; do echo "brun $n >$n.x >>$n.e"; done; echo "echo all done >done.x"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d1.dsk
    os9 format -e -t80 -ds -dd -q d1.dsk >/dev/null; os9 makdir d1.dsk,CMDS; os9 copy brun d1.dsk,CMDS/brun
    os9 attr -q -e -r -w -pe -pr d1.dsk,CMDS/brun; os9 copy -l go d1.dsk,go
    for f in o/*; do os9 copy $f d1.dsk,$(basename $f); done; true' || exit 1
VCC_INI="$W/run.ini" VCC_DISK1="$W/d1.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout 110 \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-40000}" "DOS
$(p 60)chd /d1
$(p 4)chx /d1/cmds
$(p 4)/dd/cmds/mfree
$(p 4)shell <go >>go.e
$(p 60)/dd/cmds/mfree
" > "$W/log" 2>&1; rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; for f in $0; do os9 copy -l d1.dsk,$f.x r/$f.x; os9 copy -l d1.dsk,$f.e r/$f.e; done 2>/dev/null; os9 copy -l d1.dsk,done.x r/done.x 2>/dev/null' "$run"
[ -f "$W/r/done.x" ] || { fail "the session did not finish"; sed '/^ *$/d' "$W/screen" | tail -12; }
for n in $run; do
    { cat "$W/r/$n.x"; cat "$W/r/$n.e"; } > "$W/r/$n.got" 2>/dev/null
    if cmp -s "$W/r/$n.got" "$W/x/$n.exp"; then good=$((good+1)); else fail "$n"; [ -n "$V" ] && diff "$W/x/$n.exp" "$W/r/$n.got" | head -"$V"; fi
done
sed '/^ *$/d' "$W/screen" | grep -i "free\|total" | tail -4
fi
echo "$good passed, $bad failed"; [ $bad = 0 ]

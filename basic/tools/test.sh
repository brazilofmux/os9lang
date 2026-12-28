#!/bin/bash
# Compile tests/*/NAME.bas and run them under NitrOS-9 in VCC, headless, in
# JOBS=4 sessions at once. The output must be NAME.exp; a last line there that begins with
# "Error in line" is what the program says as it fails.
#   tools/test.sh [NAME ...]      (KEEP=folder keeps everything, V=n shows n lines)
# A NAME.err is what the compiler must say instead. EXTRA=folder has more.
# A NAME.in is its input.
# MEM=1 runs them from memory, as basic does, with tests/runner.pas.
# LINES1=1 has them made by basic's compiler, line by line; lines get numbers if they have none.
# With a NAME.val (from tests/sng.py) numbers are held to that, not to the .exp.
# ENG=9: with the brun for a 6809 (tools/build9.sh); CPU=9: on a 6809, too, booted from the disk NOS9.
# ORACLE=command also holds the .exp files to another BASIC, run on each program.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT
rm -f "$W"/r/*; mkdir -p "$W/o" "$W/r" "$W/x"; VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
[ "$CPU" = 9 ] && ENG=9; [ -f build/$ENG/brun ] || { echo "build it first"; exit 1; }
run=; vals=; bad=0; good=0; fail() { echo "FAIL  $1"; bad=$((bad+1)); }
for f in tests/*/*.bas ${EXTRA:+"$EXTRA"/*.bas}; do
    n=$(basename "$f" .bas); e=${f%.bas}
    [ $# -gt 0 ] && { case " $* " in *" $n "*) ;; *) continue;; esac; }
    if [ -n "$LINES1" ]; then
        [ -f "$e.err" ] && continue
        { python3 tests/number.py "$f" && echo FILE; } > "$W/$n.l" 2> "$W/$n.msg" || { skip="$skip $n"; continue; }
        build/lines "$W/o/$n" "$W/$n.d" < "$W/$n.l" > "$W/$n.msg" 2>&1; [ -s "$W/o/$n" ] || { fail "$n: $(tail -2 "$W/$n.msg" | tr '\n' ' ')"; continue; }
        python3 tests/number.py "$f" "$e.exp" > "$W/x/$n.exp"; rm -f "$W/x/$n.in"; [ -f "$e.in" ] && cp "$e.in" "$W/x/"; [ -f "$e.val" ] && cp "$e.val" "$W/x/"; run="$run $n"; continue
    fi
    build/bc "$f" "$W/$n.p" "$W/$n.q" > "$W/$n.msg" 2>&1
    if [ -f "$e.err" ]; then
        if cmp -s "$e.err" "$W/$n.msg"; then good=$((good+1)); else fail "$n: $(head -1 "$W/$n.msg")"; fi; continue; fi
    if [ -n "$ORACLE" ] && ! $ORACLE "$f" 2>/dev/null | cmp -s - "$e.exp"; then fail "$n.exp is not what the other BASIC prints"; fi
    python3 ../pascal/tools/pasm.py -B "$W/$n.p" "$W/$n.q" "$W/o/$n" > "$W/$n.pasm" 2>&1 || { fail "$n: $(cat "$W/$n.msg" "$W/$n.pasm" | head -1)"; continue; }
    cp "$e.exp" "$W/x/"; rm -f "$W/x/$n.in"; [ -f "$e.in" ] && cp "$e.in" "$W/x/"; [ -f "$e.val" ] && cp "$e.val" "$W/x/"; run="$run $n"
done
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
# one session: the tests named, in a folder of its own
session() { # NUMBER TEST ...
    local d="$W/s$1"; shift; rm -rf "$d"; mkdir -p "$d/o" "$d/r"
    cp -c "$(get VHDImage)" "$d/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$d/hd.vhd"; cp "$(get 'Disk#0')" "$d/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$d/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$d/boot.dsk|" "$INI" > "$d/run.ini"
    [ "$CPU" = 9 ] && { cp "$NOS9" "$d/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$d/run.ini"; }
    cp build/$ENG/brun build/$ENG/brunlib ../c/build/$ENG/crun ../c/build/$ENG/crunlib "$d/"; cp build/$ENG/runner.pc "$d/runner"; for n in "$@"; do cp "$W/o/$n" "$d/o/"; [ -f "$W/x/$n.in" ] && tr "\n" "\r" < "$W/x/$n.in" > "$d/o/$n.in"; done
    { for n in "$@"; do i=; [ -f "$W/x/$n.in" ] && i="<$n.in "; if [ -n "$MEM" ]; then echo "crun runner $n @brunlib $i>$n.x >>$n.e"; else echo "brun $n $i>$n.x >>$n.e"; fi; done; echo "echo all done >done.x"; } > "$d/go"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d1.dsk
        os9 format -e -t80 -ds -dd -q d1.dsk >/dev/null; os9 makdir d1.dsk,CMDS; os9 copy brun d1.dsk,CMDS/brun
        os9 copy brunlib d1.dsk,CMDS/brunlib; os9 copy crun d1.dsk,CMDS/crun; os9 copy crunlib d1.dsk,CMDS/crunlib; os9 copy runner d1.dsk,runner; for f in brun brunlib crun crunlib; do os9 attr -q -e -r -w -pe -pr d1.dsk,CMDS/$f; done; os9 copy -l go d1.dsk,go
        for f in o/*; do os9 copy $f d1.dsk,$(basename $f); done; true' || return
    VCC_INI="$d/run.ini" VCC_DISK1="$d/d1.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$d/screen" timeout ${LIMIT:-110} \
        "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-$([ -n "$MEM" ] && echo 90000 || echo 65000)}" "DOS
$(p 60)${CPU:+
$(p 20)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)/dd/cmds/merge /dd/sys/stdfonts
$(p 4)/dd/cmds/mfree
$(p 4)shell <go >>go.e
$(p 60)/dd/cmds/mfree
" > "$d/log" 2>&1; rm -f "$d/hd.vhd"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; for f in "$@"; do os9 copy -l d1.dsk,$f.x r/$f.x; os9 copy -l d1.dsk,$f.e r/$f.e; done 2>/dev/null; os9 copy -l d1.dsk,done.x r/done.x 2>/dev/null; os9 free d1.dsk | sed -n "s/ Free sectors.*//p" > free' sh "$@"
}
if [ -n "$run" ]; then
set -- $run; JOBS=${JOBS:-$(($# > 120 ? ($# + 29) / 30 : 4))}      # about 40 fill a disk
 [ $# -lt $JOBS ] && JOBS=$#
for j in $(seq "$JOBS"); do
    mine=; k=0; for n in "$@"; do k=$((k+1)); [ $((k % JOBS + 1)) = "$j" ] && mine="$mine $n"; done
    session "$j" $mine &
done; wait
for j in $(seq "$JOBS"); do
    d="$W/s$j"; cp "$d"/r/* "$W/r/" 2>/dev/null
    [ -f "$d/r/done.x" ] || { fail "session $j did not finish"; sed '/^ *$/d' "$d/screen" 2>/dev/null | tail -12; }
    [ "$(tr -dc 0-9 < "$d/free")" -ge 40 ] || fail "session $j: its disk is full"
    free=$(sed '/^ *$/d' "$d/screen" 2>/dev/null | grep -i "total" | sort -u | wc -l)
    [ ! -f "$d/r/done.x" ] || [ "$free" -eq 1 ] || fail "session $j: the memory that is free changed"
done
for n in $run; do
    { cat "$W/r/$n.x"; cat "$W/r/$n.e"; } > "$W/r/$n.got" 2>/dev/null
    if [ -f "$W/x/$n.val" ]; then vals="$vals $W/x/$n.val $W/r/$n.got"; continue; fi
    if cmp -s "$W/r/$n.got" "$W/x/$n.exp"; then good=$((good+1)); else fail "$n"; [ -n "$V" ] && diff -a "$W/x/$n.exp" "$W/r/$n.got" | head -"$V"; fi
done
fi
[ -n "$vals" ] && { python3 tests/sng.py check $vals || fail "values"; }
[ -n "$skip" ] && echo "not run, their numbers are not in order:$skip"
echo "$good passed, $bad failed"; [ $bad = 0 ]

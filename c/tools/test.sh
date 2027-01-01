#!/bin/bash
# Compile tests/NAME.c and run them under NitrOS-9 in VCC, headless, all in one session;
# the output must be NAME.exp, then "exit" and the status if that is not 0.
#   tools/test.sh [NAME ...]      (KEEP=folder keeps everything, V=n shows n lines of a difference)
# A NAME.err is what the compiler must say instead, NAME.inp the input, NAME.arg the
# parameters, and the folder NAME.d has the other files of the program, also in assembler. EXTRA=folder has more tests.
# NATIVE=1: the programs in native code, by c2n; NATIVE=2: the library, too; NATIVE=9: both without 6309 instructions.
# CHECK=1: all with -g, the checks of pointers; NAME.opt has c1's options for one program.
# ENG=9: with the crun for a 6809; CPU=9: on a 6809, too, with the NitrOS-9 disk that NOS9 names (80 tracks, two sides).
# FRAMES says how long the session may be, VCC_CONFIG names another vcc.ini.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT
mkdir -p "$W/o" "$W/r" "$W/i"; VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
[ "$NATIVE" = 9 ] || [ "$CPU" = 9 ] && ENG=9; run=; bad=0; good=0; c2=build/c2; lib=build/clib; [ -n "$NATIVE" ] && c2=build/c2n; [ "$NATIVE" = 2 ] && lib=build/nlib; [ "$CPU$ENG" ] && lib=build/clib9; [ "$NATIVE" = 9 ] && { c2="build/c2n -9"; lib=build/lib9; }
[ -f build/c.lib ] || { echo "build it first"; exit 1; }
for f in tests/*.c ${EXTRA:+"$EXTRA"/*.c}; do
    n=$(basename "$f" .c); e=${f%.c}
    [ $# -gt 0 ] && { case " $* " in *" $n "*) ;; *) continue;; esac; }
    opt=${CHECK:+-g}; [ -f "$e.opt" ] && opt=$(cat "$e.opt")
    build/c1 -S $opt -Iinclude "$f" "$W/$n.p" > "$W/$n.msg" 2>&1; st=$?
    if [ -f "$e.err" ]; then
        [ $st = 0 ] && { python3 ../pascal/tools/pasm.py -C "$W/$n.p" build/c.lib "$W/no" > "$W/$n.msg" 2>&1; st=$?
            build/c1 $opt -Iinclude "$f" "$W/$n.p" && build/c2 "$W/$n.p" "$W/$n.o" && build/c3 "$W/$n.o" build/clib "$W/no" > /dev/null 2>&1 && st=0; }
        if [ $st = 1 ] && grep -qF -- "$(cat "$e.err")" "$W/$n.msg"; then good=$((good+1)); else echo "FAIL  $n: $(head -1 "$W/$n.msg")"; bad=$((bad+1)); fi; continue
    fi
    mkdir -p "$W/2"; two=        # c2 and c3 must make the same of it as pasm.py
    for g in "$f" "$e.d"/*.c; do [ -f "$g" ] && { m="$W/2/$(basename "$g" .c)"; build/c1 $opt -Iinclude "$g" "$m.p" > /dev/null 2>&1 && $c2 "$m.p" "$m.o" >> "$W/$n.msg2" 2>&1; two="$two $m.o"; }; done
    for g in "$e.d"/*.asm; do [ -f "$g" ] && { m="$W/2/$(basename "$g")"; python3 tools/asm.py ${ENG:+-9} "$g" "$m.o" >> "$W/$n.msg2" 2>&1; two="$two $m.o"; }; done
    build/c3 $two $lib "$W/2/prog" >> "$W/$n.msg2" 2>&1
    more=                       # the other files of a program are in a folder
    for g in "$e.d"/*.c; do [ -f "$g" ] && { m="$W/$n.$(basename "$g" .c).p"; build/c1 -S $opt -Iinclude "$g" "$m" >> "$W/$n.msg" 2>&1 || st=$?; more="$more $m"; }; done
    if grep -q '<far.h>' "$f" || ls "$e.d"/*.asm > /dev/null 2>&1; then cp "$W/2/prog" "$W/o/$n"        # (pasm.py does not know functions in assembler)
    elif [ $st != 0 ] || ! python3 ../pascal/tools/pasm.py -C "$W/$n.p" $more build/c.lib "$W/o/$n" >> "$W/$n.msg" 2>&1; then
        echo "FAIL  $n: $(head -3 "$W/$n.msg")"; bad=$((bad+1)); continue; fi
    if [ "$CPU" = 9 ] || [ -n "$NATIVE" ]; then grep -q . "$W/$n.msg2" && { echo "FAIL  $n: $(head -2 "$W/$n.msg2")"; bad=$((bad+1)); continue; }; cp "$W/2/prog" "$W/o/$n"; fi
    [ -n "$ENG" ] && [ "$(head -c 4 "$W/o/$n")" = ccP5 ] && printf 9 | dd of="$W/o/$n" bs=1 seek=2 conv=notrunc 2> /dev/null      # (c3 marks what is for a 6809)
    cmp -s "$W/o/$n" "$W/2/prog" || { echo "FAIL  $n: c2 and c3 make something else. $(head -2 "$W/$n.msg2")"; bad=$((bad+1)); continue; }
    run="$run $n"; [ -f "$e.arg" ] && cp "$e.arg" "$W/"; cp "$e.exp" "$W/$n.exp"; [ -f "$e.inp" ] && tr '\n' '\r' < "$e.inp" > "$W/i/$n.i"
done
# the compiler itself: c3 and pasm.py must agree on that, too
[ $# = 0 ] && [ -z "$NATIVE" ] && for p in c1 c2 c3; do
    l=; [ -f src/$p.pages ] && { l="$W/2/pages"; grep '^page' src/$p.pages > "$l"; }      # (what is in every page is native code only)
    build/c1 -S -DNOFAR -Iinclude -Ibuild src/$p.c "$W/2/t" && python3 ../pascal/tools/pasm.py -C ${l:+-c $l} "$W/2/t" build/c.lib "$W/2/a"
    build/c1 -DNOFAR -Iinclude -Ibuild src/$p.c "$W/2/p" && build/c2 "$W/2/p" "$W/2/o" && build/c3 ${l:+-p $l} "$W/2/o" build/clib "$W/2/b"
    if cmp "$W/2/a" "$W/2/b"; then good=$((good+1)); else echo "FAIL  $p itself"; bad=$((bad+1)); fi
done
[ -n "$run" ] && {
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
[ "$CPU" = 9 ] && { ENG=9; cp "$NOS9" "$W/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$W/run.ini"; }
cp build/${ENG:+9/}crun build/${ENG:+9/}crunlib "$W/"
{ echo "-x"; for n in $run; do i=; [ -f "$W/i/$n.i" ] && i="<$n.i "; echo "crun $n $(cat "$W/$n.arg" 2>/dev/null) $i>$n.x >>$n.e"; done; echo "echo all done >done.x"; } > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d1.dsk
    os9 format -e -t80 -ds -dd -q d1.dsk >/dev/null; os9 makdir d1.dsk,CMDS; for f in crun crunlib; do os9 copy $f d1.dsk,CMDS/$f
    os9 attr -q -e -r -w -pe -pr d1.dsk,CMDS/$f; done; os9 copy -l go d1.dsk,go
    os9 copy o/* d1.dsk, ; for f in i/*; do [ -f $f ] && os9 copy $f d1.dsk,$(basename $f); done; true' || exit 1
p() { printf '~%.0s' $(seq "$1"); }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d1.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout 300 \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-$((${CHECK:+2 *} ${CPU:+2 *} 30000))}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)/dd/cmds/mfree
$(p 4)shell <go >>go.e
$(p 60)/dd/cmds/mfree
" > "$W/log" 2>&1
rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; for f in $0; do os9 copy -l d1.dsk,$f.x r/$f.x; os9 copy -l d1.dsk,$f.e r/$f.e; done 2>/dev/null; os9 copy -l d1.dsk,done.x r/done.x 2>/dev/null; os9 copy -l d1.dsk,go.e go.e' "$run"
# each prompt of the shell in go.e is followed by what the command ended with
python3 - "$W" $run <<'EOF'
import re, sys
r = re.split(r"\{Term\|\d+\}/D1:", open(sys.argv[1] + "/go.e", errors="replace").read())[2:]
for n, x in zip(sys.argv[2:], r):
    m = re.search(r"ERROR #(\d+)", x); open(f"{sys.argv[1]}/r/{n}.s", "w").write("exit %d\n" % int(m[1]) if m else "")
EOF
[ -f "$W/r/done.x" ] || { echo "the session did not finish"; sed '/^ *$/d' "$W/screen" | tail -12; bad=1; }
for n in $run; do
    cat "$W/r/$n.x" "$W/r/$n.s" "$W/r/$n.e" > "$W/r/$n.got" 2>/dev/null
    if cmp -s "$W/r/$n.got" "$W/$n.exp"; then good=$((good+1)); else bad=$((bad+1)); echo "FAIL  $n"; [ -n "$V" ] && diff "$W/$n.exp" "$W/r/$n.got" | head -${V}; fi
done
[ -n "$V" ] && sed '/^ *$/d' "$W/screen" | grep -i "total" | tail -4; }
echo "$good passed, $bad failed"; [ $bad = 0 ]

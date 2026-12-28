#!/bin/bash
# basic on the (emulated) CoCo: each test program is loaded, run and must print its .exp; and
# tests/prompt/disk/*.bas are what is typed there, with what must be seen in *.exp. A line's number is as tests/number.py gives it.
#   tools/basictest.sh [NAME ...]    JOBS=8 sessions at once, FRAMES=90000 each at most, KEEP=folder, V=n shows n lines; RAM=1: with 512K
# CPU=9: on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1
N=; [ "$CPU" = 9 ] && N=9
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W/f" "$W/x"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"; run=; skip=; long=; typed=
for f in tests/s[1-9]*/*.bas ${EXTRA:+"$EXTRA"/*.bas}; do
    n=$(basename "$f" .bas); e=${f%.bas}; [ -f "$e.err" ] && continue; [ $# = 0 ] || case " $* " in *" $n "*) ;; *) continue;; esac
    python3 tests/number.py "$f" > "$W/f/$n.bas" 2> /dev/null || { skip="$skip $n"; continue; }
    [ $(wc -l < "$W/f/$n.bas") -gt 450 ] && { long="$long $n"; continue; }
    python3 tests/number.py "$f" "$e.exp" > "$W/x/$n"; run="$run $n"
done
for f in tests/prompt/*.txt; do n=$(basename "$f" .txt); [ $# = 0 ] || case " $* " in *" $n "*) ;; *) continue;; esac; typed="$typed $n"; done
[ -n "$skip" ] && echo "not run, their numbers are not in order:$skip"
[ -n "$long" ] && echo "not run, more than 450 lines:$long"
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
# Break, at the keyboard, and with the output in a file (then the signal comes to basic, which
# passes it on): in a loop, there again after CONT, in one that looks for keys, in INPUT, under ON ERROR, in LIST, at the prompt
typed() {
    local e=$'\x1b'; printf '%s' "basic$1
$(p 9)10 on error goto 100
~20 goto 20
~100 print \"no\"
~run
$(p 9)$e$(p 9)print 1+1
~cont
$(p 9)$e$(p 9)20 a\$=inkey\$:goto 20
~run
$(p 9)$e$(p 9)20 input b
~run
$(p 9)$e$(p 9)20 sleep 99
~run
$(p 9)$e$(p 9)20 play \"t32l1cdefgab\"
~run
$(p 9)$e$(p 9)frob$e$(p 9)20 print \"fine\"
~run
$(p 9)system
~y"
}
session() { # NUMBER TEST ...
    local d="$W/s$1"; shift; rm -rf "$d"; mkdir -p "$d/f" "$d/c"; cp ../c/build/$N/crun ../c/build/$N/crunlib build/$N/brun build/$N/brunlib "$d/c/"; cp build/basiccmd "$d/c/basic"; cp build/$N/basic.pc "$d/c/basic1"
    for n in "$@"; do [ -f "$n" ] || [ "$1" = keys ] && continue; cp "$W/f/$n.bas" "$d/f/"; i=$(ls tests/s*/"$n".in "$EXTRA/$n.in" 2>/dev/null | head -1)
        printf 'new\n1 print "==%s"\nrun\nnew\ny\nload %s\nrun\n' "$n" "$n" >> "$d/script"; [ -n "$i" ] && cat "$i" >> "$d/script"; done
    printf "new\nsystem\n" >> "$d/script"; [ -f "$1" ] && { cp "$1" "$d/script"; cp tests/prompt/disk/*.bas "$d/f/"; }
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS; os9 copy -l script d.dsk,script
        for f in c/*; do os9 copy $f d.dsk,CMDS/${f#c/}; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/${f#c/}; done; for f in f/*; do [ ! -f $f ] || os9 copy -l $f d.dsk,${f#f/}; done' || return
    cp -c "$(get VHDImage)" "$d/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$d/hd.vhd"; cp "$(get 'Disk#0')" "$d/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$d/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$d/boot.dsk|" -e "s|^RamSize=.*|RamSize=${RAM:-2}|" "$INI" > "$d/run.ini"
    [ "$CPU" = 9 ] && { cp "$NOS9" "$d/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$d/run.ini"; }
    [ -n "$KEEP" ] && cp "$d/d.dsk" "$d/d0.dsk"      # (as it was, to run it again)
    keys="basic <script >out >>out.e"; last=/dd/cmds/mfree; WAIT=600; [ "$1" = keys ] && WAIT=60; [ "$1" = keys ] && keys=$(typed "$2") && last=
    VCC_INI="$d/run.ini" VCC_DISK1="$d/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$d/screen" timeout 170 "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-130000}" "DOS
$(p 60)${CPU:+
$(p 20)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)/dd/cmds/merge /dd/sys/stdfonts
$(p 4)/dd/cmds/mfree
$(p 4)$keys
$(p ${WAIT:-60})$last
$(p ${WAIT:-60})echo all done >done.x
" > "$d/log" 2>&1; rm -f "$d/hd.vhd"
    podman run --rm --user 0:0 -v "$d":/w localhost/cmoc:latest sh -c 'cd /w; for f in out out.e done.x; do os9 copy -l d.dsk,$f $f; done' > /dev/null 2>&1
}
# (WAIT: what is typed while a program shows its picture is lost, so these two come late)
# (a program that looks for keys eats the script: that one is last, in a session of its own)
case " $run " in *" screen "*) alone=screen; run="${run/ screen/}";; esac
all="$*"; set -- $run; JOBS=${JOBS:-8}; [ $# -lt "$JOBS" ] && JOBS=$#
[ $JOBS = 0 ] || for j in $(seq "$JOBS"); do
    mine=; k=0; for n in "$@"; do k=$((k+1)); [ $((k % JOBS + 1)) = "$j" ] && mine="$mine $n"; done; session "$j" $mine &
done
[ -n "$alone" ] && { JOBS=$((JOBS+1)); session $JOBS screen & }; run="$run $alone"
for n in $typed; do session "p$n" "tests/prompt/$n.txt" & done
case " $all " in "  "|*" keys "*) keyb='k kf'; session k keys & session kf keys ' >out' &;; esac; wait
good=0; bad=0; fail() { echo "FAIL  $1"; bad=$((bad+1)); }
for j in $([ $JOBS = 0 ] || seq "$JOBS") $(for n in $typed; do echo "p$n"; done) $keyb; do d=$W/s$j; [ -f "$d/done.x" ] || fail "session $j did not finish"; case $j in k*) continue;; esac; [ -s "$d/out.e" ] && fail "session $j: $(head -1 "$d/out.e")"
    [ "$(sed '/^ *$/d' "$d/screen" | grep -i total | sort -u | wc -l)" -eq 1 ] || fail "session $j: the memory that is free changed"; done
for n in $typed; do tr '\r' '\n' < "$W/sp$n/out" > "$W/x/$n.got" 2> /dev/null
    if cmp -s "$W/x/$n.got" "tests/prompt/$n.exp"; then good=$((good+1)); else fail "$n"; [ -n "$V" ] && diff -a "tests/prompt/$n.exp" "$W/x/$n.got" | head -"$V"; fi; done
if [ -n "$keyb" ]; then
    got=$(sed -n 's/ *$//; s/^Break in line \(.*\)/\1/p; /^fine/p' "$W/sk/screen" | tr '\n' ' ')
    case "$got" in *"20 20 fine ") good=$((good+1));; *) fail "Break: $got";; esac      # (what is still on the screen)
    got=$(tr '\r' '\n' < "$W/skf/out" | sed -n 's/.*Break in line \(.*\)/\1/p; /^fine/p' | tr '\n' ' ')
    if [ "$got" = "20 20 20 20 20 20 fine " ]; then good=$((good+1)); else fail "Break with a file: $got"; fi; fi
cat "$W"/s[0-9]*/out 2>/dev/null > "$W/all"
compare() { python3 - "$W" "$@" <<'P'
import re, subprocess, sys
W, names = sys.argv[1], sys.argv[2:]; t = open(W + "/all", "rb").read().decode("latin1"); bad = 0
parts = {m[1]: m[2] for m in re.finditer(r"(?ms)^==(\S+)\n(.*?)(?=^==|^BASIC for NitrOS-9$|\Z)", t)}; vals = []
for n in names:
    g = parts.get(n, ""); m = re.match(r"OK\n(?:The program is not saved\. Go on \(y/n\)\? )?OK\n(?:\.+\n)?OK\n(?:\.+\n)?(.*?)(?:OK\n(?!OK\n)[^\n]+\n)*OK\n(?:OK\n)?(?:The program is.*)?\Z", g, re.S)
    got = m[1] if m else g; e = open(f"{W}/x/{n}", encoding="latin1", newline="").read()
    open(f"{W}/x/{n}.got", "w", encoding="latin1", newline="").write(got)
    if got != e: print(n)
P
}
bad1=$([ -n "$(echo $run)" ] && compare $run)
for n in $run; do
    v=$(ls tests/s*/"$n".val "$EXTRA/$n.val" 2>/dev/null | head -1)
    if [ -n "$v" ]; then if python3 tests/sng.py check "$v" "$W/x/$n.got" > /dev/null; then good=$((good+1)); else fail "$n: values"; fi; continue; fi
    case " $(echo $bad1) " in *" $n "*) fail "$n"; [ -n "$V" ] && diff -a "$W/x/$n" "$W/x/$n.got" | head -"$V";; *) good=$((good+1));; esac
done
echo "$good passed, $bad failed"; [ $bad = 0 ]

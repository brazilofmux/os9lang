#!/bin/bash
# NIST's tests for COBOL-85 on the (emulated) CoCo: those of a module, as GnuCOBOL's sources have them (their tests/cobol85, after
# "make"), and how many tests in each report were good, next to GnuCOBOL's own count. After build.sh.
#   CCVS85=folder tools/nist.sh SQ [NAME ...]      KEEP=folder keeps the reports
# So many programs run at a time in each of AT sessions. CPU=9: on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1; C=../c; M=${1:-SQ}; shift; D=${CCVS85:-$HOME/gnucobol-svn/tests/cobol85}; N=; [ "$CPU" = 9 ] && N=9
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W"; W=$(cd "$W" && pwd)
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
run=
for f in "$D/$M"/*.CBL "$D/$M"/*.SUB; do    # .SUB: goes on with the files of the one before
    [ -f "$f" ] || continue; n=$(basename "${f%.*}"); [ $# -gt 0 ] && { case " $* " in *" $n "*) ;; *) continue;; esac; }
    w=; q=; [ -d "$D/$M/lib" ] && { more="$f"; while [ -n "$more" ]; do        # IC: what it CALLs is in other files, and what these CALL
        l=; for g in $(cat $more | cut -c7-72 | grep -v '^\*' | grep -o "$M[0-9][0-9][0-9][AM]" | sort -u); do h=$D/$M/lib/$g.CBL; [ -f "$h" ] || continue; case "$w " in *"/$g.CBL "*) continue;; esac; w="$w -with=$h"; q="$q $W/$g.o"; l="$l $h"
            build/cob1 -fixed "-I$D/copy" -called "$h" "$W/$g.p" && $C/build/c2n ${N:+-9} "$W/$g.p" "$W/$g.o"; done; more=$l; done; }
    if build/cob1 -fixed "-I$D/copy" $w "$f" "$W/$n.p" > "$W/$n.msg" 2>&1 && $C/build/c2n ${N:+-9} "$W/$n.p" "$W/$n.o" >> "$W/$n.msg" 2>&1 && $C/build/c3 "$W/$n.o" $q build/coblib$N "$W/$n" >> "$W/$n.msg" 2>&1
    then run="$run $n"; else echo "$n does not compile: $(head -1 "$W/$n.msg" | sed 's|^[^ ]*/||')"; fi
done
run=$(echo $run | tr ' ' '\n' | sort)
follows() { [ -f "$D/$M/$1.SUB" ]; }
session() {     # number, programs
    local k=$1 w="$W/s$1"; shift; rm -rf "$w"; mkdir -p "$w/o" "$w/r"; local all="$*"
    for n in $*; do cp "$W/$n" "$w/o/"; [ -f "$D/$M/$n.DAT" ] && tr '\n' '\r' < "$D/$M/$n.DAT" > "$w/o/$n.in"; done;     # (.DAT: what it reads by ACCEPT)
    cp $C/build/${N:+9/}crun $C/build/${N:+9/}crunlib "$w/"
    : > "$w/none"; { echo -x; src=; for n in $*; do i=none; [ -f "$w/o/$n.in" ] && i=$n.in; echo "crun $n +1 <$i >$n.x >>$n.e"; echo "/dd/cmds/rename REPORT $n.r"; echo "/dd/cmds/del $n"; src="$src $D/$M/$n.[CS][BU][LB]"; shift
            [ $# -gt 0 ] && follows $1 && continue
            for j in $(grep -ho "XXXXX[0-9][0-9][0-9]" $src | sort -u); do
                echo "/dd/cmds/del $j"; [ $M = IX -o $M = RL ] && for e in .dbf .ndx 1.ndx 2.ndx 3.ndx; do echo "/dd/cmds/del $j$e"; done; done; src=; done; echo "echo all done >done.x"; } > "$w/go"
    podman run --rm --user 0:0 -v "$w":/w localhost/cmoc:latest sh -c 'cd /w; os9 format -e -t80 -ds -dd -q d1.dsk >/dev/null; os9 makdir d1.dsk,CMDS; for f in crun crunlib; do os9 copy $f d1.dsk,CMDS/$f
        os9 attr -q -e -r -w -pe -pr d1.dsk,CMDS/$f; done; os9 copy -l go d1.dsk,go; os9 copy none d1.dsk,none; os9 copy o/* d1.dsk, ' || return
    cp -c "$(get VHDImage)" "$w/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$w/hd.vhd"; cp "$(get 'Disk#0')" "$w/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$w/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$w/boot.dsk|" "$INI" > "$w/run.ini"
    [ -n "$N" ] && { cp "$NOS9" "$w/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$w/run.ini"; }
    VCC_INI="$w/run.ini" VCC_DISK1="$w/d1.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$w/screen" timeout ${WAIT:-300} "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-90000}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >>go.e
" > "$w/log" 2>&1; rm -f "$w/hd.vhd"
    podman run --rm --user 0:0 -v "$w":/w localhost/cmoc:latest sh -c 'cd /w; for n in $0; do for e in r x e; do os9 copy -l d1.dsk,$n.$e r/$n.$e; done; done 2>/dev/null; os9 copy -l d1.dsk,done.x r/ 2>/dev/null; os9 copy -l d1.dsk,go.e go.e' "$all"
    [ -f "$w/r/done.x" ] || echo "session $k did not finish"
}
set -- $run; k=0; [ $M = IX -o $M = RL -o $M = ST ] && AT=${AT:-4}; AT=${AT:-8}       # (their files are large)
while [ $# -gt 0 ]; do                  # those that belong together stay together
    k=$((k+1)); l=; c=0; while [ $# -gt 0 ] && { [ $c -lt $AT ] || follows $1; }; do l="$l $1"; c=$((c+1)); shift; done
    session $k $l &
done; wait
for n in $run; do
    r=$(echo "$W"/s*/r/$n.r); [ -f "$r" ] || { echo "$n left no report: $(cat "$W"/s*/r/$n.e 2>/dev/null | head -2)"; continue; }
    LC_ALL=C tr -d '\000' < "$r" | LC_ALL=C awk -v n=$n -v e="$(grep "^$n\.[CS]" "$D/$M.txt" "$D/$M/$M.txt" 2>/dev/null | head -1 | sed 's/^[^ ]* *//')" '
        /^ *[0-9]+ *OF *[0-9]+ *TESTS WERE/ { p += $1; t += $3 } /^ *[0-9NO]+ *TEST\(S\) FAILED/ { if ($1 != "NO") f += $1 } /^ *[0-9NO]+ *TEST\(S\) DELETED/ { if ($1 != "NO") d += $1 }
        /^ *[0-9NO]+ *TEST\(S\) REQUIRE/ { if ($1 != "NO") i += $1 }
        END { split(e, g); printf "%s %d of %d, failed %d, deleted %d, to look at %d%s\n", n, p, t, f, d, i, (g[1]==t && g[2]==p && g[3]==f && g[4]==d) ? "" : "   GnuCOBOL: " e }'
done | tee "$W/result"
awk '{ p += $2; t += $4; f += $6; d += $8; i += $12 } END { print p " of " t " good, " f+0 " failed, " d+0 " deleted, " i+0 " to look at" }' <(tr -d ',' < "$W/result" | grep " of ")

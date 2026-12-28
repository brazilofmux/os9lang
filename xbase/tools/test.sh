#!/bin/bash
# tools/test.sh [NAME ...]: the programs in tests/, on this computer and under NitrOS-9 in VCC, headless, each in an emulator of its own, 8 at
# once. NAME.prg is run, NAME.inp is typed at the prompt; NAME.exp is what must come out. MAC=1: only here. RANDOM_FROM=n: 8 random programs
# as well, from number n; the CoCo must print what this computer does (tools/oracle.sh compares that with Harbour); PROGRAMS_FROM=n: 8 with nested
# statements and calls; TABLES_FROM=n: 8 with tables, whose files are compared, too;
# INDEXES_FROM=n: 8 with indexes, relations, SORT ... NAME.d: a folder with files for the program. FRAMES: how long a session may be
# ENG=9: what a 6809 gets; CPU=9: on a 6809, too, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1; export HERE=$PWD
W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; export W MallocNanoZone=0
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"; [ "$CPU" = 9 ] && ENG=9; export VCC INI CPU NOS9 FRAMES=${FRAMES:-$([ "$CPU" = 9 ] && echo 30000 || echo 12000)}
[ -f build/xbase ] && [ -f build/xbase.pc ] || { echo "build it first"; exit 1; }
if [ $# = 0 ]; then set -- $(cd tests; ls *.prg *.inp | sed 's/\..*//' | grep -v share); [ -z "$MAC" ] && grep -q "^RamSize=1" "$INI" || set -- "$@" share; fi       # (share: two at once need more than 512K)
for n in "$@"; do mkdir "$W/$n"; for f in tests/$n.*; do [ -d "$f" ] && cp "$f"/* "$W/$n/" || cp "$f" "$W/$n/"; done; done
[ -n "$RANDOM_FROM" ] && for i in $(seq 8); do n=random$i; mkdir "$W/$n"; python3 tools/randomexpr.py $((RANDOM_FROM+i-1)) 100 > "$W/$n/$n.prg"; (cd "$W/$n"; "$OLDPWD/build/xbase" $n > $n.exp 2>&1); set -- "$@" $n; done
[ -n "$PROGRAMS_FROM" ] && for i in $(seq 8); do n=prog$i; mkdir "$W/$n"; python3 tools/randomprog.py $((PROGRAMS_FROM+i-1)) ${LINES1:-40} > "$W/$n/$n.prg"; set -- "$@" $n; done
[ -n "$TABLES_FROM" ] && for i in $(seq 8); do n=tables$i; mkdir "$W/$n"; python3 tools/randomtable.py $((TABLES_FROM+i-1)) ${LINES1:-60} "$W/$n" > "$W/$n/$n.prg"; set -- "$@" $n; done
[ -n "$INDEXES_FROM" ] && for i in $(seq 8); do n=indexes$i; mkdir "$W/$n"; python3 tools/randomindex.py $((INDEXES_FROM+i-1)) ${LINES1:-30} "$W/$n" > "$W/$n/$n.prg"; set -- "$@" $n; done
mkdir "$W/bin"; printf '#!/bin/sh\np=$1; shift; exec "$W/$p" "$@"\n' > "$W/bin/crun"; chmod +x "$W/bin/crun"; export PATH="$W/bin:$PATH"; cp tests/share2.prg "$W/"     # (RUN crun xbase ...)
cp build/xbase build/${ENG:+9/}xbase.pc ../c/build/${ENG:+9/}crun ../c/build/${ENG:+9/}crunlib "$W/"
one() { n=$1; cd "$W/$n" || exit; mkdir before after; [ $n = share ] && cp ../share2.prg .; ls *.dbf > /dev/null 2>&1 && cp *.dbf before/; ls *.dbt > /dev/null 2>&1 && cp *.dbt before/; ls *.frm > /dev/null 2>&1 && cp *.frm before/; ls *.lbl > /dev/null 2>&1 && cp *.lbl before/
    if [ -f $n.prg ]; then perl -e "alarm 60; exec @ARGV" ../xbase $n > got0 2>&1; else ../xbase < $n.inp > got0 2>&1; fi; day() { sed -i.x -e 's/^\(Date of last update   : \).*/\1today/' -e 's|^\(  *\)[01][0-9]/[0-3][0-9]/[0-9][0-9]$|\1mm/dd/yy|' $1; }; day got0
    [ -f $n.exp ] || cp got0 $n.exp                 # (random ones)
    cmp -s got0 $n.exp || { echo "FAIL  $n here: $(diff got0 $n.exp | head -6)"; exit; }
    ls *.ndx > /dev/null 2>&1 && { python3 "$HERE/tools/indexcheck.py" -q *.ndx || { echo "FAIL  $n: a tree"; exit; }; }
    [ -n "$MAC" ] && { echo "ok $n"; exit; }
    get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
    cp -c "$(get VHDImage)" hd.vhd 2>/dev/null || cp "$(get VHDImage)" hd.vhd; cp "$(get 'Disk#0')" boot.dsk
    sed -e "s|^VHDImage=.*|VHDImage=$W/$1/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/$1/boot.dsk|" "$INI" > run.ini
    [ "$CPU" = 9 ] && { cp "$NOS9" boot.dsk; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' run.ini; }
    [ -f $n.prg ] && { cp $n.prg t.prg; c="crun xbase $n >x"; }; [ -f $n.inp ] && { cp $n.inp t.prg; c="crun xbase <t.prg >x"; }
    x=chd; grep -q '^rename' t.prg && x="load rename
$(p 10)chd"                                     # (the C library uses that command)
    printf '%s\n' "$c" "echo done >y" > go
    podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w/$0; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS
        for f in crun crunlib; do os9 copy ../$f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; os9 copy ../xbase.pc d.dsk,xbase; os9 copy -l t.prg d.dsk,t.prg; for f in *.prg; do [ $f = t.prg ] || os9 copy -l $f d.dsk,$f; done; os9 copy -l go d.dsk,go; for f in before/*; do [ -f "$f" ] && os9 copy $f d.dsk,${f#*/}; done; true' $1
    VCC_INI=run.ini VCC_DISK1=d.dsk VCC_FRAMESKIP=100 VCC_SHOT_TEXT=screen timeout 100 "$VCC/build/vcc-headless" ~/roms/coco3.rom "$FRAMES" "DOS
$(p 60)${CPU:+$(date +%Y/%m/%d) 12:00:00
$(p 5)}$x /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go
" > log 2>&1; rm -f hd.vhd
    podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w/$0; os9 copy -l d.dsk,x got; os9 copy d.dsk,y y; for f in *.dbf *.ndx *.dbt; do [ -f $f ] && os9 copy d.dsk,$f after/$f; done' $1 > /dev/null 2>&1; [ -f got ] && day got
    if [ ! -f y ]; then echo "FAIL  $n did not finish: $(sed '/^ *$/d' screen | tail -5)"; elif cmp -s got $n.exp; then
        for f in *.dbt; do [ ! -f $f ] || cmp -s $f after/$f || { echo "FAIL  $n: $f"; return; }; done
        for f in *.dbf; do [ -f $f ] && { cmp $f after/$f 2>&1 | grep -q EOF || [ "$(cmp -l $f after/$f 2>&1 | awk '$1 < 2 || $1 > 4' | wc -l)" -gt 0 ]; } && { echo "FAIL  $n: $f"; return; }; done
        for f in *.ndx; do [ -f $f ] && ! cmp -s $f after/$f && { echo "FAIL  $n: $f"; return; }; done
        echo "ok $n"; else echo "FAIL  $n: $(diff got $n.exp | head -${V:-6})"; fi; }
export -f one
printf '%s\n' "$@" | xargs -P 8 -I{} bash -c 'one {}' > "$W/all"
grep -v "^ok" "$W/all"; echo "$(grep -c '^ok' "$W/all") of $# passed"; ! grep -qv "^ok" "$W/all"

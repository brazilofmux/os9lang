#!/bin/bash
# The command c89 on the (emulated) CoCo: compiles, links, leaves nothing behind, stops at an error, and
# with "self" (and one of these names) compiles itself: c1, c2, c2n, c3 and cc0 must be what tools/build.sh made of them here.
# CPU=9: all that on a 6809, booted from the disk NOS9
cd "$(dirname "$0")/.." || exit 1
if [ "$1" = self ] && [ -z "$2" ]; then     # each at the same time
    bad=0; j=; for p in cc0 c3 c2 c2n c1; do tools/cctest.sh self $p & j="$j $!"; done; for k in $j; do wait $k || bad=1; done; exit $bad; fi
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; [ -n "$KEEP" ] && W=$KEEP && trap - EXIT; mkdir -p "$W"
VCC="${VCC:-$HOME/vcc}"; INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"
N=; [ "$CPU" = 9 ] && N=9; cp build/$N/{crun,crunlib} build/c89 "$W/"; cp build/clib$N "$W/clib"; cp include/*.h tests/queens.c tests/lib_str.c tests/cknull.c "$W/"; p=$2; [ "$p" = c2n ] && p=c2
cp src/ops.h src/*.pages build/codes.h "$W/"; [ "$1" = self ] && cp src/$p.c src/native.c "$W/"        # (the disk is nearly full)
echo twice > "$W/names"
for p in c1 c2 c2n c3 cc0; do cp build/$N/$p.pc "$W/$p"; done
cp tests/pre.c "$W/"; cp tests/pre.d/* "$W/" 2>/dev/null
printf '#include <stdio.h>\nint twice(int);\nint main(void) { printf("%%d\\n", twice(N)); return 0; }\n' > "$W/a.c"; echo 'int twice(int n) { return n * 2; }' > "$W/b.c"
printf 'int main(void)\n{ return 1 +; }\n' > "$W/bad.c"; echo 'int none(void); int main(void) { return none(); }' > "$W/bad2.c"
long() {        # a function of $1 lines, 18 instructions each: c89 needs a second attempt for it, with more memory
    printf '#include <stdio.h>\nstatic short a, b, c;\nstatic void f(int k)\n{\n'
    for ((i = 0; i < $1; i++)); do echo "    if (a > $i) b += k; else c -= $((i % 7)); a = (a + b) & 255;"; done
    printf '}\nint main(void) { a = 1; b = 2; c = 3; f(1); f(-2); f(3); printf("%%d %%d %%d\\n", a, b, c); return 0; }\n'; }
long 140 > "$W/long.c"; long 260 > "$W/toolong.c"; clang -w -o "$W/h_long" "$W/long.c" && HLONG=$("$W/h_long"); rm -f "$W/h_long"
if [ "$1" = self ]; then case $2 in cc0) L="-n ${N:+-DM6809 }cc0.c|-o xcc0";; c2n) L="-n -p c2n.pages -DNATIVE c2.c|-o xc2n";; *) L="-n -p $2.pages $2.c|-o x$2";; esac
else L="queens.c|;-DN=21 a.c b.c|;-c b.c|;-DN=4 a.c b.o|-o ab4;-n -DN=5 a.c b.c|-o na;-f names -DN=6 a.c b.c|-o fa;-n queens.c|-o nq;-g cknull.c|-o ck;-g -n cknull.c|-o nck;lib_str.c|;long.c|;-n long.c|-o nlong;toolong.c|;bad.c|;bad2.c|;nothere.c|;|"; fi
{ IFS=';'; for c in $L; do c="c89 ${c%|*} ${c#*|}"; echo "echo ==$c"; echo "$c"; done
  if [ "$1" != self ]; then for c in queens a ab4 na fa nq lib_str long nlong ck nck; do echo "echo ==$c"; echo "crun $c"; done; fi; echo "echo ==dir"; echo "/dd/cmds/dir"; } | sed 's/ *$//' > "$W/go"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS; os9 makdir d.dsk,CC
    for f in crun crunlib c89 cc0 c1 c2 c2n c3; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done; os9 copy clib d.dsk,CC/clib
    for f in *.h; do os9 copy -l $f d.dsk,CC/$f; done; for f in go names *.pages *.c; do os9 copy -l $f d.dsk,$f; done' || exit 1
get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
cp -c "$(get VHDImage)" "$W/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$W/hd.vhd"; cp "$(get 'Disk#0')" "$W/boot.dsk"
sed -e "s|^VHDImage=.*|VHDImage=$W/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$W/boot.dsk|" "$INI" > "$W/run.ini"
[ "$CPU" = 9 ] && { cp "$NOS9" "$W/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$W/run.ini"; }
VCC_INI="$W/run.ini" VCC_DISK1="$W/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$W/screen" timeout ${WAIT:-200} \
    "$VCC/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-90000}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >out >>out.e
" > "$W/log" 2>&1; rm -f "$W/hd.vhd"
podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest sh -c 'cd /w; os9 copy -r -l d.dsk,out out; os9 copy -r -l d.dsk,out.e out.e; for f in xcc0 xc1 xc2 xc2n xc3; do os9 copy -r d.dsk,$f $f 2>/dev/null; done; true'
part() { sed -n "/^==$1\$/,/^==/p" "$W/out" | grep -v '^=='; }; bad=0
check() { if [ "$2" = "$3" ]; then echo "PASS  $1"; else echo "FAIL  $1: $3"; bad=1; fi; }
if [ "$1" = self ]; then cmp "$W/x$2" build/$N/$2.pc && echo "PASS  $2 makes itself" || bad=1; cat "$W/out.e" | tr '\r' '\n' | grep -v "^ *$" | head -5; exit $bad; fi
err() { tr '\r' '\n' < "$W/out.e" | grep -a -c -- "$1"; }
check "c89 queens.c says nothing" "" "$(part 'c89 queens.c')"
check "queens runs" "$(cat tests/queens.exp)" "$(part queens)"
check "two files, and -D" "42" "$(part a)"
check "a.c and b.o, and -o" "8" "$(part ab4)"
check "native code" "10" "$(part na)"
check "native code of what a list names" "12" "$(part fa)"
check "native queens" "$(cat tests/queens.exp)" "$(part nq)"
check "the library" "$(cat tests/lib_str.exp)" "$(part lib_str)"
check "a long function" "$HLONG" "$(part long)"
check "native code of it" "$HLONG" "$(part nlong)"
check "one that is too long" 1 "$(err "this function is too long")"
check "an error" 1 "$(err "c1: line 2")"
check "a function that is not there" 1 "$(err "c3: not defined: none")"
check "a file that is not there" 1 "$(err "cannot open nothere.c")"
check "a null pointer, twice" 2 "$(err "crun: cknull.c line 4: null or wild")"
check "usage" 1 "$(err Usage)"
check "the files" "$(cd "$W"; echo CC CMDS a ab4 ck fa go lib_str long na names nck nlong nq out out.e queens *.pages *.c | tr ' ' '\n' | LC_ALL=C sort | tr '\n' ' ')" "$(part dir | grep -v Directory | tr -s ' \n' '\n\n' | grep . | LC_ALL=C sort | tr '\n' ' ')"
exit $bad

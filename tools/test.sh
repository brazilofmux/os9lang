#!/bin/sh
# All tests, side by side: the Forth 2012 suite's sets that we should pass
# (FORTH2012_DIR has its src folder; it is not kept here) and our own.
# CPU=9 or ENG=9: as for run.sh.
cd "$(dirname "$0")/.." || exit 1
D="${FORTH2012_DIR:-$HOME/refs/forth/forth2012-test-suite/src}"
W="${KEEP:-$(mktemp -d)}"; [ -n "$KEEP" ] || trap 'rm -rf "$W"' EXIT
[ -f build/9/forth63 ] || tools/build.sh >/dev/null || exit 1
# set NAME LASTLINE FILES...: each file is included; no error and the last line
set_() {
    n=$1; last=$2; shift 2; list=
    { echo "INCLUDE core.f"; echo "$PRE"; for f in "$@"; do echo "INCLUDE $f"
        [ $f = core.fr ] && echo "A line for its ACCEPT to read"; done; echo BYE; } > "$W/t_$n.f"
    for f in "$@"; do list="$list $D/$f"; done
    tools/run.sh 60000 "$W/t_$n.f" forth/core.f $MORE $list > "$W/$n.out" 2>&1
    if grep -aq "$last" "$W/$n.out" && ! grep -aqE "INCORRECT|WRONG NUM|\? error|[1-9][0-9]* tests failed" "$W/$n.out"
    then echo "PASS  $n"; else echo "FAIL  $n"; grep -aE "INCORRECT|WRONG NUM|\? error|run:" "$W/$n.out" | head -5; fi
}
saved() {
    p='~~~~~~~~~~'
    IDENT="f63 roman" SHOW=1 AFTER="$p$p${p}f63 <saved.f >out2
$p${p}roman 1999 2026 444
${p}roman 12 bad
$p" tools/run.sh 20000 forth/tests/saving.f forth/core.f forth/save.f forth/tests/saved.f > "$W/saved.out" 2>&1
    bad=
    for want in '? error 218' 'still here4' '343  ok' '1999 = MCMXCIX' '444 = CDXLIV' 'numbers, please'; do
        grep -aqF "$want" "$W/saved.out" || bad="$bad [$want]"; done
    [ "$(grep -c '(Good)' "$W/saved.out")" = 2 ] || bad="$bad [module CRCs]"
    [ -z "$bad" ] && echo "PASS  saved programs" || echo "FAIL  saved programs, missing:$bad"
}
overlays() {
    tools/run.sh 20000 forth/tests/overlays.f forth/core.f forth/overlay.f "$D/tester.fr" > "$W/overlays.out" 2>&1
    if grep -aq 'Errors: 0 overlay tests done' "$W/overlays.out" &&
        [ "$(grep -ac 'HELP1 ? error -13\|? error -8' "$W/overlays.out")" = 3 ]
    then echo "PASS  overlays"; else echo "FAIL  overlays"; grep -aE "INCORRECT|WRONG NUM|\? error" "$W/overlays.out" | head -5; fi
}
saved_overlays() {
    IDENT="f64 evenodd" SHOW=1 AFTER='~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~evenodd 4 7 20
~~~~~~evenodd 5
~~~~~~f64
~~~~8 TELL #CALLS .
~~BYE
~~~~/dd/cmds/del -x evenodd.ovl
~~~~evenodd 3
~~~~~~' tools/run.sh 24000 forth/tests/ovsaving.f forth/core.f forth/save.f forth/overlay.f forth/ovsave.f > "$W/ovsaving.out" 2>&1
    bad=
    for want in '4 is -1 7 is 0 7  ok' '4 is -1 7 is 0 20 is -1 calls 18' '5 is 0 calls 3' '8 is -1 5  ok' \
        'its .ovl file is not in the execution'; do
        grep -aqF "$want" "$W/ovsaving.out" || bad="$bad [$want]"; done
    [ "$(grep -c '(Good)' "$W/ovsaving.out")" = 2 ] || bad="$bad [module CRCs]"
    [ -z "$bad" ] && echo "PASS  saved overlays" || echo "FAIL  saved overlays, missing:$bad"
}
# A program that leaves no room for its overlays' window: not saved, twice
toobig() {
    printf 'INCLUDE core.f\nINCLUDE save.f\nINCLUDE overlay.f\nINCLUDE ovsave.f\nOVERLAY O\n: W 7 . ;\nPUBLIC W\nEND-OVERLAY\nSAVE small\nCREATE BIG 8000 ALLOT\nSAVE big\nSAVE big\nBYE\n' > "$W/t_big.f"
    FORTH_ARGS="#32k" AFTER='~~~~~~~~~~~~~~~~~~~~small <w.f >out2
~~~~~~' tools/run.sh 14000 "$W/t_big.f" forth/core.f forth/save.f forth/overlay.f forth/ovsave.f forth/tests/w.f > "$W/toobig.out" 2>&1
    [ "$(grep -ac 'too big: no room' "$W/toobig.out")" = 2 ] && grep -aq '^7  ok' "$W/toobig.out" && ! grep -aq '? error' "$W/toobig.out" &&
        echo "PASS  too big to save" || { echo "FAIL  too big to save"; grep -a 'error\|big' "$W/toobig.out" | head -5; }
}
# TURNKEY keeps all that is needed, at even and odd addresses, and not the rest
keeping() {
    sed "s/PADDING 0/PADDING $1/" forth/tests/keep.f > "$W/keep$1.f"
    IDENT="keep tiny" AFTER='~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~keep >out2
~~~~~~' tools/run.sh 14000 "$W/keep$1.f" forth/core.f forth/save.f forth/tests/keeping.f > "$W/keep$1.out" 2>&1
    one=$(grep -a '^one two' "$W/keep$1.out" | tr -cd '\n -~' | sed 's/ *ok *$//; s/ *$//' | sort -u)
    size=$(sed -n 's/^Module size.*#//p' "$W/keep$1.out" | tail -1)
    [ "$(grep -ac '^one two' "$W/keep$1.out")" = 2 ] && [ "$(echo "$one" | grep -c 'three 5 four 5 five a six bcd seven ef first eight second nine ten none eleven 0 1 twelve thirteen fourteen other fifteen 64 q"')" = 1 ] &&
        [ "$(echo "$one" | wc -l)" -eq 1 ] && grep -aq '^0 = all' "$W/keep$1.out" && [ "$size" -lt 7000 ] && echo "PASS  TURNKEY keeps, $1" || { echo "FAIL  TURNKEY keeps, $1: size $size"; echo "$one"; }
}
# Typed at the terminal, with the Break key; it needs a vcc-headless that has one
breakkey() {
    esc=$(printf '\033'); echo BYE > "$W/bye.f"
    SHOW=1 AFTER="~~~~forth63
~~INCLUDE core.f
~~~~~~~~~: SPIN BEGIN AGAIN ;
~: SPUN 0 BEGIN 1+ DUP 0= UNTIL 30000 0 DO 30000 0 DO LOOP LOOP ;
~1 2 SPIN
~~~$esc~~3 4 + .
~SPUN
~~~~$esc~~5 .
~$esc~~6 .
~BYE
~~~" tools/run.sh 14000 "$W/bye.f" forth/core.f > "$W/break.out" 2>&1
    if [ "$(grep -c '^Break$' "$W/break.out")" = 3 ] && grep -q '^7  ok' "$W/break.out" &&
        grep -q '^5  ok' "$W/break.out" && grep -q '^6  ok' "$W/break.out"; then echo "PASS  Break key"
    elif ! grep -q "'.x1b'" "${VCC:-$HOME/vcc}/headless/stubs.cpp"; then echo "SKIP  Break key: this vcc-headless has none"
    else echo "FAIL  Break key"; fi
}
blocks() {
    tools/run.sh 14000 forth/tests/blocks.f forth/core.f forth/block.f > "$W/blocks.out" 2>&1
    bad=
    for want in '^2 4  ok' '^in one in two compiling22 back in one15  ok' 'three ? error -10' '^4 3  ok' \
        '^? error -35' 'nofile? error -33'; do grep -aq "$want" "$W/blocks.out" || bad="$bad [$want]"; done
    [ -z "$bad" ] && echo "PASS  blocks" || echo "FAIL  blocks, missing:$bad"
}
# The editor, with the arrow keys: this needs a vcc-headless that has them
editor() {
    grep -q "0x1c" "${VCC:-$HOME/vcc}/headless/stubs.cpp" || { echo "SKIP  editor: this vcc-headless has no arrow keys"; return; }
    k() { printf "\\$1"; }
    U=$(k 014) D=$(k 013) L=$(k 010) BS=$(k 030) CUT=$(k 034) OPEN=$(k 032) NEXT=$(k 022) LAST=$(k 023)
    SHOW=1 AFTER="~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~fe
~~~1 EDIT
~~: SQ DUP * ;
: CUBE DUP SQQ$BS * ;
SECOND LINE
9 CUBE .$U$CUT$D$D$OPEN$D: LAST ;$L$L$L$L${L}XY$NEXT~BLOCK TWO$LAST~$(k 033)~~1 LOAD
~BYE
~~" KEEPDISK="$W/ed.dsk" tools/run.sh 16000 forth/tests/editing.f forth/core.f forth/save.f forth/overlay.f \
        forth/ovsave.f forth/block.f forth/edit.f > "$W/editor.out" 2>&1
    bad=; grep -aq '^729  ok' "$W/editor.out" || bad=" [729]"
    podman run --rm --user 0:0 -v "$W":/w localhost/cmoc:latest os9 copy /w/ed.dsk,blocks /w/edited 2>/dev/null
    tools/blocks.py unpack "$W/edited" "$W/edited.txt"
    printf '\n\f\n: sq dup * ;\n: cube dup sq * ;\n9 cube .\n\n\n: lxyast ;\n\f\nblock two\n' |
        cmp -s - "$W/edited.txt" || bad="$bad [the text]"
    tools/blocks.py pack "$W/edited.txt" "$W/again" && cmp -s "$W/edited" "$W/again" || bad="$bad [blocks.py]"
    [ -z "$bad" ] && echo "PASS  editor" || echo "FAIL  editor, missing:$bad"
}
# Arithmetic and copying, half of it at random: what the Mac works out
arith() {
    python3 tools/arith.py "$W/arith.f" "$W/arith.exp"
    printf 'INCLUDE core.f\nINCLUDE arith.f\nBYE\n' > "$W/t_arith.f"
    tools/run.sh 30000 "$W/t_arith.f" forth/core.f "$W/arith.f" > "$W/arith.out" 2>&1
    grep -a '^= ' "$W/arith.out" | sed 's/ *$//' > "$W/arith.got"
    cmp -s "$W/arith.exp" "$W/arith.got" && echo "PASS  arithmetic" || { echo "FAIL  arithmetic"; diff "$W/arith.exp" "$W/arith.got" | head -5; }
}
files() {
    tools/run.sh 12000 forth/tests/files.f forth/core.f forth/file.f > "$W/files.out" 2>&1
    bad=
    for want in '^12 12  ok' '^100000  ok' '^70003  ok' '^ar ok' '^\[Hell\]\[o\]\[\]\[ther\]\[e\] ok' \
        '^216 0 216  ok' '^218  ok' '^0 216 216  ok' '^Hello! ok' '^201  ok'; do
        grep -aq "$want" "$W/files.out" || bad="$bad [$want]"; done
    [ -z "$bad" ] && echo "PASS  files" || echo "FAIL  files, missing:$bad"
}
{
    files &
    blocks &
    editor &
    saved_overlays &
    toobig &
    keeping 0 &
    keeping 1 &
    keeping 26 &
    keeping 577 &
    breakkey &
    saved &
    arith &
    if [ -d "$D" ]; then
        overlays &
        set_ prelim "0 tests failed" prelimtest.fth &
        set_ core "End of Core word" tester.fr core.fr &
        set_ coreplus "End of additional" tester.fr core.fr errorreport.fth utilities.fth coreplustest.fth &
        set_ coreext "End of Core Ext" tester.fr core.fr errorreport.fth utilities.fth coreexttest.fth &
        set_ exception "End of Exception" tester.fr core.fr errorreport.fth utilities.fth exceptiontest.fth &
        U="tester.fr core.fr errorreport.fth utilities.fth"
        PRE="INCLUDE double.f" MORE=forth/double.f set_ double "End of Double" $U doubletest.fth &
        PRE="INCLUDE string.f" MORE=forth/string.f set_ string "End of String" $U stringtest.fth &
        PRE="INCLUDE file.f" MORE="forth/file.f $D/required-helper1.fth $D/required-helper2.fth" set_ file "End of File" $U coreexttest.fth filetest.fth &
        PRE="INCLUDE block.f
CREATE-BLOCKS blocks" MORE=forth/block.f set_ blockset "End of Block" tester.fr core.fr errorreport.fth utilities.fth blocktest.fth &
    else echo "SKIP  Forth 2012 suite: no $D"; fi
    wait
} | tee "$W/all"
! grep -q FAIL "$W/all"

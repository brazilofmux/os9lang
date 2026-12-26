#!/bin/sh
# All tests, side by side: the Forth 2012 suite's sets that we should pass
# (FORTH2012_DIR has its src folder; it is not kept here) and our own.
cd "$(dirname "$0")/.." || exit 1
D="${FORTH2012_DIR:-$HOME/refs/forth/forth2012-test-suite/src}"
W="${KEEP:-$(mktemp -d)}"; [ -n "$KEEP" ] || trap 'rm -rf "$W"' EXIT
[ -f build/forth63 ] || tools/build.sh >/dev/null || exit 1
# set NAME LASTLINE FILES...: each file is included; no error and the last line
set_() {
    n=$1; last=$2; shift 2; list=
    { echo "INCLUDE core.f"; for f in "$@"; do echo "INCLUDE $f"
        [ $f = core.fr ] && echo "A line for its ACCEPT to read"; done; echo BYE; } > "$W/t_$n.f"
    for f in "$@"; do list="$list $D/$f"; done
    tools/run.sh 60000 "$W/t_$n.f" forth/core.f $list > "$W/$n.out" 2>&1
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
{
    saved_overlays &
    breakkey &
    saved &
    if [ -d "$D" ]; then
        overlays &
        set_ prelim "0 tests failed" prelimtest.fth &
        set_ core "End of Core word" tester.fr core.fr &
        set_ coreplus "End of additional" tester.fr core.fr errorreport.fth utilities.fth coreplustest.fth &
        set_ coreext "End of Core Ext" tester.fr core.fr errorreport.fth utilities.fth coreexttest.fth &
        set_ exception "End of Exception" tester.fr core.fr errorreport.fth utilities.fth exceptiontest.fth &
    else echo "SKIP  Forth 2012 suite: no $D"; fi
    wait
} | tee "$W/all"
! grep -q FAIL "$W/all"

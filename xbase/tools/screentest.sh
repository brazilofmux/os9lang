#!/bin/bash
# tools/screentest.sh [MAKE=1]: the programs of tests/screen/ with the keys of NAME.keys, here: what is on the screen before each key must be NAME.scr
cd "$(dirname "$0")/.." || exit 1; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; bad=0
for p in tests/screen/*.prg; do n=$(basename "$p" .prg); mkdir "$W/$n"; cp tests/screen/* "$W/$n/"
    (cd "$W/$n" && XBASE_KEYS=got perl -e 'alarm 30; exec @ARGV' "$OLDPWD/build/xbase" "$n" < "$n.keys" > out 2>&1)
    [ -n "$MAKE" ] && cp "$W/$n/got" "tests/screen/$n.scr"
    if cmp -s "$W/$n/got" "tests/screen/$n.scr"; then echo "ok $n"; else bad=1; echo "FAIL  $n"; diff "$W/$n/got" "tests/screen/$n.scr" | head -8; head -5 "$W/$n/out"; fi
done; exit $bad

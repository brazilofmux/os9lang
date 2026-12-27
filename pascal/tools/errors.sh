#!/bin/bash
# tools/errors.sh: every run-time error there is, one program for each line of tests/errors/list.txt: crun, in native code
# and in P-code, must say what prun says ("real overflow" is "this number is too large" there, see test.sh). KEEP=folder keeps everything
cd "$(dirname "$0")/.." || exit 1; export LC_ALL=C
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; [ -n "$KEEP" ] && D=$KEEP && trap - EXIT; mkdir -p "$D/p"; k=0; bad=0; same=0
while IFS= read -r l; do k=$((k+1)); printf '%s\n%s\n%s\nend.\n' 'program x(output); var i, j: integer; r: real; a: array[1..5] of integer; b: packed array[1..5] of char; s: 1..9; t: set of 0..99; p: ^integer; f: text; c: (red, green); q: ^integer;' \
    'begin i := 7; j := 0; a[1] := 1; s := 3; t := []; p := nil; r := 0;' "$l" > "$D/p/er$k.pas"; done < tests/errors/list.txt
for h in 0 1; do n=; for i in $(seq 1 $k); do [ $((i % 2)) = $h ] && n="$n er$i"; done
    for r in prun crun crunp; do RUN=$r EXTRA="$D/p" KEEP="$D/$r$h" tools/test.sh $n > "$D/$r$h.out" 2>&1 & done; done; wait
for i in $(seq 1 $k); do h=$((i % 2)); a=$D/prun$h/r/er$i.e; l=$(sed -n "${i}p" tests/errors/list.txt)
    grep -aq "line 3: " "$a" || { echo "FAIL  $l: prun says $(tr '\r' '\n' < "$a" | head -1)"; bad=1; continue; }
    for r in crun crunp; do if cmp -s "$a" "$D/$r$h/r/er$i.e"; then same=$((same+1)); else bad=1; echo "FAIL  $l, $r: $(tr '\r' '\n' < "$D/$r$h/r/er$i.e" | head -1)"; fi; done; done
echo "$same of $((2 * k)) messages the same"; exit $bad

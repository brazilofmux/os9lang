#!/bin/bash
# tools/random.sh FROM TO: random programs (randomp.py; about 20 at a time) on prun, and on crun in native code and in P-code: all
# must write the same, with the same errors. Prints what differs. KEEP=folder keeps everything
cd "$(dirname "$0")/.." || exit 1; export LC_ALL=C
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; [ -n "$KEEP" ] && D=$KEEP && trap - EXIT; mkdir -p "$D/p"; n=; same=0; bad=0; e=0
for i in $(seq "$1" "$2"); do python3 tools/randomp.py "$i" > "$D/p/q$i.pas"
    if build/p7n "$D/p/q$i.pas" "$D/x" > "$D/m" 2>&1; then n="$n q$i"; else echo "q$i: $(tail -1 "$D/m")"; bad=1; fi; done
for r in prun crun crunp; do RUN=$r EXTRA="$D/p" FRAMES=${FRAMES:-90000} KEEP="$D/$r" tools/test.sh $n > "$D/$r.out" 2>&1 & done; wait; rm -f "$D"/*/hd.vhd
for i in $n; do a="$D/prun/r/$i"; [ -f "$a.x" ] && [ -f "$a.s" ] || { echo "$i: nothing from prun"; bad=1; continue; }; [ -s "$a.e" ] && e=$((e+1))
    for r in crun crunp; do b="$D/$r/r/$i"; if cmp -s "$a.x" "$b.x" && cmp -s "$a.e" "$b.e" && cmp -s "$a.s" "$b.s"; then same=$((same+1))
        else bad=1; echo "$i differs, $r: $(grep "^FAIL  $i[: ]" "$D/$r.out" | head -1) (prun: $(head -1 "$a.e"))"; fi; done; done
echo "$same the same, $e programs with a run-time error"; exit $bad

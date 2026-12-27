#!/bin/bash
# tools/sharetest.sh FROM TO [PROCESSES [STEPS]]: random programs that use one table at the same time, on this computer. What they say they did
# must be in the table at the end, the trees and memos must be in order, and nobody may ever see a record that is half changed
cd "$(dirname "$0")/.." || exit 1; export HERE=$PWD M="${3:-3}" N="${4:-60}" MallocNanoZone=0
W=$(mktemp -d) || exit 1; [ -n "$KEEP" ] && { mkdir -p "$KEEP"; W=$KEEP; } || trap 'rm -rf "$W"' EXIT; export W
one() { D=$W/$1; mkdir -p "$D"; cd "$D" || exit; python3 "$HERE/tools/randomshare.py" $1 $M $N . ; X="$HERE/build/xbase"
    $X setup > setup.o 2>&1; for w in $(seq $M); do perl -e 'alarm 100; exec @ARGV' $X w$w > w$w.o 2>&1 & done; wait; $X check > check.o 2>&1
    python3 "$HERE/tools/indexcheck.py" -q *.ndx > trees 2>&1 || { echo "$1 a tree: $(head -3 trees)"; exit; }
    python3 - $1 $M <<'P'
import re, sys
d = [re.findall(r"-?\d+", l) for w in range(1, int(sys.argv[2]) + 1) for l in open(f"w{w}.o") if l.startswith("did")]
t = open("check.o").read(); h = re.search(r"has(.*)", t); s = open("setup.o").read().strip()
if len(d) < int(sys.argv[2]) or not h or s: print(sys.argv[1], "FAIL: one did not finish", s); sys.exit()
d = [list(map(int, x)) for x in d]; h = list(map(int, h[1].split())); w = [sum(x[k] for x in d) for k in (1, 2, 3)]; bad = sum(x[5] for x in d)
ok = w == h[:3] and not bad and not h[3] and t.strip().endswith("done") and len(t.split("\n")) <= 4
print(sys.argv[1], "ok" if ok else "FAIL", "said", w, "has", h, "refused", sum(x[4] for x in d), "bad", bad, "" if ok else t[:300])
P
}
export -f one; seq $1 $2 | xargs -P 6 -I{} bash -c 'one {}'

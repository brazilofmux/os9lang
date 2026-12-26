#!/bin/bash
# pages.sh bc|bcasm|lines|basic PAGES FILE.bas ...: which of its routines share a page, written to
# src/bc.pages, src/asm/bcasm.pages, src/basic/lines.pages or basic.pages. A change of page takes about 2,600 cycles. This counts
# them on the way through the programs given, with a copy that notes each call and return,
# and looks for the layout with the fewest: 8 searches of SECS=40 seconds at once.
# To be done again when a routine that is called often is new, or is much larger. Build first and after.
cd "$(dirname "$0")/.." || exit 1
w=$1; N=$2; shift 2; P=../pascal; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
case $w in bc) s=build/bc.pas; o=src/bc.pages;; bcasm) s=build/bcasmx.pas; o=src/asm/bcasm.pages;; lines) s=build/testmac.pas; o=src/basic/lines.pages; m=-m;; basic) s=build/promptmac.pas; o=src/basic/basic.pages; m=-m;; *) exit 2;; esac
python3 tools/trace.py $s "$T/t.pas" "$T/names" && cc -O3 -o "$T/pages" tools/pages.c -lm || exit 1
(cd "$T" && fpc -Miso -Sa -O1 -ot t.pas > log 2>&1) || { grep -i "error\|fatal" "$T/log"; exit 1; }
python3 $P/tools/pasm.py $m -l -c $o build/$w.p /dev/null > "$T/lst" || exit 1
[ $w = lines ] || [ $w = basic ] && n=$((N + 1)) || n=$N
python3 - "$T" $N <<'P'
import re, sys
T = sys.argv[1]; STORE = sys.argv[2]; size, page, seen = {}, {}, set()
for l in open(T + "/lst"):
    m = re.match(r"(\d+):\w+\s+(\d+) bytes, frame\s+\d+\s+(\S+)", l)
    if m: size[m[3]] = size.get(m[3], 0) + int(m[2]); page.setdefault(m[3], m[1])
with open(T + "/sizes", "w") as f:
    for i, n in enumerate(open(T + "/names").read().split()):
        if n in size and n not in seen: print(i + 1, size[n], page[n], file=f); seen.add(n)
        # these need a window for a block of memory: as if they were a page
        elif n in ("blkget", "blkput"): print(i + 1, 3835, STORE, file=f)
P
k=0; for f in "$@"; do k=$((k+1))
    if [ $w = bc ]; then "$T/t" "$f" "$T/p" "$T/q" "$T/$k.tr" > /dev/null
    elif [ $w = lines ]; then { python3 tests/number.py "$f"; echo TRY; echo TRY; } | "$T/t" "$T/x" "$T/d" "$T/$k.tr" > /dev/null
    elif [ $w = basic ]; then { python3 tests/number.py "$f"; echo run; echo run; echo new; echo y; echo system; } | "$T/t" "$T/d" "$T/$k.tr" > /dev/null
    else build/bc "$f" "$T/p" "$T/q" > /dev/null && "$T/t" "$T/p" "$T/q" "$T/x" "$T"/t1 "$T"/t2 "$T"/t3 "$T"/t4 "$T"/t5 "$T"/t6 "$T/$k.tr" > /dev/null; fi; done
for j in 1 2 3 4 5 6 7 8; do "$T/pages" "$T/sizes" 7670 $n $j "${SECS:-40}" "$T"/*.tr > "$T/r$j" & done; wait
r=$(for j in 1 2 3 4 5 6 7 8; do echo "$(head -1 "$T/r$j") $j"; done | sort -n | head -1); echo "$w: page changes ${r#* }: now ${r%% *}" | awk '{print $1, $2, $3, $4, "before,", $NF, "now"}'
python3 - "$T" "${r##* }" $N <<'P' > "$T/new" && [ -s "$T/new" ] && mv "$T/new" $o
import sys
T, j, n = sys.argv[1:]; names = open(T + "/names").read().split(); page = {}
for l in open(f"{T}/r{j}").read().split("\n")[1:-1]:
    a, b = map(int, l.split()); page.setdefault(b, []).append(names[a - 1])
for k in range(int(n)): print("page", *page.get(k, []))
P

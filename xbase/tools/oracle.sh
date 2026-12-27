#!/bin/bash
# tools/oracle.sh PROGRAM.prg ...: runs each here and with Harbour, a free Clipper, and shows where they differ. ORACLE is the
# container with Harbour, whose entry point compiles and runs a program in /work. RANDOM_FROM=n: 8 random programs from number n on
cd "$(dirname "$0")/.." || exit 1; HERE=$PWD; W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; export HERE W ORACLE=${ORACLE:-localhost/slow32:harbour-oracle}
for f in "$@"; do cp "$f" "$W/"; done
[ -n "$RANDOM_FROM" ] && for i in $(seq 8); do python3 tools/randomexpr.py $((RANDOM_FROM+i-1)) ${LINES1:-120} > "$W/r$((RANDOM_FROM+i-1)).prg"; done
one() { mkdir "$W/$1.d"; cp "$W/$1.prg" "$W/$1.d/"; cd "$W/$1.d"; podman run --rm --network none -v "$PWD":/work $ORACLE $1.prg > ../$1.theirs 2>&1; "$HERE/build/xbase" $1 > ../$1.ours 2>&1
    python3 - "$W/$1" <<'P'
import sys
f = sys.argv[1]; a, b = (open(f + x, errors="replace").read().split("\n") for x in (".theirs", ".ours")); src = open(f + ".prg").read().split("\n")
n = [k for k in range(max(len(a), len(b))) if a[k:k + 1] != b[k:k + 1] and (a[k:k + 1] or [""]) != (b[k:k + 1] or [""])]
print(f.split("/")[-1], len(a) - 1, "lines,", len(n), "differ")
for k in n[:12]:
    t = (a[k:k + 1] or [""])[0]; print("  theirs", t); print("  ours  ", (b[k:k + 1] or [""])[0]); print("        ", next((s for s in src if s.startswith('? "%s",' % t.split(" ")[0])), "")[:150])
P
}
export -f one; (cd "$W"; ls *.prg | sed 's/\.prg$//') | xargs -P 8 -I{} bash -c 'one {}'

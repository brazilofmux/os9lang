#!/bin/bash
# tools/oracle.sh PROGRAM.prg ...: runs each here and with Harbour, a free Clipper, and shows where they differ. ORACLE is the
# container with Harbour, whose entry point compiles and runs a program in /work. A folder PROGRAM.d has the files that it needs. RANDOM_FROM=n: 8
# random programs from number n on, PROGRAMS_FROM=n: 8 with nested statements and calls, TABLES_FROM=n: 8 with tables, whose .dbf
# files are compared, too, INDEXES_FROM=n: 8 with indexes, relations, SORT ..., whose trees are checked as well; MEMOS_FROM=n: 8 with memos,
# whose files are checked. (A word that ends exactly at the width of a line stays there, as in dBASE; Harbour takes it to the next)
cd "$(dirname "$0")/.." || exit 1; HERE=$PWD; W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; export HERE W ORACLE="${ORACLE:?the name of a container that runs a program with Harbour}"
for f in "$@"; do cp "$f" "$W/"; [ -d "${f%.prg}.d" ] && cp -r "${f%.prg}.d" "$W/$(basename "$f" .prg).files"; done
[ -n "$RANDOM_FROM" ] && for i in $(seq 8); do python3 tools/randomexpr.py $((RANDOM_FROM+i-1)) ${LINES1:-120} > "$W/r$((RANDOM_FROM+i-1)).prg"; done
[ -n "$TABLES_FROM" ] && for i in $(seq 8); do n=t$((TABLES_FROM+i-1)); mkdir "$W/$n.files"; python3 tools/randomtable.py $((TABLES_FROM+i-1)) ${LINES1:-60} "$W/$n.files" > "$W/$n.prg"; done
[ -n "$INDEXES_FROM" ] && for i in $(seq 8); do n=x$((INDEXES_FROM+i-1)); mkdir "$W/$n.files"; python3 tools/randomindex.py $((INDEXES_FROM+i-1)) ${LINES1:-40} "$W/$n.files" > "$W/$n.prg"; done
[ -n "$PROGRAMS_FROM" ] && for i in $(seq 8); do python3 tools/randomprog.py $((PROGRAMS_FROM+i-1)) ${LINES1:-40} > "$W/p$((PROGRAMS_FROM+i-1)).prg"; done
[ -n "$MEMOS_FROM" ] && for i in $(seq 8); do n=m$((MEMOS_FROM+i-1)); mkdir "$W/$n.files"; python3 tools/randommemo.py $((MEMOS_FROM+i-1)) ${LINES1:-60} "$W/$n.files" > "$W/$n.prg"; done
one() { for x in theirs ours; do mkdir "$W/$1.$x.d"; cp "$W/$1.prg" "$W/$1.$x.d/"; [ -d "$W/$1.files" ] && cp "$W/$1.files/"* "$W/$1.$x.d/"; done
    cd "$W/$1.theirs.d"; podman run --rm --timeout 20 --network none -v "$PWD":/work $ORACLE $1.prg > ../$1.theirs 2>&1; cd "$W/$1.ours.d"; "$HERE/build/xbase" $1 > ../$1.ours 2>&1
    ls *.ndx > /dev/null 2>&1 && python3 "$HERE/tools/indexcheck.py" -q *.ndx
    ls *.dbt > /dev/null 2>&1 && python3 "$HERE/tools/memocheck.py" $(for f in *.dbt; do ls ${f%.dbt}.dbf; done)
    python3 - "$W/$1" <<'P'
import sys, glob, os, difflib
f = sys.argv[1]; a, b = (open(f + x, errors="replace").read().split("\n") for x in (".theirs", ".ours")); src = open(f + ".prg").read().split("\n")
n = [k for k in range(max(len(a), len(b))) if a[k:k + 1] != b[k:k + 1] and (a[k:k + 1] or [""]) != (b[k:k + 1] or [""])]
def table(b):          # a blank number may be a 0 in theirs, and a blank date 00000000
    if len(b) < 34: return b
    n, h, l = int.from_bytes(b[4:8], "little"), b[8] + 256 * b[9], b[10] + 256 * b[11]
    at, fs = 1, []
    for k in range(32, h - 32, 32): fs.append((at, b[k + 16], chr(b[k + 11]))); at += b[k + 16]
    r = [b[h + i * l:h + i * l + l] for i in range(n)]
    return b[:1], b[4:h], b[h + n * l:], [[q[:1]] + [b" " * 8 if t == "D" and q[a:a + w] == b"0" * 8 else 0.0 if t == "N" and not q[a:a + w].strip(b" 0.") else (b"" if not q[a:a + w].strip() else b"M") if t == "M" else q[a:a + w] for a, w, t in fs] for q in r]
files = ""
for g in sorted({os.path.basename(g) for x in ("theirs", "ours") for g in glob.glob(f"{f}.{x}.d/*.dbf")}):       # but for the date
    x = [open(f"{f}.{x}.d/{g}", "rb").read() if os.path.exists(f"{f}.{x}.d/{g}") else b"" for x in ("theirs", "ours")]
    if table(x[0]) != table(x[1]): files += f", {g} differs ({len(x[0])}, {len(x[1])} bytes)"
if os.path.basename(f)[0] == "m":         # memos: their lines may end elsewhere, so the words
    x, y = (" ".join(q).replace("]", " ] ").split() for q in (a, b)); d = [o for o in difflib.SequenceMatcher(None, x, y, False).get_opcodes() if o[0] != "equal"]
    print(f.split("/")[-1], len(x), "words,", len(d), "places differ" + files)
    for _, i, j, k, l in d[:8]: print("  theirs", " ".join(x[max(0, i - 3):j + 2])); print("  ours  ", " ".join(y[max(0, k - 3):l + 2]))
    sys.exit()
print(f.split("/")[-1], len(a) - 1, "lines,", len(n), "differ" + files)
for k in n[:12]:
    t = (a[k:k + 1] or [""])[0]; print("  theirs", t); print("  ours  ", (b[k:k + 1] or [""])[0]); print("        ", next((s for s in src if s.startswith('? "%s",' % t.split(" ")[0])), "")[:150])
P
}
export -f one; (cd "$W"; ls *.prg | sed 's/\.prg$//') | xargs -P 8 -I{} bash -c 'one {}'

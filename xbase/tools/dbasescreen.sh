#!/bin/bash
# tools/dbasescreen.sh FROM TO [KEYS]: random programs with GET and READ, each with random keys, here and in dBASE III PLUS (see tools/dbase.sh for
# what it needs): what is on the screen before each key, and where the cursor is, must be the same. MAKE=another script that makes them; KEEP=folder
cd "$(dirname "$0")/.." || exit 1; export HERE=$PWD DBASE3="${DBASE3:?a folder with dBASE III PLUS}" DOSMON="${DOSMON:-dos-monster}"; export N="${3:-40}" MAKE="${MAKE:-tools/randomread.py}"
if [ -n "$KEEP" ]; then W=$KEEP; mkdir -p "$W"; else W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; fi; export W
one() { D=$W/$1; mkdir -p "$D/theirs" "$D/ours"; python3 $MAKE $1 $N "$D"
    for f in "$D"/*.dbf; do [ -f "$f" ] && { cp "$f" "$D/ours/"; cp "$f" "$D/theirs/$(basename "$f" | tr a-z A-Z)"; }; done
    cp "$DBASE3"/DBASE.EXE "$DBASE3"/DBASE*.OVL "$DBASE3"/DBASE.MSG "$D/theirs/"; printf 'STATUS=OFF\r\n' > "$D/theirs/CONFIG.DB"
    sed 's/$/\r/' "$D/p.prg" > "$D/theirs/P.PRG"; cp "$D/p.prg" "$D/ours/"
    (cd "$D/theirs" && (printf '\r'; cat ../keys.pc) | "$DOSMON" -W -T 20 -K ../theirs.txt DBASE.EXE P > /dev/null 2>&1)
    (cd "$D/ours" && ulimit -t 10; XBASE_KEYS=../ours.txt XBASE_ROWS=25 "$HERE/build/xbase" p < ../keys > ../out.ours 2>&1)
    python3 - "$D/theirs.txt" <<'P'
import sys
b = open(sys.argv[1], encoding="utf8", errors="replace").read().split("== "); open(sys.argv[1], "w").write("== ".join(b[:1] + b[2:]))     # without the first page
P
    echo "$1 $(grep -m1 'runtime error\|ERROR: Add' "$D/out.ours") $(python3 tools/samescreens.py "$D/theirs.txt" "$D/ours.txt")"; }
export -f one; seq $1 $2 | xargs -P 8 -I{} bash -c 'one {}'

#!/bin/bash
# tools/dbase.sh FROM TO [LINES]: random programs with indexes, each run here and by dBASE III PLUS 1.1 itself under dos-monster, an emulator
# of a PC (github.com/brazilofmux/x86). What they print is compared by its numbers and words, the .dbf files record by record, the .ndx files
# entry by entry. DBASE3 is a folder with DBASE.EXE, DBASE.OVL, DBASEINL.OVL and DBASE.MSG, DOSMON the emulator. KEEP=folder keeps the files
cd "$(dirname "$0")/.." || exit 1; export HERE=$PWD DBASE3="${DBASE3:?a folder with dBASE III PLUS}" DOSMON="${DOSMON:-dos-monster}"; export LINES1="${3:-40}"
if [ -n "$KEEP" ]; then W=$KEEP; mkdir -p "$W"; else W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; fi; export W
one() { D=$W/$1; mkdir -p "$D/theirs" "$D/ours"; python3 tools/randomindex.py $1 $LINES1 "$D/ours" dbase > "$D/p.prg"
    for f in one two; do cp "$D/ours/$f.dbf" "$D/theirs/$(echo $f | tr a-z A-Z).DBF"; done
    cp "$DBASE3"/DBASE.EXE "$DBASE3"/DBASE*.OVL "$DBASE3"/DBASE.MSG "$D/theirs/"; printf 'STATUS=OFF\r\n' > "$D/theirs/CONFIG.DB"
    (printf 'set talk off\non error ? "error", error()\nset alternate to out\nset alternate on\n'; cat "$D/p.prg"; printf 'close alternate\nquit\n') | sed 's/$/\r/' > "$D/theirs/P.PRG"
    (printf 'on error ? "error", error()\n'; cat "$D/p.prg") > "$D/ours/p.prg"
    (cd "$D/theirs" && printf '\r' | "$DOSMON" -W -T 20 -D ../screen DBASE.EXE P > /dev/null 2>&1); (cd "$D/ours" && ulimit -t 10; "$HERE/build/xbase" p 2>&1 | head -c 2000000 > ../out.ours)
    grep -q "END RUN" "$D/screen" || { echo "$1: dBASE did not finish: $(grep -v '^ *$' "$D/screen" | head -3 | tr '\n' '|')"; }
    python3 tools/samefiles.py "$D"; }
export -f one; seq $1 $2 | xargs -P 8 -I{} bash -c 'one {}'

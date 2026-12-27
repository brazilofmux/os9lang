#!/bin/bash
# tools/dbaseforms.sh report|label FROM TO: random forms, printed here and by dBASE III PLUS 1.1 itself (see dbase.sh): the files must be the
# same, but for blanks at the ends of lines. DBASE3 is the folder with dBASE, DOSMON the emulator. KEEP=folder keeps all
cd "$(dirname "$0")/.." || exit 1; export HERE=$PWD DBASE3="${DBASE3:?a folder with dBASE III PLUS}" DOSMON="${DOSMON:-dos-monster}" WHAT=$1
if [ -n "$KEEP" ]; then W=$KEEP; mkdir -p "$W"; else W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; fi; export W
one() { D=$W/$1; mkdir -p "$D/theirs" "$D/ours"; cd "$D" || exit; python3 "$HERE/tools/randomform.py" $WHAT $1
    for f in in/*; do cp $f ours/; cp $f theirs/$(basename $f | tr a-z A-Z); done; cp p.prg ours/
    cp "$DBASE3"/DBASE.EXE "$DBASE3"/DBASE*.OVL "$DBASE3"/DBASE.MSG theirs/; printf 'STATUS=OFF\r\n' > theirs/CONFIG.DB; (cat p.prg; echo quit) | sed 's/$/\r/' > theirs/P.PRG
    (cd theirs; printf '\r' | "$DOSMON" -W -T 15 -D ../screen DBASE.EXE P > /dev/null 2>&1); (cd ours; ulimit -t 10; "$HERE/build/xbase" p > ../out.ours 2>&1 < /dev/null)
    python3 "$HERE/tools/sameforms.py" $1; }
export -f one; seq $2 $3 | xargs -P 10 -I{} bash -c 'one {}' > "$W/all"; grep -v " same$" "$W/all"; echo "$(grep -c " same$" "$W/all") of $(grep -c "^form" "$W/all") forms the same"

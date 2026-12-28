#!/bin/bash
# Which functions of cob1 share a page: written to src/pages. As ../c/tools/pages.sh, which says why; what is counted here is cob1 with some of
# the tests. "PAGES...": how many, to try. To be done again when a function that is called often is new, or much larger. Build first and after.
cd "$(dirname "$0")/.." || exit 1
N=${1:-15 16 17}; C=../c; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; S="text gen data screen expr files tables report sort fd func more special calls verbs main"
sed -n "/^cat > \"\$T\/hook.c\"/,/^C\$/p" $C/tools/pages.sh | sed '1d;$d' > "$T/hook.c"
cc -O3 -o "$T/pages" ../basic/tools/pages.c -lm && clang -w -O0 -finstrument-functions -Ibuild -I$C/src -Itools/host -o "$T/tr" $(for s in $S; do echo src/$s.c; done) "$T/hook.c" || exit 1
P="strings parts funcs searches calls arith flow evaluate tables cond screens files print altkey fromxb reports1 sorts"
for p in $P; do TRACE="$T/$p.t" "$T/tr" -Itests tests/$p.cob "$T/x" 2> "$T/$p.i"; done
for s in $S; do $C/build/c1 -DOS9 -Ibuild -I$C/src -I$C/include src/$s.c "$T/p" && $C/build/c2n "$T/p" "$T/$s.no" || exit 1; done
python3 $C/tools/layout.py "$T" src/pages $N

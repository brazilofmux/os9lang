#!/bin/sh
# Make tests/NAME.exp with clang: tools/expect.sh NAME.c ...   Only for programs in which it does
# not matter that an int has 32 bits there. (A line ends with 13 on the CoCo: \n in both.)
for f in "$@"; do
    t=$(mktemp -d); { grep -q '^#include' "$f" || printf '#include <stdio.h>\n#include <stdlib.h>\n'; cat "$f"; } > "$t/t.c"
    i=../../../../../../dev/null; [ -f "${f%.c}.inp" ] && i=${f%.c}.inp
    clang -std=c89 -w -fsanitize=address,undefined -o "$t/t" -I"$(dirname "$f")" "$t/t.c" $(ls "${f%.c}.d"/*.c 2>/dev/null) && { (cd "$t"; "$t/t" $(cat "$OLDPWD/${f%.c}.arg" 2>/dev/null) < "$OLDPWD/$i"); s=$?; [ $s = 0 ] || echo "exit $s"; } > "${f%.c}.exp"; rm -rf "$t"
done

#!/bin/sh
# Build ISLISP: build/islisp for this computer, with model.c for the machine, and build/islisp.pc for the CoCo: C's P-code, made
# by our C (build that first), with machine.asm in it
cd "$(dirname "$0")/.." && mkdir -p build || exit 1; C=../c
rm -f build/islisp build/islisp.pc build/machine build/*.o
S="cells run read print compile main"
m=; for f in $S model; do m="$m src/$f.c"; done
clang -std=c89 -Wall -Wextra -Wno-unused-parameter -Wno-comment -Wno-empty-body -Wno-implicit-fallthrough -Wno-sign-compare -g -O1 \
    -fsanitize=address,undefined -fno-sanitize-recover=all -o build/islisp $m || exit 1
python3 - <<'EOF' || exit 1
import re
o = re.findall(r"OP\((\w+), \d\)", open("src/ops.h").read())
w = open("build/ops.inc", "w")
for n in o: w.write(("ops" if n == o[0] else "") + "\tfdb\to_%s-ops\n" % n.lower())
w.write("opsend\tequ\t*\nADDCODE\tequ\t%d\n" % o.index("ADD"))
EOF
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c '
    cd /w/islisp/build && lwasm -3 -f raw --pragma=nodollarlocal,autobranchlength -I . -I ../../c/engine -I ../../engine -l -o machine ../src/machine.asm > machine.lst'
[ -s build/machine ] && python3 $C/tools/asmobj.py lm build/machine build/lm.o || exit 1
o=; for f in $S os9; do $C/build/c1 -DOS9 -I$C/include src/$f.c build/t.p && $C/build/c2n build/t.p build/$f.o || { echo "in $f.c"; exit 1; }; o="$o build/$f.o"; done
$C/build/c3 $([ -f src/pages ] && echo -p src/pages) $o build/lm.o $C/build/clib build/islisp.pc && ls -l build/islisp.pc

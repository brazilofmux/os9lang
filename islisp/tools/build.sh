#!/bin/sh
# Build ISLISP: build/islisp for this computer, with model.c for the machine, and build/islisp.pc for the CoCo: C's P-code, made
# by our C (build that first), with machine.asm in it, and build/command, which starts it
cd "$(dirname "$0")/.." && mkdir -p build || exit 1; C=../c
rm -f build/islisp build/islisp.pc build/command build/machine build/texts1 build/texts2 build/bigs build/fetch build/store build/cons build/*.o build/*.mo
S="cells run num seq objects read print stream image draw compile main"
N=$(cat src/*.[ch] | cksum | awk '{ print $1 % 32000 + 1 }')      # an image is only for the islisp that made it
m=; for f in $S model; do m="$m src/$f.c"; done
mkdir -p build/inc; cp $C/include/graph.h $C/include/sound.h $C/lib/gfx.h build/inc/        # (not all: the others are the CoCo's)
for f in lib/graph lib/sound tools/gmodel; do clang -w -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=all -Dgkey=gpicture -Ibuild/inc -c -o build/m_${f#*/}.mo $C/$f.c || exit 1; done
clang -std=c89 -Wall -Wextra -Wno-unused-parameter -Wno-comment -Wno-empty-body -Wno-implicit-fallthrough -Wno-sign-compare -Wno-deprecated-declarations -g -O1 \
    -fsanitize=address,undefined -fno-sanitize-recover=all -DBUILD=$N -Ibuild/inc -o build/islisp $m build/m_*.mo || exit 1
rm -f build/islisp.img; ISLISP=/none build/islisp src/first.lsp && [ -s build/islisp.img ] || exit 1
python3 - <<'EOF' || exit 1
import re
o = re.findall(r"OP\((\w+), \d\)", open("src/ops.h").read())
w = open("build/ops.inc", "w")
for n in o: w.write(("ops" if n == o[0] else "") + "\tfdb\to_%s-ops\n" % n.lower())
t = []; no = {}
for m in re.finditer(r'^([ECSPFL])\((.*)\)$', open("src/texts.h").read(), re.M):
    s = re.search(r'"(.*)"', m[2]); a = [v.strip() for v in (m[2][:s.start()] + m[2][s.end():]).split(",") if v.strip()]
    if m[1] == "C": no["C_" + a[0]] = len(no)
    t.append((s[1], {"E": a[1:3], "C": a[1:] + ["0"], "S": a, "P": a[:2], "F": ["0", "0"], "L": ["0", "0"]}[m[1]]))
first = sum(m[1] in "ECS" for m in re.finditer(r'^([ECSPFL])\(', open("src/texts.h").read(), re.M)); x = 0
for i, (s, ab) in enumerate(t):
    if i in (0, first):
        x = open("build/texts%d.inc" % (1 + (i > 0)), "w")
        x.write("texts\n" + "".join("\tfdb\tt%d-texts\n" % j for j in (range(first) if i == 0 else range(first, len(t)))))
    x.write("t%d\tfcb\t" % i + ",".join(str(no.get(v, v)) for v in ab) + "\n" + "".join("\tfcb\t%d\n" % ord(c) for c in s) + "\tfcb\t0\n")
assert all(len(s) < 48 for m, (s, ab) in zip(re.finditer(r'^([ECSPFL])\(', open("src/texts.h").read(), re.M), t) if m[1] != "L"), "a text is too long"
p = [m[1] for m in re.finditer(r'^P\("([^"]*)"', open("src/texts.h").read(), re.M)]
for n, s in ("ELT", "elt"), ("AREF", "aref"), ("SETELT", "set-elt"), ("SETAREF", "set-aref"): w.write("PR_%s\tequ\t%d\n" % (n, p.index(s)))
here = {"char=": "ceq", "char/=": "cne", "char<": "clt", "char>": "cgt", "char<=": "cle", "char>=": "cge", "characterp": "chr", "listp": "list",
    "integerp": "num", "numberp": "num", "symbolp": "sym", "stringp": "str", "length": "len", "eql": "eql"}      # the machine does these itself
last = max(p.index(s) for s in here); w.write("PR_LAST\tequ\t%d\n" % last)
x = open("build/prtab.inc", "w"); x.write("prtab" + "".join("\t%s\n" % ("PRIM\tpr_%s" % here[s] if s in here else "NOPRIM") for s in p[:last + 1])); x.close()
w.write("CL_INT\tequ\t%d\nCL_CONS\tequ\t%d\n" % (2 * no["C_INTEGER"] + 1, 2 * no["C_CONS"] + 1))
w.write("opsend\tequ\t*\n" + "".join("OP_%s\tequ\t%d\n" % (n, k) for k, n in enumerate(o)))
EOF
printf 'NAME\tmacro\n\tfcs\t/islisp/\n\tendm\nPROG\tmacro\n\tfcc\t"@islisp0 "\n\tendm\n' > build/command.inc
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c '
    cd /w/islisp/build && lwasm -3 -f raw --pragma=nodollarlocal,autobranchlength -I . -I ../../c/engine -I ../../engine -l -o machine ../src/machine.asm > machine.lst
    lwasm -3 -f raw --pragma=nodollarlocal,autobranchlength -I . -I ../../c/engine -I ../../engine -o texts1 ../src/texts.asm
    lwasm -3 -f raw --pragma=nodollarlocal,autobranchlength -D SECOND=1 -I . -I ../../c/engine -I ../../engine -o texts2 ../src/texts.asm
    lwasm -3 -f raw --pragma=nodollarlocal,autobranchlength -I . -I ../../c/engine -I ../../engine -o bigs ../src/bigs.asm
    lwasm -3 -f raw --pragma=nodollarlocal -I ../src -I ../../c/engine -I ../../engine -o fetch ../src/fetch.asm
    lwasm -3 -f raw --pragma=nodollarlocal -D STORE=1 -I ../src -I ../../c/engine -I ../../engine -o store ../src/fetch.asm
    lwasm -3 -f raw --pragma=nodollarlocal -D CONS=1 -I ../src -I ../../c/engine -I ../../engine -o cons ../src/fetch.asm
    lwasm -3 -f os9 -I . -o command ../../c/engine/command.asm'
[ -s build/command ] && [ -s build/machine ] && python3 $C/tools/asmobj.py lm build/machine build/lm.o && python3 $C/tools/asmobj.py text1 build/texts1 build/text1.o && python3 $C/tools/asmobj.py text2 build/texts2 build/text2.o && python3 $C/tools/asmobj.py big build/bigs build/big.o && python3 $C/tools/asmobj.py fetch build/fetch build/fetch.o near && python3 $C/tools/asmobj.py store build/store build/store.o near && python3 $C/tools/asmobj.py cons build/cons build/cons.o near cons1 || exit 1
o=; for f in $S os9; do $C/build/c1 -DOS9 -DBUILD=$N -I$C/include src/$f.c build/t.p && $C/build/c2n build/t.p build/$f.o || { echo "in $f.c"; exit 1; }; o="$o build/$f.o"; done
$C/build/c3 $([ -f src/pages ] && echo -p src/pages) $o build/lm.o build/fetch.o build/store.o build/cons.o build/text1.o build/text2.o build/big.o $C/build/clib build/islisp.pc && ls -l build/islisp.pc
# the same for a 6809, build/9/islisp.pc: ../engine/to9.py writes the assembler without the 6309's instructions
mkdir -p build/9 && rm -f build/9/*
nine() { a=$1; b=$2; shift 2; python3 ../engine/to9.py "$@" -I ../c/engine src/$a.asm build/9/$b.asm || exit 1; }
nine machine machine; nine bigs bigs; nine texts texts1; nine texts texts2 -D SECOND; nine fetch fetch; nine fetch store -D STORE; nine fetch cons -D CONS
(cd build/9 && tar cf - *.asm) | podman run -i --rm localhost/cmoc:latest sh -c 'mkdir /tmp/9 && cd /tmp/9 && tar xf - && for f in *.asm; do timeout 60 lwasm -9 -f raw --pragma=nodollarlocal -l -o ${f%.asm} $f > ${f%.asm}.lst; done; rm *.asm; tar cf - *' | tar xf - -C build/9
q=; for x in "lm machine" "text1 texts1" "text2 texts2" "big bigs" "fetch fetch near" "store store near" "cons cons near cons1"; do set -- $x; n=$1; b=$2; shift 2
    [ -s build/9/$b ] && python3 $C/tools/asmobj.py $n build/9/$b build/9/a_$n.o "$@" || { echo "$b failed for the 6809"; exit 1; }; q="$q build/9/a_$n.o"; done
o=; for f in $S os9; do $C/build/c1 -DOS9 -DBUILD=$N -I$C/include src/$f.c build/t.p && $C/build/c2n -9 build/t.p build/9/$f.o || { echo "in $f.c"; exit 1; }; o="$o build/9/$f.o"; done
$C/build/c3 -p src/pages $o $q $C/build/clib9 build/9/islisp.pc && ls -l build/9/islisp.pc

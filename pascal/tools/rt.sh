#!/bin/sh
# What Pascal needs for crun, after ../c/tools/build.sh and build.sh: the command pc, p7 (below), and the runtime, build/p7lib, from lib/rt, in native code
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
C=../c; o=; S="in sadd sdel sadr szero sunn sint sdif schk wrc wln out outs dec wrs wri fill eoln peek eof rdc fbuf get put"; rm -f build/p7lib build/pc build/op_*
podman run --rm --user 0:0 -v "$PWD/..":/w localhost/cmoc:latest sh -c 'cd /w/pascal/build; for f in $0; do b=; case $f in sunn|sint|sdif) b=-DBINARY;; wrc|wln|out|put) b=-DONE;; fill|eof|fbuf) b=-DBYTES;; esac
    timeout 60 lwasm -3 -f raw --pragma=nodollarlocal -DF_$f $b -o op_$f ../lib/rt/ops.asm; done
    timeout 60 lwasm -3 -f raw --pragma=nodollarlocal -I ../../engine -o op_wait ../lib/rt/wait.asm
    timeout 60 lwasm -3 -f os9 -DPASCAL -o pc ../../c/engine/cc.asm' "$S"
[ -s build/pc ] || { echo "pc failed"; exit 1; }      # the command
for f in $S; do e=; case $f in sadd|sdel|sadr|schk) e=p7_seterr;; wrc|wln|out|outs|wrs|wri|fill|eoln|peek|eof|rdc|fbuf|get|put) e=p7_$f"slow";; esac
    [ -s build/op_$f ] && python3 $C/tools/asmobj.py p7_$f build/op_$f build/rt_a$f.o near $e > /dev/null || { echo "$f failed"; exit 1; }; o="$o build/rt_a$f.o"; done
[ -s build/op_wait ] && python3 $C/tools/asmobj.py p7_wait build/op_wait build/rt_await.o > /dev/null || { echo "wait failed"; exit 1; }
for f in lib/rt/*.c; do n=build/rt_$(basename "$f" .c); $C/build/c1 "-I$C/include" "$f" build/rt.p2 && $C/build/c2n build/rt.p2 $n.o || { echo "$f failed"; exit 1; }; o="$o $n.o"; done
$C/build/c3 -l build/p7lib $o build/rt_await.o $C/build/l_mallocn.o $C/build/l_farasm.o     # (the only ones of C's that it needs)
# p7 for the CoCo on crun, compiled by itself: build/p7n.pc. c89 uses it for prog.pas. The 100 routines that
# take 98 % of the time are native code, src/p7n.native; as P-code the others are loaded faster. src/p7n.pages: which share a page
s=src; g=$s/crun; cat $s/head.pas $s/sizes6309.pas $g/const.pas build/ops.pas $s/types.pas $g/type.pas $s/vars.pas $g/var.pas $s/scan.pas $g/gen.pas $s/parse.pas > build/p7nc.pas
build/p7n build/p7nc.pas build/p7nc.p && $C/build/c2n -f src/p7n.native build/p7nc.p build/p7nc.o && $C/build/c3 -p src/p7n.pages build/p7nc.o build/p7lib build/p7n.pc

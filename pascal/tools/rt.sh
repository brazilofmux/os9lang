#!/bin/sh
# Pascal's runtime for crun, build/p7lib, from lib/rt, all that a program needs: in native code. After ../c/tools/build.sh
cd "$(dirname "$0")/.." && mkdir -p build || exit 1
C=../c; o=; S="in sadd sdel sadr szero sunn sint sdif schk wrc wln out outs dec wrs wri fill eoln peek eof rdc"; rm -f build/p7lib build/op_*
podman run --rm --user 0:0 -v "$PWD":/w localhost/cmoc:latest sh -c 'cd /w/build; for f in $0; do b=; case $f in sunn|sint|sdif) b=-DBINARY;; wrc|wln|out) b=-DONE;; esac
    timeout 60 lwasm -3 -f raw --pragma=nodollarlocal -DF_$f $b -o op_$f ../lib/rt/ops.asm; done' "$S"
for f in $S; do e=; case $f in sadd|sdel|sadr|schk) e=p7_seterr;; wrc|wln|out|outs|wrs|wri|fill|eoln|peek|eof|rdc) e=p7_$f"slow";; esac
    [ -s build/op_$f ] && python3 $C/tools/asmobj.py p7_$f build/op_$f build/rt_a$f.o near $e > /dev/null || { echo "$f failed"; exit 1; }; o="$o build/rt_a$f.o"; done
for f in lib/rt/*.c; do n=build/rt_$(basename "$f" .c); $C/build/c1 "-I$C/include" "$f" build/rt.p2 && $C/build/c2n build/rt.p2 $n.o || { echo "$f failed"; exit 1; }; o="$o $n.o"; done
$C/build/c3 -l build/p7lib $o $C/build/l_mallocn.o      # (the only one of C's that it needs)

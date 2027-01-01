#!/bin/sh
# tools/cc.sh [-c] [-g] [-n] [-Ifolder] [-Dname=text] [-p list] prog.c ... [fast.asm ...] [file.o ...] [-o prog]: compile and link, on this side.
# -n: native code; -9: native code for a 6809, also of the .asm (asm.py says what is in one); -c: only file.o of each
T="$(cd "$(dirname "$0")/.." && pwd)"; W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
opts=; list=; native=; nine=; objs=; o=; n=0; only=
for a in "$@"; do case $a in -9) native=n; nine=9;; -n) native=n;; -c) only=1;; esac; done     # (these go for all files)
while [ $# -gt 0 ]; do
    case $1 in
    -n|-9|-c) ;;
    -g) opts="$opts -g";;     # check pointers
    -o) o=$2; shift;;
    -p) list=$2; shift;;      # which functions share a page
    -I*|-D*) opts="$opts $1";;
    *.c|*.asm|*.o) n=$((n+1)); [ "$o" ] || [ "$only" ] || o=${1%.*}; f=$W/$n.o; [ "$only" ] && f=${1%.*}.o
        case $1 in
        *.c) "$T/build/c1" $opts "-I$T/include" "$1" "$W/$n.p" && "$T/build/c2$native" ${nine:+-9} "$W/$n.p" "$f" || { echo "in $1"; exit 1; };;
        *.asm) python3 "$T/tools/asm.py" ${nine:+-9} "$1" "$f" || { echo "in $1"; exit 1; };;
        *.o) cp "$1" "$W/$n.o" || exit 1;;
        esac; objs="$objs $W/$n.o";;
    *) echo "cc: what is $1?"; exit 1;;
    esac; shift
done
[ "$objs" ] || { echo "Usage: cc.sh [-c] [-Ifolder] [-Dname=text] [-p list] prog.c ... [fast.asm ...] [-o prog]"; exit 1; }
[ "$only" ] && exit 0
exec "$T/build/c3" ${list:+-p "$list"} $objs "$T/build/clib$nine" "$o"

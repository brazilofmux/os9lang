#!/bin/sh
# tools/cc.sh [-g] [-n] [-Ifolder] [-Dname=text] [-p list] prog.c ... [-o prog]: compile and link, on this side. -n: native code,
# by c2n and c3; otherwise by pasm.py
T="$(cd "$(dirname "$0")/.." && pwd)"; W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
opts=; list=; native=; objs=; o=; n=0
while [ $# -gt 0 ]; do
    case $1 in
    -n) native=1;;
    -g) opts="$opts -g";;     # check pointers
    -o) o=$2; shift;;
    -p) list=$2; shift;;      # which functions share a page
    -I*|-D*) opts="$opts $1";;
    *.c) n=$((n+1)); [ "$o" ] || o=${1%.c}
        [ "$native" ] && { "$T/build/c1" $opts "-I$T/include" "$1" "$W/$n.p" && "$T/build/c2n" "$W/$n.p" "$W/$n.o" || { echo "in $1"; exit 1; }; objs="$objs $W/$n.o"; shift; continue; }
        "$T/build/c1" -S $opts "-I$T/include" "$1" "$W/$n.p" || { echo "in $1"; exit 1; }; objs="$objs $W/$n.p";;
    *) echo "cc: what is $1?"; exit 1;;
    esac; shift
done
[ "$objs" ] || { echo "Usage: cc.sh [-Ifolder] [-Dname=text] [-p list] prog.c ... [-o prog]"; exit 1; }
[ "$native" ] && exec "$T/build/c3" ${list:+-p "$list"} $objs "$T/build/clib" "$o"
python3 "$T/../pascal/tools/pasm.py" -C ${list:+-c "$list"} $objs "$T/build/c.lib" "$o"

#!/bin/sh
# tools/cc.sh [-Ifolder] [-Dname=text] prog.c ... [-o prog]: compile and link, on this side
T="$(cd "$(dirname "$0")/.." && pwd)"; W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT
opts=; objs=; o=; n=0
while [ $# -gt 0 ]; do
    case $1 in
    -o) o=$2; shift;;
    -I*|-D*) opts="$opts $1";;
    *.c) n=$((n+1)); [ "$o" ] || o=${1%.c}
        "$T/build/c1" -S $opts "-I$T/include" "$1" "$W/$n.p" || { echo "in $1"; exit 1; }; objs="$objs $W/$n.p";;
    *) echo "cc: what is $1?"; exit 1;;
    esac; shift
done
[ "$objs" ] || { echo "Usage: cc.sh [-Ifolder] [-Dname=text] prog.c ... [-o prog]"; exit 1; }
python3 "$T/../pascal/tools/pasm.py" -C $objs "$T/build/c.lib" "$o"

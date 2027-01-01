#!/bin/bash
# What asm.py and cc.sh say of mistakes, and that an object file made before can be linked. (What is right: tests/asm.c, by test.sh)
cd "$(dirname "$0")/.." || exit 1; W=$(mktemp -d) || exit 1; trap 'rm -rf "$W"' EXIT; bad=0
try() {     # try OPTIONS WANTED: the file is the standard input
    cat > "$W/t.asm"; got=$(python3 tools/asm.py $1 "$W/t.asm" "$W/t.o" 2>&1); [ "$2" ] || { [ "$got" ] && { echo "FAIL  not right: $got"; bad=1; }; return; }
    case $got in *"$2"*) ;; *) echo "FAIL  wanted: $2; got: $got"; bad=1;; esac; }
try "" "no function" <<< "        ldd     #1"
try "" "t.asm: f is there twice" <<< "        func    f
        return
        func    f
        return"
try "" "t.asm(6)" <<< "* one
        func    f
        return
        func    g
        nop
        ldq     nowhere
        return"
try "" "t.asm(3) : ERROR : f: the address of a label" <<< "        func    f
        nop
        ldx     #table
        ldd     ,x
        result
table   fdb     1"
try "-9" "t.asm(2)" <<< "        func    f
        tfm     x+,y+
        return"
try "" "" <<< "        func    f
        tfm     x+,y+
        return"
try "" "more than a page" <<< "        func    f
        rmb     8000
        return"
printf '        func    three\n        ldd     #3\n        result\n' > "$W/three.asm"; printf 'int three(void);\nint main(void) { return three(); }\n' > "$W/m.c"
for n in "" -9; do (tools/cc.sh $n -c "$W/three.asm" "$W/m.c"; tools/cc.sh $n "$W/m.o" "$W/three.o" -o "$W/a" > /dev/null && tools/cc.sh $n "$W/m.c" "$W/three.asm" -o "$W/b" > /dev/null && cmp "$W/a" "$W/b") || { echo "FAIL  cc.sh $n -c"; bad=1; }; done
tools/cc.sh "$W/m.c" -o "$W/x" > "$W/said" 2>&1 && { echo "FAIL  a function is missing and nothing was said"; bad=1; }; grep -q three "$W/said" || { echo "FAIL  $(cat "$W/said")"; bad=1; }
[ $bad = 0 ] && echo "asm: all right"; exit $bad

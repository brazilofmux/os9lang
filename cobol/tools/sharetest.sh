#!/bin/bash
# tools/sharetest.sh FROM TO: under NitrOS-9 in VCC, headless: three COBOL programs (tools/share.cob) and one of xBase's (tools/share.prg) change the
# same table at the same time, with random steps, for each number, and another one (tools/shareread.cob) reads it. What they say they did must be in the table at the end, its indexes must be in
# order and have every record, and nobody may see one that is half changed. After build.sh. STEPS=n; KEEP=folder; CPU=9 with NOS9: on a 6809
cd "$(dirname "$0")/.." || exit 1; export HERE=$PWD C=../c X=../xbase N=; [ "$CPU" = 9 ] && N=9
W=$(mktemp -d) || exit 1; [ -n "$KEEP" ] && { mkdir -p "$KEEP"; W=$KEEP; } || trap 'rm -rf "$W"' EXIT; W=$(cd "$W" && pwd); export W
for p in share shareread; do build/cob1 -fixed tools/$p.cob "$W/$p.p" && $C/build/c2n ${N:+-9} "$W/$p.p" "$W/$p.o" && $C/build/c3 "$W/$p.o" build/coblib$N "$W/$p" || exit 1; done
one() { k=$1; D=$W/$k; mkdir -p "$D/r"; n=${STEPS:-100}; m=$((k % 3 ? 5 + k % 11 : 60))
    cp $C/build/$N/crun $C/build/$N/crunlib "$D/"; cp $X/build/command "$D/xbase"; cp $X/build/$N/xbase.pc "$D/xbase0"; cp "$W/share" "$W/shareread" "$D/"
    printf '00000\r0000\r01\r' > "$D/s0"; for w in 1 2 3; do printf '%05d\r%04d\r%02d\r' $(((k * 37 + w * 1009) % 7875 + 1)) $n $m > "$D/s$w"; done
    sed "s/SEED/$((k * 53 % 7000 + 5))/; s/STEPS/$n/; s/MANY/$m/g" tools/share.prg > "$D/share.prg"
    printf -- '-x\ncrun share <s0 >o0 >>e0\ncrun share <s1 >o1 >>e1 &\ncrun share <s2 >o2 >>e2 &\ncrun share <s3 >o3 >>e3 &\ncrun shareread >o5 >>e5 &\nxbase share >o4 >>e4\nw\nw\nw\nw\nw\nw\nw\necho done >done.x\n' > "$D/go"
    podman run --rm --user 0:0 -v "$D":/w localhost/cmoc:latest sh -c 'cd /w; rm -f d.dsk; os9 format -e -t80 -ds -dd -q d.dsk >/dev/null; os9 makdir d.dsk,CMDS; for f in crun crunlib xbase xbase0; do os9 copy $f d.dsk,CMDS/$f; os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f; done
        for f in s0 s1 s2 s3 share shareread; do os9 copy $f d.dsk,$f; done; os9 copy -l go d.dsk,go; os9 copy -l share.prg d.dsk,share.prg'
    INI="${VCC_CONFIG:-$HOME/.config/vcc/vcc.ini}"; get() { sed -n "s|^$1=||p" "$INI" | tr -d '\r' | head -1; }; p() { printf '~%.0s' $(seq "$1"); }
    cp -c "$(get VHDImage)" "$D/hd.vhd" 2>/dev/null || cp "$(get VHDImage)" "$D/hd.vhd"; cp "$(get 'Disk#0')" "$D/boot.dsk"
    sed -e "s|^VHDImage=.*|VHDImage=$D/hd.vhd|" -e "s|^Disk#0=.*|Disk#0=$D/boot.dsk|" "$INI" > "$D/run.ini"
    [ "$CPU" = 9 ] && { cp "$NOS9" "$D/boot.dsk"; sed -i '' -e 's|^VHDImage=.*|VHDImage=|' -e 's|^CpuType=.*|CpuType=0|' "$D/run.ini"; }
    VCC_INI="$D/run.ini" VCC_DISK1="$D/d.dsk" VCC_FRAMESKIP=100 VCC_SHOT_TEXT="$D/screen" timeout ${WAIT:-200} "${VCC:-$HOME/vcc}/build/vcc-headless" ~/roms/coco3.rom "${FRAMES:-60000}" "DOS
$(p 60)${CPU:+
$(p 5)}chd /d1
$(p 4)chx /d1/cmds
$(p 4)shell <go >>go.e
" > "$D/log" 2>&1; rm -f "$D/hd.vhd"
    podman run -i --rm localhost/cmoc:latest sh -c 'cat >/tmp/d; mkdir /tmp/o; cd /tmp/o; for f in o0 o1 o2 o3 o4 o5 e0 e1 e2 e3 e4 e5 go.e done.x acc.dbf acc.ndx acc1.ndx num.dbf; do os9 copy /tmp/d,$f $f; done 2>/dev/null; tar cf - .' < "$D/d.dsk" | tar xf - -C "$D/r"
    python3 tools/sharecheck.py $k "$D/r"
}
export -f one; seq $1 $2 | xargs -P ${JOBS:-5} -I{} bash -c 'one {}'

#!/bin/bash
# The Pascal Acceptance Test (Pascal-P5's iso7185pat.pas: one program through
# every feature of ISO 7185), compiled by p7 and run under NitrOS-9 in VCC.
# It is not kept here: P5=a Pascal-P5 checkout, from
# https://git.code.sf.net/p/pascalp5/code. The output must be P5's own recorded
# run with 32-bit integers, except for the three lines that tell maxint and its
# bits. One change to the program: its random numbers need 32-bit integers, so
# they get smaller constants.
cd "$(dirname "$0")/.." || exit 1
P5="${P5:-$HOME/refs/pascal-p5/p5}"
[ -f "$P5/standard_tests/iso7185pat.pas" ] || { echo "no Pascal-P5 at $P5 (set P5=)"; exit 2; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
sed -e 's/a = 16807;/a = 171;/' -e 's/m = 2147483647;/m = 30269;/' "$P5/standard_tests/iso7185pat.pas" > "$W/pat.pas"
cp "$P5/standard_tests/iso7185pat.inp" "$W/pat.inp"
sed -e '1,5d' -e '$d' "$P5/gpc/bit32/standard_tests/iso7185pat.cmp" | sed -e '$d' -e 's/^Maxint: 2147483647/Maxint: 32767/' \
    -e 's/\(sign bit appears to be: \)31/\115/' -e 's/^With sign bit: 32/With sign bit: 16/' > "$W/pat.exp"
echo "exit 0" >> "$W/pat.exp"
EXTRA="$W" V=${V:-40} tools/test.sh pat && echo "PAT: $(($(wc -l < "$W/pat.exp") - 1)) lines, as they should be"

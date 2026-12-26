# Pascal: p7 for NitrOS-9

p7, an ISO 7185 Pascal compiler, making P-code for the 6309 (`docs/pcode.md`),
and `prun`, which runs it. For now p7 itself runs on the Mac or Linux and the
programs run on the CoCo.

    tools/build.sh                     build/p7 and build/prun (needs Free Pascal, podman)
    build/p7 prog.pas prog.p           compile
    tools/pasm.py -l prog.p prog       assemble
    prun prog                          on the CoCo
    tools/test.sh [NAME ...]           compile and run the tests in VCC

Works: all of ISO 7185, with conformant arrays (level 1). It passes the Pascal
Acceptance Test, which `tools/pat.sh` runs. It has 16-bit integers and 64-bit
reals; +, -, \*, /, sqrt, reading and writing are exactly rounded, and sin, cos,
exp, ln and arctan are within one unit in the last place. A file that the
program heading names is the one named on the command line
(`prun prog words.txt`); any other is temporary. `{$E+}` before the program
allows `reset(f, 'name')` and `rewrite(f, 'name')`.

Not yet: Turbo Pascal's extensions, and p7 itself on the
CoCo. What is missing is refused when a program is compiled or assembled.

`lib/math.pas` has sin, cos, exp, ln and arctan, in Pascal; the assembler adds
what a program uses. To check the reals against exact results, 300 random
operations at a time:

    tools/realcheck.py make 1 300 in   then run tests/real/realops.pas with it
    tools/realcheck.py check in out

# Pascal: p7 for NitrOS-9

p7, an ISO 7185 Pascal compiler, making P-code for the 6309 (`docs/pcode.md`),
and `prun`, which runs it. p7 runs on the Mac or Linux, and on the CoCo itself:
it is compiled by itself into 85K of P-code. The assembler, pasm.py, still runs
only on the Mac or Linux, so the CoCo cannot yet make a program all alone.

    tools/build.sh                     build/p7 and build/prun (needs Free Pascal, podman)
    build/p7 prog.pas prog.p           compile
    tools/pasm.py -l prog.p prog       assemble
    prun prog                          on the CoCo
    prun p7 prog.pas prog.p            compile on the CoCo; p7 is build/p7.pc
    tools/test.sh [NAME ...]           compile and run the tests in VCC
    tools/selftest.sh [FILE ...]       p7 on the CoCo against p7 here

Works: all of ISO 7185, with conformant arrays (level 1). It passes the Pascal
Acceptance Test, which `tools/pat.sh` runs. It has 16-bit integers and 64-bit
reals; +, -, \*, /, sqrt, reading and writing are exactly rounded, and sin, cos,
exp, ln and arctan are within one unit in the last place. A file that the
program heading names is the one named on the command line
(`prun prog words.txt`); any other is temporary. `{$E+}` before the program
allows `reset(f, 'name')` and `rewrite(f, 'name')`.

Not yet: Turbo Pascal's extensions, and the assembler on the CoCo. What is
missing is refused when a program is compiled or assembled.

On the CoCo p7 has smaller tables, `src/sizes6309.pas`: 300 identifiers in scope
at once, names of 63 letters, and so on; a program beyond them is refused with
a message. Otherwise it makes the same P-code, byte for byte, which
`tools/selftest.sh` checks with every test program. `src/p7.calls` says how often
p7's routines call each other; the assembler puts those that do so often in one
page. It is only for speed and may be out of date.

`lib/math.pas` has sin, cos, exp, ln and arctan, in Pascal; the assembler adds
what a program uses. To check the reals against exact results, 300 random
operations at a time:

    tools/realcheck.py make 1 300 in   then run tests/real/realops.pas with it
    tools/realcheck.py check in out

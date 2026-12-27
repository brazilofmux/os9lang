# Pascal: p7 for NitrOS-9

p7, an ISO 7185 Pascal compiler, making P-code for the 6309 (`docs/pcode.md`),
an assembler for it, and `prun`, which runs the program. All of it runs on a
CoCo 3 with a 6309, 512K and NitrOS-9 Level 2; and on the Mac or Linux.

On the CoCo, with `prun`, `pc`, `p7`, `p7asm`, `p7math` and `p7reals` in the
execution directory, all with the attributes e and pe:

    pc prog                            prog.pas compiled into prog
    prun prog                          run it

Here:

    tools/build.sh                     build all of it (needs Free Pascal, podman)
    build/p7 prog.pas prog.p           compile
    tools/pasm.py -l prog.p prog       assemble
    tools/test.sh [NAME ...]           compile here and run the tests in VCC
    tools/selftest.sh [FILE ...]       p7 and p7asm on the CoCo against those here
    tools/pctest.sh                    the command pc

`tools/release-pascal.sh FOLDER`, in the folder above, makes disks with all of this
and the programs in `examples/`.

`build.sh` leaves the CoCo's files in `build/`: `prun`, `pc`, `reals` (p7reals),
`mathlib.p` (p7math, with OS-9's line ends), `p7.pc` (p7) and `pasm.pc` (p7asm).

Works: all of ISO 7185, with conformant arrays (level 1). It passes the Pascal
Acceptance Test, which `tools/pat.sh` runs. It has 16-bit integers and 64-bit
reals; +, -, \*, /, sqrt, reading and writing are exactly rounded, and sin, cos,
exp, ln and arctan are within one unit in the last place. A file that the
program heading names is the one named on the command line
(`prun prog words.txt`); any other is temporary. `{$E+}` before the program
allows `reset(f, 'name')` and `rewrite(f, 'name')`.

There is a second way, for `crun`, the runner of C, ISLISP and xBase
(`../docs/one-runner.md` says why). It makes native code, 1.3 to 6 times as fast
in the programs measured; a few with many reals are a little slower. With `crun`,
`crunlib`, `cc`, `cc0`, `c2`, `c2n`, `c3` and `p7n` in the execution directory
and `p7lib` in the folder `CC` of /dd, /d0 or /d1:

    cc -n prog.pas                     prog.pas compiled into prog
    crun prog                          run it

Here, after `../c/tools/build.sh` and `tools/build.sh`:

    tools/rt.sh                        build p7lib, and p7n for the CoCo
    RUN=crun tools/test.sh             the tests, native; RUN=crunp in P-code
    RUN=crun tools/selftest.sh         p7n, c2n and c3 on the CoCo
    tools/cctest.sh                    the command cc with Pascal
    tools/random.sh 1 20               random programs on prun and crun

Not yet: Turbo Pascal's extensions. What is missing is refused when a program is
compiled or assembled.

There are two assemblers. `tools/pasm.py` is the first; `src/asm` is the one for
the CoCo, in Pascal, which works a routine at a time with files for the rest,
and makes the same program, byte for byte. A routine must fit in a page there,
7.5K; pasm.py cuts larger ones.

On the CoCo p7 has smaller tables, `src/sizes6309.pas`: 300 identifiers in scope
at once, names of 63 letters, and so on; a program beyond them is refused with
a message. Otherwise it makes the same P-code, byte for byte, which
`tools/selftest.sh` checks with every test program. `src/p7.calls` says how often
p7's routines call each other, `src/asm/pasm.calls` the assembler's; the assembler puts those that do so often in one
page. It is only for speed and may be out of date.

`lib/math.pas` has sin, cos, exp, ln and arctan, in Pascal; the assembler adds
what a program uses. To check the reals against exact results, 300 random
operations at a time:

    tools/realcheck.py make 1 300 in   then run tests/real/realops.pas with it
    tools/realcheck.py check in out

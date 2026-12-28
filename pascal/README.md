# Pascal: p7 for NitrOS-9

p7, an ISO 7185 Pascal compiler, for `crun`, the runner of C, ISLISP and xBase
(`../docs/one-runner.md` says why). It makes 6309 code, or on the disks for a 6809
that processor's. All of it runs on a CoCo 3 with 512K and NitrOS-9 Level 2.

The [reference manual](../docs/manuals/pascal/) describes the language, how each
error of the standard's list is treated, what the compiler decides, and all limits.

On the CoCo, with `crun`, `crunlib`, `pc`, `cc0`, `c2`, `c2n`, `c3` and `p7n` in the
execution directory, all with the attributes e and pe, and `p7lib` in the folder
`CC` of /dd, /d0 or /d1:

    pc prog                            prog.pas compiled into prog
    crun prog                          run it

`pc prog` is C's `c89 -n prog.pas`; `c89 prog.pas` makes P-code, smaller and slower.

Here, after `../c/tools/build.sh`:

    tools/build.sh                     build all for here (needs Free Pascal, podman)
    tools/rt.sh                        build pc, p7lib, and p7n for the CoCo
    RUN=crun tools/test.sh [NAME ...]  compile here and run the tests in VCC, native;
                                       RUN=crunp in P-code
    RUN=crun tools/selftest.sh         p7n, c2n and c3 on the CoCo against those here
    tools/pctest.sh, tools/cctest.sh   the commands pc and c89

`tools/release-pascal.sh FOLDER`, in the folder above, makes a disk with all of this
and the programs in `examples/`.

Works: all of ISO 7185, with conformant arrays (level 1). It passes the Pascal
Acceptance Test, which `tools/pat.sh` runs (`RUN=crun`; on a 6809 `RUN=crun9 CPU=9`). It has 16-bit integers and 64-bit
reals; +, -, \*, /, sqrt, reading and writing are exactly rounded, and sin, cos,
exp, ln and arctan are within one unit in the last place. A file that the
program heading names is the one named on the command line
(`crun prog words.txt`); any other is temporary. `{$E+}` before the program
allows `reset(f, 'name')` and `rewrite(f, 'name')`.

Not yet: Turbo Pascal's extensions. What is missing is refused when a program is
compiled or assembled.

## The older way: prun

Until os9lang 0.5 `pc` made a denser P-code of p7's own (`docs/pcode.md`) for another
runner, `prun`. It is on no disk any more, but stays here: a second generator and a
second runner find mistakes in the first. `tools/build.sh` makes `build/p7`, `prun`,
`reals`, `mathlib.p`, and for the CoCo `p7.pc` and `pasm.pc`.

    build/p7 prog.pas prog.p           compile
    tools/pasm.py -l prog.p prog       assemble, for prun
    tools/test.sh, tools/selftest.sh   the tests, without RUN: with prun
    tools/random.sh 1 20               random programs must do the same on prun and crun
    tools/errors.sh                    and every run-time error must say the same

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

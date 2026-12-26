# BASIC for NitrOS-9

QuickBASIC's language, compiled to P-code, for a CoCo 3 with a 6309 and NitrOS-9
Level 2. **Being built**: today it has INTEGER and SINGLE numbers, strings
and arrays, with their functions, `PRINT`, `INPUT`, `DATA`, `IF`, `SELECT CASE`, `FOR`,
`DO`, `WHILE`, `GOTO`, `GOSUB`, `ON`, `CONST`, `DIM` and `DEF FN`. LONG and DOUBLE come next.
[docs/design.md](docs/design.md) says where it is going, and how fast it is.

- `src/bc.pas` is the compiler, in our Pascal: it runs on the CoCo too.
- `engine/brun.asm` runs its programs. Most of it is shared with Pascal's `prun`,
  in `../engine/`. `engine/funcs.asm` is `SIN` and the rest, and
  `engine/strs.asm` the functions of strings, `INPUT` and `DATA`: a program that uses
  them has them in a page of its own.
- `../pascal/tools/pasm.py -B` assembles them, for now on another machine only.

`tools/build.sh` builds it, after Pascal. `tools/test.sh` runs the tests under
NitrOS-9 in the VCC emulator; `tools/selftest.sh` checks that the compiler writes
the same on the CoCo; `tools/single.sh` checks the arithmetic of SINGLE.
`tests/sng.py` and `tests/strs.py` make random programs, `tests/fn.py` measures the functions' errors.

    build/bc prog.bas prog.p
    python3 ../pascal/tools/pasm.py -B prog.p prog
    brun prog                      (on the CoCo)

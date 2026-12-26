# BASIC for NitrOS-9

QuickBASIC's language, compiled to P-code, for a CoCo 3 with a 6309 and NitrOS-9
Level 2. **Being built**: today it has whole numbers only, with `PRINT`, `IF`,
`SELECT CASE`, `FOR`, `DO`, `WHILE`, `GOTO`, `GOSUB`, `ON`, `CONST` and `DIM` of
variables. A name without a suffix is a SINGLE, which is not in yet, so begin a
program with `DEFINT A-Z`. [docs/design.md](docs/design.md) says where it is going.

- `src/bc.pas` is the compiler, in our Pascal: it runs on the CoCo too.
- `engine/brun.asm` runs its programs. Most of it is shared with Pascal's `prun`,
  in `../engine/`.
- `../pascal/tools/pasm.py -B` assembles them, for now on another machine only.

`tools/build.sh` builds it, after Pascal. `tools/test.sh` runs the tests under
NitrOS-9 in the VCC emulator; `tools/selftest.sh` checks that the compiler writes
the same on the CoCo; `tools/single.sh` checks the arithmetic of SINGLE.

    build/bc prog.bas prog.p
    python3 ../pascal/tools/pasm.py -B prog.p prog
    brun prog                      (on the CoCo)

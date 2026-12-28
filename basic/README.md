# BASIC for NitrOS-9

QuickBASIC's language, compiled to P-code, for a CoCo 3 with a 6309 (or a 6809:
`tools/build9.sh`, [what it costs](../docs/6809.md)) and NitrOS-9 Level 2. It compiles, assembles and runs on the CoCo itself. It has all four kinds of
numbers, strings and arrays, with their functions, `PRINT`, `INPUT`, `DATA`, `IF`,
`SELECT CASE`, `FOR`, `DO`, `WHILE`, `GOTO`, `GOSUB`, `ON`, `CONST`, `DIM`, `SUB`,
`FUNCTION`, `DEF FN`, `TYPE`, `STRING * n`, `ON ERROR`, files, `PRINT USING`. `basic` is for typing programs in and running them.
Graphics and sound: `SCREEN`, `COLOR`, `PALETTE`, `PSET`, `PRESET`, `POINT`, `LINE`,
`CIRCLE`, `PAINT`, `VIEW`, `WINDOW`, `PMAP`, `GET` and `PUT`, `DRAW`, `PALETTE USING`; and `SOUND` and `PLAY`.
Arrays can be larger than the 64K that a program has: they use the CoCo's other memory.
The [reference manual](../docs/manuals/basic/) describes every statement and function, and names what is not as in QBasic. [docs/design.md](docs/design.md) says where it is going, and how fast it is.

On the CoCo:

    bc prog                        (prog.bas into prog)
    brun prog

or `basic`, and there `LOAD prog`, `RUN`, `LIST`, lines with numbers, or statements without, as `PRINT X`; `CONT` after `STOP` or Break.

- `src/bc.pas` is the compiler, in our Pascal: it runs on the CoCo too.
- `src/asm/` is the assembler, `bcasm`, for the CoCo; `../pascal/tools/pasm.py -B` does
  the same elsewhere.
- `engine/brun.asm` runs the programs. Most of it is shared with Pascal's `prun`,
  in `../engine/`. The rest is in the file `brunlib`, of which a program loads what it
  uses: `engine/funcs.asm` is `SIN` and the like, `engine/strs.asm` the functions of
  strings, `INPUT` and `DATA`, `engine/dbls.asm` LONG and DOUBLE, `engine/files.asm`
  files, `engine/extra.asm` `PRINT USING`, `engine/graph.asm` and `engine/graph2.asm` graphics, `engine/music.asm` sound, with `engine/far.asm` for large arrays.
- The command `bc` is `engine/bc.asm`.

`../tools/release-basic.sh FOLDER` makes the disks. `tools/build.sh` builds it, after C, Pascal and `../pascal/tools/rt.sh`: `bc`, `bcasm` and `basic` are Pascal programs for C's `crun`. `tools/test.sh` runs the tests under
NitrOS-9 in the VCC emulator; `tools/selftest.sh` checks that the compiler and the
assembler write the same on the CoCo as here; `tools/bctest.sh` tries the command `bc`; `tools/pictest.sh` compares pictures; `tools/single.sh` checks the arithmetic of SINGLE;
`tools/pages.sh` finds which routines of `bc`, `bcasm` or `basic` should share a page of code. Those in `*.native` are native code.
For `basic` (`src/basic.pas` and `src/basic/`, put together with parts of `bc.pas`): `tools/basictest.sh` types commands, loads and runs the tests, and tries Break, on the CoCo; `tests/edits.py SEED SESSIONS FILE.bas ...` edits programs at random and
compares what its line compiler makes with `bc`; `tools/linetest.sh` does that on the CoCo; `LINES1=1 tools/test.sh` runs the tests
as that compiler makes them, and `MEM=1` from memory.
`tests/sng.py`, `strs.py`, `mix.py` (all kinds of numbers), `procs.py` (SUBs and FUNCTIONs), `recs.py` (records), `errs.py` (errors), `files.py` (files), `using.py` (`PRINT USING`) and `dbl.py` make random programs, `tests/fn.py` measures the functions' errors.

Elsewhere:

    build/bc prog.bas prog.p prog.q
    python3 ../pascal/tools/pasm.py -B prog.p prog.q prog
    brun prog                      (on the CoCo)

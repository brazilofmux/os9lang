# C for NitrOS-9

C, compiled to P-code, for a CoCo 3 with a 6309 and NitrOS-9 Level 2. Code can be larger than 64K.
[docs/design.md](docs/design.md) says where it is going, and how fast it is.

It has just begun: the compiler runs on the Mac, and what it makes runs on the CoCo. There is `int`, `char`, `long`, `unsigned`,
pointers, arrays, `struct`, `union`, `enum`, `typedef`, values in declarations, functions (also with `struct`
as argument and result, and with `...`) and all statements. Not there yet: `float`, `double`, `switch` with a `long`,
the preprocessor (lines with `#` are skipped), and the library: only `putchar`, `getchar` and `exit`.

- `src/c1.c` is the compiler, written in the C that it is to compile.
- `engine/crun.asm` is what runs the program; `engine/pcode.txt` lists its instructions. It shares `../engine/`.
- `tools/build.sh` builds both, `tools/test.sh` runs the tests under NitrOS-9 in VCC.
- `../pascal/tools/pasm.py -C prog.p prog` assembles what `c1 prog.c prog.p` writes.

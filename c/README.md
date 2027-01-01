# C for NitrOS-9

C, compiled to P-code, for a CoCo 3 with a 6309 and NitrOS-9 Level 2. Code can be larger than 64K.
The [reference manual](../docs/manuals/c/) describes the language, the library and every message, and names what is not as in the standard. [docs/design.md](docs/design.md) says where it is going, and how fast it is.

The compiler runs on the CoCo, and compiles itself there; it also runs on the Mac. There is `int`, `char`, `long`, `unsigned`, `float`, `double`, pointers,
arrays, `struct`, bit fields, `union`, `enum`, `typedef`, all statements, the preprocessor, and programs of several files.

The library has `stdio.h` (with `printf` and `scanf`), `stdlib.h`, `string.h`, `ctype.h`, `stdarg.h`, `stddef.h`, `limits.h`, `errno.h`, `assert.h`, `setjmp.h`,
`math.h`, `float.h`, `graph.h` for pictures and `sound.h` for tones and tunes, `far.h` for memory outside the 64K, in blocks of 8K, `time.h`, and `os9.h` for the system's own calls and some helpers: is a key waiting, sleep, blocks of memory, Break as a flag. Not there yet: `signal.h`, `locale.h`.

    tools/build.sh
    tools/cc.sh hello.c              makes hello; on the CoCo: crun hello

On the CoCo itself, with the disk that `../tools/release-c.sh` makes ([disk.txt](disk.txt) is its readme):

    c89 hello.c
    crun hello

`c89 -g` checks each pointer before it is used, the index of an array whose size is known, and that `+ - * ++ --` of `int` do not overflow; an error says in which file and line. `c89 -n` makes native code: 2 to 4 times as fast in loops, and about 1.3 times as large. It can be chosen for each function (`-f list`), and the two kinds call each
other. The compiler itself is native code.

- `src/c1.c` is the compiler, `c2.c` the assembler, `native.c` the part of it that makes native code (then it is `c2n`), `c3.c` the linker, `cc0.c` the command `c89`: all in the C that they compile.
- `engine/crun.asm` is what runs the program; `engine/pcode.txt` lists its instructions. It shares `../engine/`. `engine/crunlib.asm` is the arithmetic of `double`
  and what `math.h` needs: a file `crunlib` beside `crun`, read only for a program that needs it.
- `lib/` and `include/` are the library.
- `tools/build.sh` builds all three, `tools/test.sh` runs the tests under NitrOS-9 in VCC (`NATIVE=1`: in native code, `CHECK=1`: with `-g`), `tools/cctest.sh` tests `c89` there; with `self`, it compiles itself.
- `tools/cc.sh prog.c fast.asm` also takes functions in assembler, for the loops that must be fast: `tools/asm.py` makes an object file of them, which `c89` on the CoCo links as well. Chapter 19 of the manual
  describes it; `tools/asmtest.sh` tests what it says of mistakes. It needs `lwasm`, or podman with a container that has it (`ASM_IMAGE`).
- `tools/pictest.sh` compares pictures: what the emulated CoCo 3 shows with what the same drawing code makes on the Mac (`pictures/`, `tools/gmodel.c`).
- `tools/randomc.py`, `randomreal.py`, `randompp.py` and `randomprintf.py` make random programs to compare with `clang`.
- `tools/pages.sh` looks for the best way to put the compiler's functions into pages: `src/*.pages`.
- `c89 prog.pas` compiles a Pascal program, with `p7n` in the place of `c1`: `../pascal/README.md`.
- `../pascal/tools/pasm.py -C` does what `c2` and `c3` do, to check them.

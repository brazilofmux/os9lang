# C for NitrOS-9

C, compiled to P-code, for a CoCo 3 with a 6309 and NitrOS-9 Level 2. Code can be larger than 64K.
[docs/design.md](docs/design.md) says where it is going, and how fast it is.

The compiler still runs on the Mac, what it makes runs on the CoCo. There is `int`, `char`, `long`, `unsigned`, pointers, arrays, `struct`,
`union`, `enum`, `typedef`, all statements, the preprocessor, and programs of several files. Not there yet: `float`, `double`, `switch` with
a `long`, bit fields.

The library has `stdio.h` (with `printf` and `scanf`), `stdlib.h`, `string.h`, `ctype.h`, `stdarg.h`, `stddef.h`, `limits.h`, `errno.h`, `assert.h`, `setjmp.h`,
and `os9.h` for the system's own calls. Not there yet: `math.h`, `float.h`, `time.h`, `signal.h`, `locale.h`; `__DATE__` and `__TIME__`.

    tools/build.sh
    tools/cc.sh hello.c              makes hello; on the CoCo: crun hello

- `src/c1.c` is the compiler, written in the C that it compiles.
- `engine/crun.asm` is what runs the program; `engine/pcode.txt` lists its instructions. It shares `../engine/`.
- `lib/` and `include/` are the library.
- `tools/build.sh` builds all three, `tools/test.sh` runs the tests under NitrOS-9 in VCC.
- `../pascal/tools/pasm.py -C` assembles and links.

# A C for NitrOS-9: design

Proposed 2026-12-26, nothing built yet. Figures were measured in VCC; one marked "guess" was not.

## What it is for

C for a CoCo 3 with a 6309 and NitrOS-9 Level 2, for programs with more code than fits in 64K. It
compiles on the CoCo itself, and can compile itself there.

## P-code or native code

Three small programs, in C with `cmoc` (native 6809 code) and in our Pascal, whose P-code C's would be like:

| | native | P-code | | native | P-code |
|---|---|---|---|---|---|
| sieve, 10 times | 12.2 s | 49.8 s | | 170 bytes | 143 bytes |
| 8 queens, 3 times | 4.6 s | 15.2 s | | 430 bytes | 330 bytes |
| counting words, 200K of text | 12.9 s | 62.0 s | | 219 bytes | 208 bytes |

- P-code is 3 to 5 times slower. Pascal checks each index, and C will not. BASIC, whose loops have
  instructions of their own, does such a sieve in 24 s. So the aim is 2 to 3 times (a guess).
- P-code is only 5 to 25% smaller. **What it is good for is not size but paging:** code is outside the 64K, in
  pages that the engine maps as they are needed, and nobody has to think of it.
- Native code could be paged in the same way, by calls through the engine. So P-code first, for everything; later perhaps a function can be marked to become
  native code, as Microsoft's C could mix the two. The files and calls are to leave room for that.

## The language

- ANSI C, that of 1989, with old-style function definitions, so that sources for OS-9's own C compile. Also `//`, and
  declarations between statements.
- `char` 8 bits and signed, `short` and `int` 16, `long` 32, pointers 16. OS-9's C has the same.
- `float` and `double` are BASIC's SINGLE and DOUBLE, with their arithmetic. `long double` is `double`.
- All of: `struct` and `union` by value, bit fields, `switch`, `goto`, pointers to functions, `...`, initializers.
- Left out at first: wide characters, locales, trigraphs.

## Memory

- Code is in pages, as Pascal's and BASIC's. Data, strings, heap and stack share the program's own memory, at most
  40K. A string constant must be there, as a pointer to it may be kept.
- A pointer to a function is the address of three bytes in the data: its page and its place. Only functions whose
  address is taken have them.
- Overflow is silent, as C programs expect. A full stack is always an error. Addresses below the program's data are the
  engine's own, so a write through a null pointer would ruin it: the switch `-c` compiles checks for that, for each
  pointer, with the line's number in the message.

## Calls

The frame is BASIC's. Arguments are pushed from the last to the first, so the first has a fixed place, as
`...` needs; `int` and smaller take a word. The routine called takes them away; where it is `...`, the caller does. A `struct` as a result goes
to a place that the caller gives.

## How it is built

    cc prog.c          c1 compiles, c2 assembles and links: prog
    crun prog

- **The engine, `crun`,** has the shared core in `engine/`, and C's own instructions: characters with a sign,
  unsigned comparisons and division, shifts, `long`, `*p++`, copying a `struct`, calls by pointer. It leaves out what BASIC and Pascal need for themselves. At
  most 7,680 bytes, 128 instructions, as theirs.
- **The numbers** are those that `brunlib` has, assembled for `crun` in a file `crunlib`, and loaded only if a program needs them.
- **The compiler, `c1`,** is written in C, the C that it compiles. On the Mac `clang` compiles it, with all its checks on. It reads the
  source once, preprocessing as it goes, and has one function in memory at a time.
- **The assembler and linker, `c2`,** comes from the assembler that we have, whose fusing and page layout stay. It takes several files, so a program can be compiled in parts, and
  the library is such a file: only functions that are reached go into the program.
- **The library** is in C, but for what must be fast (`memcpy`, `strlen`, ...) or calls OS-9. `stdio.h`, `stdlib.h`, `string.h`, `ctype.h`, `math.h`, `setjmp.h`,
  `stdarg.h`, `limits.h`, `float.h`, `errno.h`, `signal.h`, `time.h`, and `os9.h` for the system's calls.

## Is it right

- `cmoc` has 16-bit `int`s and makes programs for the same machine: a second opinion for `int` and `long`. On the Mac `clang` is one, for programs that convert to 16 bits
  where it matters. Random programs for both, as for BASIC.
- **It compiles itself** on the CoCo, and the result is the same, byte for byte, as that from the Mac.
- Each test also with `-c`.

## Steps

Each ends with something that runs on the CoCo.

1. `crun` with `int`, `char`, pointers, arrays, functions, all statements; `c1` for these; `c2` from the assembler that we have. Then time the three
   programs above, and change the instructions until the figures are good, before the rest is built on them.
2. `struct`, `union`, `enum`, `typedef`, initializers, `unsigned`, `long`, pointers to functions, `...`.
3. The preprocessor, several files, the library with `stdio`.
4. `c1` compiles itself, on the CoCo. A disk.
5. `float`, `double`, `math.h`; bit fields.
6. `-c`, and errors with the source's line.
7. Perhaps: native functions; BASIC's graphics and sound as a library.

# A C for NitrOS-9: design

Decided 2026-12-26. Steps 1 to 5 are built. Figures were measured in VCC; one marked "guess" was not.

## What it is for

C for a CoCo 3 with a 6309 and NitrOS-9 Level 2, for programs with more code than fits in 64K. It
compiles on the CoCo itself, and can compile itself there.

## P-code or native code

Small programs, in C with `cmoc` (native 6809 code), in our Pascal, and with ours after step 1:

| | native | Pascal | ours | | native | Pascal | ours |
|---|---|---|---|---|---|---|---|
| sieve, 10 times | 12.2 s | 49.8 s | 29.2 s | | 170 bytes | 143 bytes | 91 bytes |
| 8 queens, 3 times | 4.6 s | 15.2 s | 11.2 s | | 430 bytes | 330 bytes | 190 bytes |
| counting words, 200K of text | 12.9 s | 62.0 s | 38.0 s | | 219 bytes | 208 bytes | 137 bytes |
| `fib(20)`, and strings by pointers | 4.5 s | | 12.5 s | | | | |

- So P-code is 2.4 to 3 times slower than native code, and takes about half its room.
- What it is best for is paging: code is outside the 64K, in pages that the engine maps as they are needed, and nobody has to think of it.
- Native code could be paged in the same way, by calls through the engine. So P-code first, for everything; later perhaps a function can be marked to become
  native code, as Microsoft's C could mix the two. The files and calls are to leave room for that.

### Native functions

`c2n` is `c2` with another back end, `src/native.c`: it makes 6309 code instead of P-code, of all functions (`c89 -n`) or of those that a list names (`-f`).

- **Registers and stack are as P-code has them:** D the top, S the rest, U the frame. So native code can have any P-code instruction done in place, by a `jsr`
  of 2 bytes to `crun`, the instruction, and `nat`, which goes back. That is how calls, `long`, `float` and `double` work, and it is why there is nothing in C
  that `c2n` cannot translate.
- **Calls are P-code's.** What a call comes back to is `nat`, so neither side has to know what the other is. The library is P-code; in native code the
  compiler would not be faster by it.
- **In the same page the call is shorter.** A native function has a second beginning, for native code only, which makes the frame itself. `c3`, which knows
  what is in one page, puts `pshs d` and `lbsr` in place of the call by way of `crun`; both take 5 bytes.
- It translates one P-code instruction after another, and remembers which local variable is in D or X, whether the flags are right, and an operand or an
  address that need not go by way of the stack.
- A function that would be too large for a page in native code stays P-code.

Seconds for the whole program, of which starting it is about 0.9:

| | P-code | native | `cmoc` |
|---|---|---|---|
| sieve, 10 times | 29.3 | 9.6 | 12.2 |
| counting words, 200K | 38.2 | 9.1 | 12.9 |
| 8 queens, 3 times | 11.4 | 4.0 | 4.8 |
| `fib(23)`, almost only calls | 15.8 | 9.2 | 8.4 |

By hand, the sieve came to 8.4 with a variable in Y: that is not done.

### Checking pointers

With `-g`, `c1` writes `chk` after each address that a pointer or an index gave, before something is taken from there or put there, and before a call by a
pointer. It is right from `$0200` (below are the engine's variables and its jump table) to the end of the heap, and from S to the top of memory. So these are
found: a null pointer, also with an offset of up to 511; most that were never set; and one to a variable of a function that has ended, as long as no other call
has taken the place. Not found by this: an index that is too large but still in the program's memory (see below), and memory that was given back by `free`.

Since 2026-12-27 `-g` also finds:

- An index that is not in its array, if the array's size is known there (`rng`): not through a pointer, nor a parameter. `&a[n]` with n the number of elements is allowed, as C says; so is the constant
  index n, which is not found. An array of one element is not checked: at the end of a struct it often stands for more.
- `int` sums that do not fit: `+ - *`, the sign, `+=` and the like, `++` and `--` (`addv subv mulv negv`). `unsigned` and `long` wrap as ever, and so does what is worked out while compiling.
  A program that wants `int` to wrap must use `unsigned`, or no `-g`.

This costs about half as much time again as P-code (sieve 63.8 seconds for 41.5, 8 queens 21.8 for 14.7), but little in native code (24.4 for 22.9, 9.8 for 9.2): there the check is done in place. The first program
in which it found something was `c2n`. All of the compiler, compiled with `-g`, compiles itself.

The library is not compiled with `-g`. Instead `c1` checks the pointers that its functions are given, for those that take no null pointer (`takers` in
`c1.c`): `fgetc(f)` after an `fopen` that failed is the most frequent mistake of all.

Seconds, without and with `-g`:

| | P-code | | native | |
|---|---|---|---|---|
| sieve | 29.3 | 41.4 | 9.6 | 22.8 |
| counting words | 38.2 | 52.4 | 9.1 | 30.3 |
| 8 queens | 11.4 | 14.6 | 4.0 | 9.1 |

An error's line is found in a table at the end of the program's file: page, place, line. An entry whose line has bit 15 says which file the next ones are
in; the files' names come after the messages. A program without such entries, from before, has no name in its message.

### Changing pages

`F$ClrBlk` and `F$MapBlk` for one change of page cost some thousands of cycles: when `c1` compiled `c2.c`, NitrOS-9 had half of the time. So `crun` does it
itself (`setpage` in `../engine/start.asm`): with interrupts masked it writes the block's number into the process descriptor, which is in that window for a
moment, and into the MMU's register. That made `c1` a quarter faster.

Most calls go to a page that is in a window already. `setpage` looked for it among the windows and saved four registers; now `PMAP` has a byte for each page,
where it is, and a call or a return that finds it there does not go through `setpage` at all. `c89 -n` takes 9 to 10% less time for `c1.c` and `c2.c`, ISLISP 13 to 20%.

**A function in every page.** What `c3 -p`'s list names before its first "page" goes into each page, at its beginning: small native functions, so that native
code reaches them by the short call. ISLISP has three, 300 bytes (`../../islisp/src/fetch.asm`).

It relies on where NitrOS-9 Level 2 keeps this. `fastmap` checks it when a program starts: the descriptor must have our process's number and the same 8 blocks
as the MMU. If not, `crun` goes on asking the system, as Pascal's and BASIC's engines do. With `SLOWMAP` defined it always does, for testing.

## The language

- ANSI C, that of 1989, with old-style function definitions, so that sources for OS-9's own C compile. Also `//`, and
  declarations between statements.
- `char` 8 bits and signed, `short` and `int` 16, `long` 32, pointers 16. OS-9's C has the same.
- `float` and `double` are IEEE's, and each result is rounded as IEEE wants. But there is no infinity and no -0: a result that is too large stops the program,
  as division by 0 does. The functions of `math.h` set `errno` instead. `long double` is `double`.
- Bit fields are in units of 16 bits, the lowest bits first; an `int` field has a sign.
- All of: `struct` and `union` by value, bit fields, `switch`, `goto`, pointers to functions, `...`, initializers.
- A line ends with 13 in OS-9, so that is `'\n'`, as in its own C; `'\r'` is 10.
- Values in braces must be constants, also for a variable inside a function, as in the C of 1989.
- Left out at first: wide characters, locales, trigraphs.
- `const` is enforced since the manual was written (2026-12-28): nothing `const` is changed, and a pointer to it does not go into one to something that is not. A
  type has it as a bit of its own, so `const char` and `char` are two types which `bare` makes one. `volatile` is read and forgotten.
- The [manual](../../docs/manuals/c/) says all this for the one who uses it. Its examples run on both processors, and in `clang -std=c89` (`tools/manual.py referee c`),
  which also has to refuse what `c1` refuses.
- `c1` nearly fills its memory when it compiles itself: some 560 bytes were left then. Names that are not needed any more after a function are used again (`bury`).

## Memory

- Code is in pages, as Pascal's and BASIC's. Data, strings, heap and stack share the program's own memory, at most
  40K. A string constant must be there, as a pointer to it may be kept.
- A pointer to a function is the address of three bytes in the data: its page and its place. Only functions whose
  address is taken have them.
- Overflow is silent, as C programs expect. A full stack is always an error. Addresses below the program's data are the
  engine's own, so a write through a null pointer would ruin it: `c89 -g` compiles checks for that, see below.

## Calls

A frame has 6 bytes besides the arguments and variables: the caller's page and where that was mapped, its next instruction,
and its frame. If the page is still there, the return needs nothing else. Arguments are pushed from the last to the first, so the first has a fixed place, as
`...` needs; `int` and smaller take a word. The byte after a call says how much they take, and the return takes them away:
the caller knows, so it is the same with `...` and with old-style functions. A `struct` as a result goes
to a place that the caller gives.

## Instructions

- What is stored is worked out first, then the address, so there is nothing to swap.
- A loop's test is at its end, and before the loop once more if it is cheap. So `i++` and the test `i < n` or `i < 100` become one instruction.
- A jump is a byte; 0 there says that a word follows, for one that is far.
- 126 of the 128 are used. One of them, `lop`, takes a second byte, for what is seldom needed: all that is for `long`, whose high word is in D and the low one under it. `engine/pcode.txt` has them; `fusec` in `../pascal/tools/pasm.py` makes many of them from what `c1` writes.

## How it is built

    c89 prog.c         c1 compiles, c2 assembles, c3 links: prog
    crun prog

- **The engine, `crun`,** has the shared core in `engine/`, and C's own instructions: characters with a sign,
  unsigned comparisons and division, shifts, `long`, `*p++`, copying a `struct`, calls by pointer. It leaves out what BASIC and Pascal need for themselves. At
  most 7,680 bytes, 128 instructions, as theirs.
- **The numbers:** `float`'s arithmetic is in `crun`, `double`'s and the functions in a file of its own, `crunlib` (6K). It is one more page of the program, read only
  if the program needs it. Both share their sources with BASIC.
- **The compiler, `c1`,** is written in C, the C that it compiles. On the Mac `clang` compiles it, with all its checks on. It reads the
  source once, preprocessing as it goes, and has one function in memory at a time.
- **The assembler, `c2`,** takes out what cannot be reached and makes one instruction of two or three, a function at a time. It writes `prog.o`.
- **The linker, `c3`,** puts such files and the library together. Only functions that are reached go into the program. Both are in C, too.
- `../pascal/tools/pasm.py -C` does the work of `c2` and `c3` in Python, from text that `c1 -S` writes. The tests check that both ways give the same
  program, byte for byte.
- **The command `c89`** starts `cc0`, in C as well, which runs the three and deletes what was between them.
- **The library** is in C, but for what must be fast (`memcpy`, `strlen`, ...) or calls OS-9. `stdio.h`, `stdlib.h`, `string.h`, `ctype.h`, `math.h`, `setjmp.h`,
  `stdarg.h`, `limits.h`, `float.h`, `errno.h`, `time.h`, and `os9.h` for the system's calls. `signal.h` is still missing: a signal can come in the middle of one of `crun`'s instructions,
  where no C function can be called. `_catch` in `os9.h` counts signals in a variable instead; that is what ISLISP and xBase do with Break.

## Several files, and the library

- `c1` writes for each file which names others can use, and which it needs. The assembler puts files together; a library is several such files in one, and
  only the functions and variables that are used go into the program. A program may have its own function in place of one of the library's.
- The engine has what must be fast: `fputc` and `fgetc`, `strlen`, `strcpy`, `memcpy` and the like, `setjmp`, and `_os9` for the system's calls. The rest of `lib/` is C.
- `time.h` has no time zones: `gmtime` is `localtime`. The time goes from 1970 to 2105, as `time_t` is an `unsigned long`. `clock` counts 60ths of a second that went by, whoever used them.
- A terminal gets a line at a time, a file 256 bytes. What waits for standard output is written before something is read.
- "hello, world" with `printf` is 2K; `printf` itself is 1.2K. A `sprintf` with a number and a string takes 10 ms.
- `rename` and `system` run the shell. `getenv` knows nothing, as OS-9 has no such thing.

## Compiling on the CoCo

| in VCC, seconds | source | `c1` | `c2` | or `c2n` | `c3` |
|---|---|---|---|---|---|
| `c2.c` | 28K | 69 | 24 | 57 | 14 |
| `c1.c` | 107K | 157 | 84 | 174 | 41 |

This is the compiler in native code. As P-code it took 329, 196 and 58 seconds for `c1.c`.

- `c1` has about 25K for names, types and expressions, and needs 23K for its own source. A constant of an `enum` takes no room but its name's. Types made in a block go with it, functions that look alike share a type,
  and what an expression needs goes with the statement.
- With 40K of data there are only two windows for code, and `c1` has ten (native, 2026-12-28). `src/c1.pages` says which functions share one, found by `tools/pages.sh`:
  without it the native `c1` was slower than P-code. `c3 -p` takes such a list for any program.
- A function must fit in a page of 7,680 bytes. `pasm.py` can divide one; `c2` cannot yet.
- `c3` goes through a library four times. It keeps copies of the sectors that it read in the memory that `malloc` has not given out yet; if `malloc` wants it, they are gone. For a small
  Pascal program 66 sectors are read instead of 119, which should matter more with a real drive than in the emulator.
- `c2` has all of a function in memory, 9 bytes for each instruction: the line is kept in 13 bits, 5 of them beside the flags, and the labels in a list by their places. What memory is left
  is for them: some 2,000 instructions in 40K. If they are too few `c2 -r` ends with 3, and `c89` calls it again with 48K, for some 3,000; only one window for code is left then, so it is slower.

## Floating point

A `float` is on the stack as it is in memory, 4 bytes, and is loaded, stored and passed as a `long` is; a `double` is 8 bytes. As in BASIC the work is
done with more bits than are kept.

| cycles, with loads and store | `float` | `double` | | | `float` | `double` |
|---|---|---|---|---|---|---|
| `x = y + z` | 970 | 2,800 | | `x = k`, an `int` | 610 | 1,900 |
| `x = y - z` | 1,100 | 3,100 | | `k = x` | 500 | 1,200 |
| `x = y * z` | 1,300 | 4,600 | | `x = sqrt(y)` | 14,800 | 13,100 |
| `x = y / z` | 2,000 | 6,200 | | `x = sin(y)` | 21,400 | 19,600 |
| `x = y < z` | 820 | 1,300 | | `x = exp(y)` | 27,600 | 25,800 |

- So `float` is 2.5 to 3.5 times faster than `double`, but a function of `math.h` takes a `double`, as C wants, and has to change it.
- `printf` needs 1K more for numbers with a point, and `scanf` some, too. Both parts are linked in only if something else in the program has a `float` or a `double`.

## Graphics and sound

`lib/graph.c` draws, in C: what is cut off at the edges, a line's steps, ellipses, filling, images. Below it is one routine in machine code, `lib/gfx.asm`:
a dot, a box, a run of a line, a row read or written, half a wave of sound. It is a native function like those that `c2n` makes, so `c3` puts it into
a page of the program (1.8K), only if it is used, and `crun` knows nothing of it. The screen's memory is mapped where another page of code was, with interrupts
off, for a row at a time. A program of a single page has no other: then its page is mapped a second time.

`graph.c` and `sound.c` are native code in every program. Measured in the emulator, called from P-code, 320 x 200 with 16 colours:

| | ms | | ms |
|---|---|---|---|
| a dot | 1.1 | the whole screen | 180 |
| a line of 320 dots | 28 | an ellipse of 180 x 140 | 220 |
| | | the same, filled | 280 |

- `crun` shows the text window before it reports an error: else the message stays behind the picture, and once something is written there NitrOS-9 does not
  show that window again when the program ends. With this `crun` was full: 7,680 bytes. (Not since the finding of lines went to `crunlib`'s file.)
- **Sound** is as BASIC's (`../../basic/docs/design.md`): the program measures once how much time the clock's interrupts leave. 18 tones from 65 to 9,000 Hz were
  within 11 cents (hundredths of a semitone), and a tune of 6.3 seconds was 0.4% too long. The twelve pitches are divided once and then shifted: with three `long` divisions for each note eighths came
  6 ms late.
- `tools/pictest.sh`: 15 pictures, dot for dot as the Mac draws them, and 96 more at random, as P-code and as native code (2026-12-26). The last of the 200 rows
  cannot be compared: a CoCo 3 does not show it.

**The library** has a directory now: each file's names, and which others it needs. `c3` had a table of all the library's functions, and with these it was too
large for `c1` to be linked on the CoCo. Now it opens the tables only of the files that the program needs. A small program is linked in 3.3 seconds instead of 4.2.

## Which `crun` runs which program

One `crun` serves C, ISLISP and xBase, and disks get mixed. So the fourth byte of a program is a version, `FVER` in `engine/defs.asm`:

- `3` is C 0.1 to 0.5, ISLISP 0.1 and 0.2, xBase 0.1; `4` is xBase 0.1 and 0.2 on the common disks 0.1 to 0.3, with their C and ISLISP; `5` has the checks of sums and indexes.
- The third byte is `P`, or `9` for a program made with a 6809's library; each processor's `crun` runs only its own (`../../docs/6809.md`).
- `crun` runs programs of its own version and of those before; for a later one it says "needs a newer crun". The ones up to 0.5 take only `3` and call the others no program.
- `crunlib` begins with a number, too, `LIBVER`, and must be the one that `crun` was built with: else "needs its crunlib". It has not changed since C 0.2. Behind its page the file has what finds an error's line (`crunerr.asm`, with `FVER`); with an older
  `crunlib` a program runs, but an error is only "run-time error".
- `tools/versions.py` keeps this true: the build stops if the instructions, the layout of memory or `crunlib` are others than `engine/versions.txt` has for these numbers. Instructions are only added at the end.
- Programs from all the C disks, ISLISP 0.2 and xBase 0.1 were run with this `crun`. **ISLISP 0.1 does not work** with a `crun` later than that on its own disk: it takes a window without telling `crun`, which has a table of them since C 0.5. Use ISLISP 0.2.

## Is it right

- `cmoc` has 16-bit `int`s and makes programs for the same machine: a second opinion for `int` and `long`. On the Mac `clang` is one, for programs that convert to 16 bits
  where it matters. Random programs for both, as for BASIC.
- `switch` with a `long` has no instruction of its own: `caseq` first with the high words, one for each that there is, and where that jumps, with the low ones.
- **It compiles itself** on the CoCo, and the result is the same, byte for byte, as that from the Mac.
- **Native code** runs all the tests (`NATIVE=1 tools/test.sh`; 2: with the library in native code, too), 294 random programs and 22 with floating point,
  all right (2026-12-26). The compiler as native code makes the same files as the one on the Mac.
- `tools/randompp.py` compares the preprocessor with `clang`'s, for random macros; `tools/randomprintf.py` makes random formats.
- `tools/randomreal.py` makes random programs with `float` and `double`: arithmetic and changes of type, compared bit by bit, also below the smallest normal number;
  numbers as text, both ways; `math.h`. 24, 10 and 10 programs after the last change of the arithmetic, all as from `clang` (2026-12-26).
- Each test also with `-g` (`CHECK=1 tools/test.sh`), as P-code and as native code: what is allowed must go on working. So does the compiler compiled with
  `-g`, which compiles itself.
- `tools/randomc.py` writes a random program and works out what it must print. With step 2 they have `long`, values in declarations, and `struct` as argument and result:
  590 with one page of code and 9 with 2 to 4 are all right (2026-12-26), and 114 with `switch` with a `long` (2026-12-27).

## Steps

Each ends with something that runs on the CoCo.

1. **Done.** `crun` with `int`, `char`, pointers, arrays, functions, all statements; `c1` for these; `c2` from the assembler that we have. Then time the three
   programs above, and change the instructions until the figures are good, before the rest is built on them. Also done: `struct`, `union`, `enum`,
   `typedef`, `unsigned`, pointers to functions.
2. **Done.** Initializers, `long`, `struct` as argument and result, `...`, `extern` in a block.
3. **Done.** The preprocessor, several files, the library with `stdio`.
4. **Done.** `c1` compiles itself, on the CoCo; so do `c2`, `c3` and `cc0`. The disk: `../tools/release-c.sh`.
5. **Done.** `float`, `double`, `math.h`; bit fields.
6. **Done.** Checks of pointers (`c89 -g`), and errors with the source's file and line.
7. Native functions: **done**. Variables in registers were measured and left out (2026-12-27). All cycles of a run were counted, and those of native
   instructions that read or write a variable in the frame are the most that there is to gain: `sieve` 49 %, `queens` 24 %, but `c2` 8 %, `c1` 7 %, `words` 6 %,
   ISLISP 4 %, xBase 3 %. Only a part of it can be had: `tfr` takes time, too, and each call would have to save the registers.
8. **Done.** Graphics and sound: `graph.h`, `sound.h`.

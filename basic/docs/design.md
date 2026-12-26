# A BASIC for NitrOS-9: design

Decided 2026-12-25. Built so far: step 1, and the arithmetic of SINGLE. Cycles were measured in VCC; a figure
marked "guess" was not.

## What it is for

A BASIC that we control, for a CoCo 3 with a 6309 and NitrOS-9 Level 2:
QuickBASIC's language, compiled to P-code, with programs that may be larger than
64K. BASIC09 is what it has to be better than, in speed and in room.

## The language

What QBasic 1.1 loads, less what the machine has no use for:

- line numbers optional, and labels; `SUB` and `FUNCTION`; block `IF`, `SELECT
  CASE`, `DO`, `WHILE`, `FOR`; `GOSUB`, `ON GOTO`; `DATA`; `TYPE`; `CONST`
- types INTEGER `%`, LONG `&`, SINGLE `!` (or no suffix), DOUBLE `#`, STRING `$`
- `PRINT USING`, files, `ON ERROR` and `RESUME`

Old line-numbered programs that QBasic takes run as they are. A program is
typed before it runs, so there are no names or types to look up then.

Why not BASIC09's language: NitrOS-9 has BASIC09 already. Why not Color BASIC's:
two-letter names, one type of number and no procedures are what made it small,
and slow. And for QuickBASIC's we have what tells right from wrong: an
interpreter of our own, held to QBasic 1.1 program by program, and the NBS
Minimal BASIC tests.

## Numbers

|  | BASIC09 | our engine today |
|---|---|---|
| a turn of a FOR loop | 221 cycles | 81 |
| integer add and store | 280 | 90 |
| real add and store | 540 to 760 (40 bits) | 2,050 (64 bits) |
| real multiply and store | 1,050 | 3,150 |
| real divide and store | 2,950 | 10,600 |

INTEGER will be about three times as fast as BASIC09's. But a name without a
suffix is a SINGLE, so most BASIC programs live on real numbers, and Pascal's
64-bit ones would make them three times slower than BASIC09. So:

- **SINGLE gets arithmetic of its own.** On the stack a SINGLE has a 32-bit
  mantissa, which the 6309 holds in Q. The bits that do not fit are kept as one
  "there was more" bit, so that `C = A + B` stores exactly what QBasic stores.
  It is built, `engine/single.asm`. With two loads and a store: 565 cycles to
  add, 636 to subtract, 742 to multiply, 804 to divide, for one pair of numbers;
  the engine's dispatch comes on top (guess: 120).
- **SIN, EXP and the rest:** BASIC09 has CORDIC, which suits a 6809, where a
  shift is cheap and only 8 by 8 bits can be multiplied. The 6309 multiplies 16 by
  16. We time a polynomial and CORDIC, and take the faster that is accurate.
- **The price:** QBasic does whole expressions in 80 bits. In a long expression
  of SINGLEs our seventh digit can differ. `X + 1 - X` with X = 16777216 is 1 in
  QBasic; with 32 bits it still is, but with X = 2^32 it is not.
- DOUBLE uses Pascal's reals, which are exactly rounded. An expression with a
  DOUBLE or a LONG in it is done in DOUBLE where QBasic's rules say so.
- LONG is 32 bits, with overflow checked, as INTEGER is.

## Strings, arrays, memory

A process has 64K: the engine 8K, two windows of 8K for code, and 40K for the
program's own data.

- A string is a length and an address, 4 bytes, and its characters in a string
  space. When that is full it is packed. A string can have 32,767 characters, if
  there is room.
- Arrays are reached through a descriptor. At first they are in the 40K. Later
  a large one goes in blocks of its own outside the 64K, with a window to it,
  and no program changes. That is how one program comes to use 512K, or 2MB.
- Code is in pages outside the 64K, as Pascal's is.

## How it is built

- **The engine, `brun`,** has the core of Pascal's `prun` (dispatch, calls, pages,
  integers, frames, the heap, files) and its own instructions for the rest, for
  sets, records and the like have no use here and all 128 codes are nearly
  used. The core is in `engine/` at the top, and both include it.
- **It must stay within 8K,** as one byte more costs a window. What runs seldom
  is not in it: `PRINT USING`, `INPUT`, `VAL`, `STR$` of a DOUBLE and the functions
  are written in our Pascal, and are pages of P-code like the program's own.
- **The compiler** is written in our Pascal, so it runs on the Mac and on the
  CoCo from the start, as p7 does. It reads the program twice: for the names of
  procedures, labels, types and constants, then to compile. It writes the same
  P-code text, so the assembler we have does the rest, with another table.
- **`bc prog`** compiles and assembles `prog.bas`, and `brun prog` runs it.

## Typing programs in

A BASIC should answer. The second half of the work is `basic`, where you type
lines, and `RUN`. At the speed of p7, five lines a second, a program of 160 lines
would take half a minute at each `RUN`. So a line is compiled when it is entered,
and `RUN` only joins the lines and finds the labels. For that:

- the code of a statement must depend on nothing but the table of names;
- when a `DIM`, `TYPE` or `DEFINT` changes, the lines that use the name are done
  again;
- the text, the code and the compiler are all in pages outside the 64K.

The compiler keeps to the first rule from the first day, so that it need not be
written twice.

## OS-9

`CLS`, `LOCATE` and `COLOR` go to the window as its codes. `SHELL`, `CHDIR`,
`KILL`, `NAME`, `COMMAND$` and `INKEY$` are system calls. Files are OS-9's, with
its line ends. Break stops the program with its line. `PEEK` and `POKE` are the
program's own 64K. Graphics and sound come last, through NitrOS-9's windows.

## Is it right

1. Every program runs in our interpreter on the Mac and in VCC, and must print
   the same. Where the two differ because of the 32 bits above, the test says so.
2. The NBS tests. The corpora stay out of this repository.
3. Random expressions, for each type and at its limits.
4. The compiler on the CoCo writes the same bytes as on the Mac.
5. Speed against BASIC09, with the same programs.

## Steps

Each ends with something that runs on the CoCo.

1. **Done.** The shared core, and `brun`; INTEGER, `PRINT`, `IF`, `SELECT CASE`,
   loops, `GOTO`, `GOSUB`. What the compiler does not have yet it refuses, with
   "not supported yet".
2. SINGLE. This is the risk, so it is early: measured against BASIC09 before
   going on.
3. Strings, `DATA`, `INPUT`, arrays, functions, LONG and DOUBLE. The line-numbered
   games run.
4. `SUB`, `FUNCTION`, `TYPE`, `SELECT CASE`, `ON ERROR`, files, `PRINT USING`.
5. `bc` on the CoCo, a disk, a release.
6. `basic`: type and run.
7. Large arrays outside the 64K. Graphics and sound.

## Left out

`DEF SEG`, `CALL ABSOLUTE`, `INP`, `OUT`, `ON KEY` and other events, `CHAIN` and
`COMMON` (perhaps later), ISAM. They are refused with a message.

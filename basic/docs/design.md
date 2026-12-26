# A BASIC for NitrOS-9: design

Decided 2026-12-25. Built so far: steps 1 to 4. Cycles were measured in VCC; a figure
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

Cycles, for a statement in a loop, without the loop:

|  | BASIC09 | ours |
|---|---|---|
| a turn of a FOR loop, INTEGER | 221 | 77 |
| INTEGER add and store | 280 | 90 |
| real `Z = X` | 241 | 286 |
| real add and store | 540 to 760 | 720 |
| real multiply and store | 1,050 | 986 |
| real divide and store | 2,950 | 1,410 |
| `SIN` | 31,610 | 6,516 |
| `ATN` | 30,946 | 8,240 |
| `EXP` | 20,190 | 3,211 |
| `LOG` | 20,097 | 5,120 |
| `SQR` | 8,301 | 4,865 |
| `X ^ 2.5` or the like | 37,787 | 8,760 |
| `RND` | 868 | 422 |

BASIC09's reals have a mantissa of 32 bits always, ours 24 in memory and 32 on the
stack. A name without a suffix is a SINGLE, so most BASIC programs live on these.
Pascal's 64-bit reals would have made them three times slower than BASIC09. So:

- **SINGLE has arithmetic of its own,** `engine/single.asm`. A result is rounded to
  the nearest 32 bits, but never to a number just half way between two SINGLEs if it
  is not that. So `C = A + B` stores exactly what QBasic stores, and `K / 10 * 10` is
  K. Numbers below 1.18E-38 lose bits as QBasic's do, down to 1.4E-45.
- **SIN, EXP and the rest:** BASIC09 has CORDIC, which suits a 6809, where a shift is
  cheap and only 8 by 8 bits can be multiplied. The 6309 multiplies 16 by 16. We
  timed both, with every CORDIC step written out (5K of code, more than there is
  room for): `SIN(.4)` was 3,306 cycles by a polynomial, 5,788 by CORDIC. For `EXP`
  shifts and adds won, 4,698 to 5,800, until x was reduced in fixed point: 3,211.
  So all are polynomials, `engine/funcs.asm`, with errors up to 7 units of 2^-32 of
  the value. In a sample of 5,400, 16 would not be stored as the nearest SINGLE.
- **They are in the program, not the engine,** in its pages outside the 64K, and
  only if it uses one: 2.3K.
- **The price:** QBasic does whole expressions in 80 bits. In a long expression
  of SINGLEs our seventh digit can differ: in 25 of 7,200 random expressions, mostly
  sines of large results. `X + 1 - X` with X = 16777216 is 1 in QBasic; with 32 bits
  it still is, but with X = 2^32 it is not. `INT(LOG(X) / LOG(2))` can be one too
  small for a power of 2 (4 of the first 30). In doubles it is right for those, but
  the same with 10 fails for 14 of 30; ours for 7.
- **DOUBLE** is IEEE's in memory. On the stack its 64 bits of mantissa are unpacked, so
  that adding two is not mostly packing. `+ - * /` and `SQR` are rounded exactly, after
  each operation. `SIN` and the others are now and then one unit off in the 53rd bit
  (3 of 5,040 random ones).
  Numbers are read and printed exactly, with decimal digits as many as it takes; an exact
  tie in the 16th prints the even one.
- **SINGLEs beside a DOUBLE or a LONG:** `D# = X / 3` wants more than 32 bits of the
  quotient, though it is a SINGLE by type: QBasic prints .3333333333333333. So in a statement
  with a LONG or DOUBLE in it, SINGLEs are worked out as DOUBLEs. The compiler looks
  through a statement for one, the first time that it matters.
- By QBasic's rules `X * 100000` is a DOUBLE, as 100000 is a LONG. `X * 100000!` takes
  half the time.
- `VAL` is a DOUBLE, but in `X = VAL(A$)`, which stores a SINGLE, it is read as one.
- **LONG** is 32 bits, with overflow checked, as INTEGER is.
- A `FOR` with a DOUBLE compares the sum before it is rounded, as QBasic's 80 bits do:
  `FOR D# = 0 TO .5 STEP .1#` ends at .4.
- LONG and DOUBLE are in the program too: 7.5K, a page of their own. The two pages of
  such code leave two windows to P-code of the four.

| Cycles, with loads and store | LONG | DOUBLE |
|---|---|---|
| add | 290 | 2,390 |
| multiply | 530 | 3,950 |
| divide | 670 | 5,790 |
| `SQR` | | 11,430 |
| `SIN` | | 24,400 |
| `ATN` | | 35,240 |
| `EXP` | | 24,300 |
| `LOG` | | 23,430 |
| `X ^ 2.5` | | 50,000 |

## Strings, arrays, memory

A process has 64K: the engine 8K, two windows of 8K for code, and 40K for the
program's own data.

- A string is an address and a length, 4 bytes, and its characters in a string
  space. When that is full it is packed: each block there has its size and whose it
  is. A string can have 32,767 characters, if there is room. An expression has room for
  24 strings that wait; more is `String formula too complex`, which QBasic does not say.
- A literal stays in the code. `DATA` does too, and its pages are mapped as they
  are read.
- An array whose bounds are constants has a fixed place, and an index costs one
  instruction. Others, and those of `REDIM`, are reached through a descriptor. At first they are in the 40K. Later
  a large one goes in blocks of its own outside the 64K, with a window to it,
  and no program changes. That is how one program comes to use 512K, or 2MB.
- Code is in pages outside the 64K, as Pascal's is.

## SUB, FUNCTION, DEF FN

- A procedure's variables are in a frame, as in Pascal, all 0 when it starts; `STATIC`
  ones have a fixed place. A call takes 320 cycles, with an INTEGER argument and result
  470, with SINGLEs 1,370.
- An argument that is a variable goes by its address. An element of an array is copied to
  a variable, and back after the call, as in QBasic; if the array was made anew
  meanwhile, its new memory gets it, or it is error 9. Other expressions are values, each in a
  variable of the caller's frame.
- A whole array goes as its descriptor. One with a fixed place gets a descriptor when it
  is passed the first time.
- Arrays that a procedure has for itself are made when it starts, in the arrays' memory, and
  given back when it ends, as its strings are.
- `DEF FN` is a procedure too, whose names are the main program's but for its parameters,
  `STATIC`s and `CONST`s.
- The stack has 1K, more as the calls need, and 3K if a procedure can call itself: `F(N)`
  with one INTEGER goes about 135 deep. Then it is error 28, `Out of stack space`.
- `DECLARE` is not needed, and not looked at: the compiler reads the program once for the
  procedures alone.

## TYPE and STRING * n

- A record is its fields' bytes, one after the other; its variables, arrays and locals are
  like others. A field of a variable costs what a variable does: the compiler adds the
  field's offset. `A.X = I` takes 35 cycles, `Q(5).X = I` 157, a copy of a record of 14
  bytes 142 and `A.S = "hello"` 380.
- A `STRING * n` is n bytes, at first `CHR$(0)`s, which are shown as blanks. What is stored
  is cut, or filled with blanks. To be read it becomes a string that points to the bytes;
  nothing is copied, unless the statement calls a function that could change them.
- A record goes to a procedure by its address, an element of an array too. Its field goes
  like a variable; a field of an element, and a `STRING * n`, are copied and copied back.
- `SWAP` exchanges the bytes, so a parameter that is a part of one of the two sees the new
  ones.
- `LSET` of a record copies the bytes that both have, whatever their `TYPE`s are.
- Not in a `TYPE`: strings without a length, and arrays; in QBasic neither.

An assignment to an element, in a statement that calls a function or a program with `ON ERROR`, finds the value first and
then the indexes, as QBasic does: `A(I) = F(X)`, where `F` changes `I`.

## ON ERROR

- It costs a program nothing while it runs, but room: the compiler says where statements
  begin (`stm`), and at the end of each page of code `pasm.py` puts a table of them, 2 to 10
  bytes each, with the line numbers for `ERL`. An error looks its place up there.
  Programs without `ON ERROR` have no such table.
- In a frame `-4,u` has what S is between two statements, and `-6,u` the same for the
  strings of expressions. So the handler can begin with nothing left over, and `RESUME` can go
  back into a procedure, and into its `GOSUB`s. `RESUME` with a line drops all procedures;
  their strings and arrays are found by their owners' addresses, which are in that part of
  the stack.
- The handler is in the main program; an error in it ends the program, as does `ON ERROR GOTO
  0` there. `RESUME NEXT` goes past `END SELECT` from an error in `SELECT CASE`'s value, and to
  a `CASE`'s own statements from one in its test. A value of `DATA` that `READ` could not use
  is still the next one.
- An error in a `DEF FN` of one line, or while a procedure makes its arrays, counts as one of
  the statement that called it. What QBasic does there is not known to us.
- Not as in QBasic: a full stack (error 28) can be trapped too; the program may end in the
  handler without error 19. `ERDEV` is not there.

## Files

All of QBasic's: `OPEN` in both its forms, `CLOSE`, `RESET`, `PRINT #`, `WRITE`, `INPUT #`,
`LINE INPUT #`, `INPUT$(n, #f)`, `GET` and `PUT` with a variable or with `FIELD`, `SEEK`,
`EOF`, `LOF`, `LOC`, `FREEFILE`, `FILEATTR`, `KILL`, `NAME`, `MKDIR`, `RMDIR`, `CHDIR`,
`FILES`, `MKI$` and its like, `LPRINT`. Where OS-9 is not DOS:

- **Names** are OS-9's. `\` is taken for `/`. `NAME` can move a file to another folder of
  the same disk; a folder only gets a new name. `KILL` and `FILES` know `*` and `?`.
- **Lines** end in CR, as OS-9's do. `INPUT #` and `LINE INPUT #` take CR, LF or both, so
  a text from DOS can be read. Control-Z ends a text.
- **Numbers** in records and from `MKI$`, `MKL$`, `MKS$`, `MKD$` have the CoCo's order of
  bytes, the high one first. A file of records from a PC has to be converted.
- **Devices:** `SCRN:`, `CONS:`, `CON`, `KYBD:`, `NUL`, and `LPT1:` or `PRN` for `/p`. Any
  other OS-9 device can be opened by its name. `COM1:` and its like are error 68.
- **`LOCK` and `UNLOCK`** only look whether the file is open. OS-9 locks records by itself.
- **`WIDTH #n, w`** starts a new line in the file once a line is full. We have not seen
  what QBasic does there. `WIDTH` for the screen is not there yet.
- A FUNCTION that prints while `PRINT #` works out its items prints to the screen.

The code is 6.5K in a page of its own, `engine/files.asm`, and only programs that use
files have it. It is not in the 64K while the program runs: only a call brings it in. Each
open file has its buffer in the heap: 256 bytes, or for records their length.

In VCC, with a floppy disk's image, to the nearest 2 ms or so: `PRINT #` of a line of 40
characters 6 ms, `LINE INPUT #` of it 4 ms, `PUT` of a record of 30 bytes 8 ms, `GET` 4 ms. A
real drive takes longer.

## PRINT USING

To the screen, a file or the printer, with all of QBasic's fields. A number goes through
`STR$`'s 16 digits, then `engine/using.asm` lays them out: about 12 ms, where a plain `PRINT` of
it takes 4. It is in a second page without a window, `engine/extra.asm`, 1.7K so far. What
the screen, graphics and sound need can go there too.

Not as in QBasic: `USING "#"; 100000` prints `%1E+05`; QBasic's `%1E+00` is a bug.

## How it is built

- **The engine, `brun`,** has the core of Pascal's `prun` (dispatch, calls, pages,
  integers, frames, the heap, files) and its own instructions for the rest, for
  sets, records and the like have no use here and all 128 codes are nearly
  used. The core is in `engine/` at the top, and both include it.
- **It must stay within 7,680 bytes,** because a module can be mapped at $E000, and
  from $FE00 on is not its own; `tools/build.sh` checks. It has 7,457. What runs
  seldom is not in it but in **`brunlib`**, a file next to it in the execution directory:
  native code in four parts of a page each, functions and strings, LONG and DOUBLE,
  files, `PRINT USING`. The program's header says which it needs, and only those are
  loaded. The first two have windows of their own; the others take turns with the
  program's code. A program calls a routine by its number, so a new `brunlib` must
  keep the old numbers.
- **The compiler** is written in our Pascal, so it runs on the Mac and on the
  CoCo from the start, as p7 does. It reads the program twice: for the names of
  procedures, labels, types and constants, then to compile. So far the first reading looks only for SUBs and FUNCTIONs; a `TYPE` comes before its use. It writes
  P-code for the assembler, in bytes, as below.
- **The assembler**, `bcasm`, does on the CoCo what `pasm.py -B` does elsewhere, byte
  for byte. It shares with Pascal's what simplifies and fuses instructions. A routine at a
  time is in memory: up to 5,600 words of instructions, 560 labels, 440 lines, which all of the
  92 games below keep to. A larger one is refused, with a message.
- **`bc prog`** compiles and assembles `prog.bas`, and `brun prog` runs it. Times on the
  CoCo, from the emulator: 27 lines take 6 seconds to compile and 9 to assemble, a game
  of 210 dense lines 62 and 95.
- **Pages.** The compiler has 7 pages of code, of which 2 are mapped at a time, and a change
  takes about 2,600 cycles. So `src/bc.pages` and `src/asm/bcasm.pages` say which
  routines share a page. `tools/pages.sh` finds that out: it counts the changes on the
  way through some programs, and looks for the layout with the fewest. For that game it
  was 14,095 changes before and 774 after. When a routine that is called often is new, do it again.

## Between the compiler and the assembler

`bc` writes two files: `prog.q` has the code of SUBs, FUNCTIONs and DEF FNs, `prog.p` the
program's own, and all that has an order of its own: `DATA` and the storage. `bcasm` reads
`prog.q` first, each once. `pasm.py -B --text prog.p prog.q` prints them as text.

A byte below 128 is an instruction of the engine, its number in `engine/pcode.txt`, in the long
form if there are two. Its operands follow, 2 bytes each, the high one first. From 128 on are the
assembler's own, in the order of `YCODES` in `pasm.py`: lines, labels, routines, storage,
`DATA`, statements, and constants that are still digits. A routine of the engine is `rt` or `rtl`
and a byte. The first byte of `prog.p` is a sum of the tables that both programs were built
with (`pasm.py --codes` makes them), so a `bcasm` of another version refuses the file.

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
3. Random expressions, for each type and at its limits: `tests/rand.py`, `sng.py`,
   `mix.py`, `strs.py`, `procs.py`, and `fn.py` and `dbl.py` for the functions.
4. The compiler on the CoCo writes the same bytes as on the Mac.
5. Speed against BASIC09, with the same programs.

After step 3 (2026-12-25), 91 of the 99 programs of *BASIC Computer Games* compile (92 since step 5). Two do
not end by themselves and were not run. Of the other 89, 88 print what our interpreter
does, from the same random numbers and the same typed answers: 37 of them till those
answers run out, and two but for the bell, which the interpreter leaves out. The last
wants an array larger than INTEGER indexes reach.

## Steps

Each ends with something that runs on the CoCo.

1. **Done.** The shared core, and `brun`; INTEGER, `PRINT`, `IF`, `SELECT CASE`,
   loops, `GOTO`, `GOSUB`. What the compiler does not have yet it refuses, with
   "not supported yet".
2. **Done.** SINGLE: arithmetic, `PRINT`, `TAB`, `SPC`, the functions, `^`, `RND`,
   `RANDOMIZE` n, `TIMER`.
3. **Done.** Strings, `DATA`, `INPUT`, arrays, `DEF FN` on one line, LONG and DOUBLE.
   The line-numbered games run.
   Not as in QBasic: an array must have its `DIM` before it is used, or it has indexes
   to 10; a `DEF FN` too comes before its use; at most 700 names and numbered lines; `INPUT ;` does not keep the cursor on
   the line, as OS-9 has shown the Enter already.
4. `SUB`, `FUNCTION`, `SHARED`, `STATIC`, `DEF FN` of several lines, `TYPE`,
   `STRING * n`, `LSET`, `RSET`, `ON ERROR`, files, `PRINT USING`: **done**. Not as in QBasic: `SHARED A()`
   needs the array's `DIM` before it, and so does passing `A()`.
5. **Done.** `bc` on the CoCo, and a disk.
6. `basic`: type and run.
7. Large arrays outside the 64K. Graphics and sound.

## Left out

`DEF SEG`, `CALL ABSOLUTE`, `INP`, `OUT`, `ON KEY` and other events, `CHAIN` and
`COMMON` (perhaps later), ISAM. They are refused with a message.

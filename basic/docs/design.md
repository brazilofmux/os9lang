# A BASIC for NitrOS-9: design

Decided 2026-12-25. Built so far: steps 1 to 5. Cycles were measured in VCC; a figure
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
  instruction. Others, those of `REDIM`, and arrays with constant bounds when those before have taken
  20K, are reached through a descriptor.
- An array of numbers, records or `STRING * n` that would leave less than 4K free goes to blocks of its own outside the 64K:
  see "Large arrays". Arrays of other strings stay in the 64K.
- Code is in pages outside the 64K, as Pascal's is.

### Large arrays

They are QBasic's in all things but two: the elements of all indexes but the last are at most 65,535, and a `DIM` with
constant bounds must have run before the array is used. An array takes whole blocks of 8K that lie side by side, up to 255.

An element is never where the program could point to it, as a window for it would cost all programs with such arrays 8K. For an
element, interrupts are masked, its block comes in place of `brunlib`'s first part by the MMU's register, a few bytes are copied, and that part is back.
Measured, an INTEGER, with the time of the statement around it:

| | constant bounds | descriptor | outside |
|---|---|---|---|
| `X = A(I)` | 0.1 ms | 0.17 ms | 0.4 ms |
| `A(I) = X` | 0.07 ms | 0.2 ms | 0.5 ms |

- What is only read goes to one buffer. What may be written goes to one of two, and is written back when the next needs its place; reading
  looks there first. So the compiler sees to it that no more than two are waited for: a value is worked out before the place
  that it goes to, and where something must come in between, as in `SWAP A(I), A(F(J))`, it is remembered which element it was, not where.
- A record that is an argument stays in a buffer of its own until the call ends, and all who use that element
  meanwhile use that. So it is the element itself, as in the 64K, and as in QBasic.
- `GET`, `PUT` and `PALETTE USING` read and write such arrays by pieces.
- The code is `engine/far.asm`, in the same part as `SOUND`. When the first large array is made, 1K of it is copied to the arrays'
  memory, as it cannot be in the part that it puts aside. A program with a descriptor for an array of numbers loads that part.

Tested with a build in which all arrays of numbers and records are outside: all tests, and some 280 random programs, give the same with it.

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
  CoCo, from the emulator: a game of 211 dense lines takes 32 seconds to compile and 126 to assemble; four and a half minutes in all on a 6809. (Until 2026-12-28 this said 10 to assemble.
  That was measured with an `END` before the first line, after which the assembler leaves everything out.)
- **Pages.** The compiler and the assembler are programs for `crun`, P-code but for the routines in `src/bc.native` and
  `src/asm/bcasm.native`: those that take nearly all of the time. The compiler has 8 pages of code, of which 2 are mapped at a time, and a change
  takes about 2,600 cycles. So `src/bc.pages` and `src/asm/bcasm.pages` say which
  routines share a page. `tools/pages.sh` finds that out: it counts the changes on the
  way through some programs, and looks for the layout with the fewest. When a routine that is called often is new, do it again.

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

A BASIC should answer. `basic` is where you type numbered lines, and `RUN`. A line is
compiled when it is entered, so a mistake shows at once, and `RUN` only joins the lines.
Of the steps below the first three are built; what is measured is marked so, in the emulator.

**What a line costs** (measured, the compiler and the assembler run on whole programs):

| seconds for a line | short lines | a dense game |
|---|---|---|
| finding SUBs, the first reading | 0.05 | 0.08 |
| compiling | 0.13 | 0.21 |
| the assembler reads it | 0.03 | 0.07 |
| the assembler makes the routine smaller and lays it out | 0.13 | 0.30 |

That gave a quarter to half a second for a line, without the last row, as an estimate. Measured
since, in the emulator, with the line compiler: 0.3 seconds for a line of a game of 119 lines (and
2.8 to start), and 2.7 for `RUN` to join them all when none has to be compiled again.

**No optimiser is needed.** Most of the last row is work across lines: jumps to jumps, code that
nothing reaches, short branches. Measured with that left out, and instructions fused only
within a line, the sieve takes 54.1 seconds instead of 54.0, and a mixture of strings, reals,
loops and GOSUBs 24.9 as before. (With no fusing at all: 65.0 and 25.1.) So each line is
assembled by itself, with long branches, and programs under `basic` are as fast as from `bc`.

**Two programs.** `basic` is the editor, the compiler and an assembler for a line, in Pascal,
run by C's `crun`. `RUN` starts `brun` as its child. The code is in blocks of memory that
`basic` owns; the child gets their numbers and maps them, so nothing goes by way of the
disk. This works, and the blocks stay ours when the child ends (tried with two small
programs). `brunlib` is loaded once, by `basic`, and shared the same way. Starting `brun`
takes half a second when it is in memory (measured), 0.8 from the disk. A program that
goes wrong cannot hurt the editor.

*How they talk* (built; `tests/runner.pas` does it, and `MEM=1 tools/test.sh` runs all the tests that
way): `brun *NNNN` has the number of a block, four digits of 4 bits + $40. In that control block are:

| offset | what |
|---|---|
| 0 | the header, as in a program's file |
| 26 | when `brun` ends or pauses: the error, 0 for none; its page; its place there, 2 bytes |
| 30 | to `brun` when it wakes: 1 a statement, 2 one that goes into the program, 3 `CONT`, 4 the end; from it: is there a way on |
| 31 | is it another program: its DATA from the start, no ON ERROR |
| 32 | the blocks of the program's pages, 2 bytes each, at most 60 (32 with a prompt); then those of `brunlib`'s seven |
| 112 | the process to signal, 0 for none: then `brun` ends; 113: wake up; the rest to 119 is `brun`'s own |
| 256 | the static data |

The error is 255 for a signal, as Break, 253 if the place is that of the next instruction, and 254 for `STOP`. `brun` has no lines and no messages then: `basic` tells what went wrong; the messages are at 6,144 in
`brunlib`'s last part. On the other side `../pascal/lib/rt/basic.c` has
`blknew`, `blkfree`, `blkget`, `blkput`, `runit`, `goon` and `myid`, which a Pascal program declares as
`external`. They copy as C's `farget` does: the block is in the place of a page for 64 bytes at a time. For the prompt there are `osio`, `fopen`, `breaks`,
`cmdline` and `stkleft` too: files whose errors do not end the program, and signals. (`prun` has them too, from the time when it ran `basic`; nothing uses them there now.)

**Memory**, in blocks of 8K. NitrOS-9 leaves about 50 of a 512K machine's (measured, with one
screen); the rest is an estimate:

| | blocks |
|---|---|
| `basic`: 5 of data, 1 engine, 14 of code, 1 `crunlib` | 21 |
| the lines, their text and code | up to 8 |
| `brunlib` | 7 |
| `brun` and the program's variables | 6 |
| the joined code | up to 6 |

That is 48 at the most, also between runs, as `brun` just stays; a statement without a number takes one more while it runs. That fits for nearly all programs, but
with little to spare, so memory is asked for as it is needed, and a second screen or a RAM disk may be
too much for the largest programs.

The compiler's data and two windows for code leave no room for a third in its 64K. So the
store is reached by routines that copy some bytes from a page, or to it.

**A line in the store** has its number, text, code, the places in the code that `RUN` must
fill in (branches to lines, and its own places in the page), and what it depended on. That is one of three
things (shares of the lines in 99 games and 208 NBS programs):

- *Nothing but the names*: 91 to 96%. Variables keep their places until `NEW` or a full
  compilation, so the code stays good whatever is typed around it.
- *The block it is in*: `NEXT`, `WEND`, `ELSE`, `CASE` and so on, 3 to 8%. The state of the
  blocks is kept with the line. `RUN` goes through the lines in order, and compiles such a
  line again only if that state is another one now.
- *Declarations*: `DIM`, `TYPE`, `CONST`, `DEFINT`, SUBs, under 1%. When one is entered,
  changed or deleted, or a line now uses a name before the line that declares it, the next
  `RUN` compiles everything again, in order, as `bc` does.
  An array that is used without `DIM` is declared by the first line that uses it.

What must hold, and is tested with random editing (`tests/edits.py`): after any changes, `RUN` does what `bc`
makes of the same text, errors too. If in doubt, everything is compiled again.

**At the prompt** (built): a line with a number is entered, or changed, or goes if it has no text. `RUN`, `LIST`,
`DELETE`, `LOAD`, `SAVE`, `NEW`, `CLEAR`, `CONT`, `SYSTEM`; before a program that is not saved is lost it asks. `LOAD` numbers
a file's lines by 10 if none has a number; if some have, the others get the one after the line before them. It compiles
as it goes, but says nothing of mistakes: a line may use a SUB that comes later. A line that begins a SUB
or a FUNCTION is not compiled when it is typed, nor are those after it, until `RUN` has compiled all.
Break ends a program, with its line, or `LOAD`, `RUN`'s compiling, `LIST`; `basic` stays. If the terminal last had to do
with `basic`, the signal comes there, and it sends it on. If memory runs out the program stays as it was.
An expression with more than 50 parentheses, or 38 functions, in each other is too complex here: the stack must not run out, as that
would end `basic`.

Measured, for a game of 211 dense lines: `LOAD` 43 seconds, the first `RUN` 5, and all lines compiled again, after a new `DIM`, 42.
(With `prun`, until December 2026, it was 99, 7 and 96.) The 103 routines that are most worth it are native code, `src/basic/basic.native`; that costs
two pages. All in all `basic` takes 4 or 5 blocks more than it did with `prun`. On a 512K machine a program of 440 lines and 50K still
runs, as text; one of 57K, which did before, loads, but then `brun` has no memory left. It says so, and the program stays.

*How it is built* (`src/basic.pas`, `src/basic/`). The compiler is `bc`'s own source: parts of it between
`{<name}` and `{name>}` are replaced by `basic`'s (`tools/parts.py`). A line's P-code stays in memory, is
fused, and becomes finished bytes. Its record in the store: a header; the places for `RUN` to fill in, 5 bytes
each; the labels it defines; its statements, for ON ERROR; the code; the text; DATA; the blocks
that were open before it and after it. `RUN` goes along the lines twice: to find where all is, and to
make the pages. A page is cut only between lines, and ends with the jumps out of it.
When anything on this short way fails, all is compiled again, and that gives the messages.

Not as with `bc`: labels that are missing are told only when all else is right, or after the rest; a number that is
too large is told at once. The limits are 450 lines, 300 names, 200 labels between lines, and about 1,000 bytes of code for a line.

**Between runs** (built). When a program ends, stops or fails, its `brun` does not end: it gives the windows
back, writes in the control block what happened, sends `basic` a signal and sleeps. So its variables, strings and
arrays are where they were. The next `RUN`, or statement, wakes the same `brun`.

- *A statement without a number* is a line after the last one, compiled as others are, on a page of its own behind the
  program's; the program's pages stay as they are. It may use what the program has: variables, SUBs, labels
  (`GOTO 100` goes on there), `READ`. Only if it needs the program and that has changed is everything joined first.
  SUB, TYPE, DATA, DEF FN, ON ERROR and RESUME need a line with a number.
- *`STOP`*, Break or an error leaves the stack as it is, and `CONT` goes on: after `STOP` and Break with what comes
  next, after an error with the statement that failed. A changed program has no `CONT`. While a program is
  stopped its ON ERROR does not see the mistakes of statements that are typed.
- Changing lines keeps the variables. They are gone after `RUN`, `CLEAR`, `NEW`, `LOAD`, or when all had to be compiled
  again, as after a new `DIM` in the program, or when 400 bytes of new names since the last `RUN` are used up (it says so).
- Files stay open over `STOP` and from one statement to the next. `END`, `RUN`, `CLEAR`, `NEW`, `LOAD` and `SYSTEM` close them.
- With `brun prog` nobody is there to go on: `STOP` ends the program.

Measured (emulated): `PRINT X` a third of a second, a `GOSUB` into a program of 120 lines 1.3 seconds.

The signal can come between `basic`'s look for one and its `F$Wait`; then it would wait for ever. So it looks with
interrupts masked, and calls the system like that (`../pascal/lib/rt/wait.asm`).

## OS-9

`CLS`, `LOCATE` and `COLOR` go to the window as its codes. `SHELL`, `CHDIR`,
`KILL`, `NAME`, `COMMAND$` and `INKEY$` are system calls. Files are OS-9's, with
its line ends. Break stops the program with its line. `PEEK` and `POKE` are the
program's own 64K. Graphics and sound come last, through NitrOS-9's windows.

## Graphics and sound

(Step 7. Times are measured in the emulator.)

**The screen.** `SCREEN` opens a window of NitrOS-9's (`/w`) and shows it; `SCREEN 0`, and the end of the
program, go back to the text. Standard input and output become that window's, if they were a terminal, so
`PRINT`, `INPUT`, `INKEY$` and `LOCATE` work there as they are. When a program ends with a picture it waits for a key first, as
QBasic does; `basic` shows its text window whenever it asks for a line. While a picture is there, a statement without a
number draws or prints on it, and it stays until a key is hit.

| `SCREEN` | here | window type |
|---|---|---|
| 1 | 320 x 200, 4 colours | 6 |
| 2 | 640 x 200, 2 | 5 |
| 7 | 320 x 200, 16 | 8 |
| 8 | 640 x 200, **4** of QBasic's 16 | 7 |
| 13 | 320 x 200, **16** of QBasic's 256 | 8 |

9, 11 and 12 have more lines than the CoCo: error 5. A picture has 200 lines, but the CoCo 3's screen shows 199 of them (in the
emulator, whose video follows the chip): the last can be drawn on and read, not seen. A colour is one of 64;
`PALETTE` takes QBasic's numbers. The colours of 8 are at first black, cyan, magenta and white, as in 1. Text needs a font: if the system has none loaded we load `/dd/sys/stdfonts`.

**Who draws.** The system can, by codes, but:

| | by the system | by ourselves |
|---|---|---|
| a point | 3 ms | 0.1 ms |
| a line of 320 points | 30 ms | 20 ms |
| a circle, radius 50 | 80 ms | 70 ms |
| the whole screen filled by `PAINT` | not measured | 2 s |
| `PUT` of 16 x 16 points, of 32 x 32, in `SCREEN` 7 | not measured | 20 ms, 60 ms |
| `DRAW` of six lines of 10 to 20 points; turned by a new angle | it has none | 10 ms, 25 ms |

Its circles are ellipses in 320 x 200, it has no `POINT`, its fill stops at any other colour and not at the one that `PAINT` names,
and its lines need not have QBasic's dots. So we draw. `I$GetStt` with code $8F tells the screen's first block, its
offset there, and its size. For each point, or a short run of them, interrupts are masked, the block is put
into one of our windows by its register of the GIME, and what was there is put back. The system never sees it. At most 8 points, or
128 bytes of a filled box, are done so at once: about half a millisecond.

**Where the code goes.** `brun` has 2 bytes left, so it is a fifth part of `brunlib`, `engine/graph.asm`, with a window as LONG's and DOUBLE's
has: a program with graphics has 8K less for its data. A program knows one routine, whose top argument says which it is.
How much memory a program may take beyond its need is now in its file (`engine/bdefs.asm`): before, one with 18K of
arrays did not start if it also used LONG or DOUBLE. So the files are `bcP3`, and programs that 0.3 compiled must be compiled again.

`CIRCLE`, `PAINT`, `VIEW`, `WINDOW`, `PMAP`, `GET`, `PUT`, `DRAW` and `PALETTE USING` are in a sixth part, `engine/graph2.asm`. It has no window of its own: as `files.asm`'s,
its page takes the place of a page of the program while it runs, so it costs a program none of its 64K. It calls `graph.asm` through a table
that `SCREEN` fills in. A program that draws only points and lines does not load it.

**Circles** are QBasic's: the midpoint circle, whose points are then moved in by the aspect and rounded, a half to the even side.
The compiler gives an angle with its sine and cosine, so nothing here needs them. The aspect is rounded to 24 bits, as QBasic's
SINGLE has; ours have 32.

**`PAINT`** also follows QBasic's rule: all between two dots of the border is painted, and the paint goes on above and below only if
that changed something (or the colour is 0). It keeps a list of the pieces of rows to do, and a bit for each piece it has seen, in blocks of
memory outside the 64K, two at least, that it gives back. If there are none: error 7.

**`GET` and `PUT`.** An image is laid out as QBasic's, so its numbers in a program's `DATA` mean the same: the bits of a row, the rows, then each
row, in 7 and 8 as four planes, in 13 a byte for a point. The CoCo's INTEGERs and LONGs have their high byte first, so the bytes of each
are turned round; the engine is told the array's type. An image may lie in a SINGLE or DOUBLE array, but the numbers it makes there are
not QBasic's, for ours are not in that format. What `GET` takes from beyond the right or lower edge is 0; an image wider or higher than the screen is error 5.

**`DRAW`** keeps the pen in 16 bits with 32 behind the point, so a turned figure closes, also when it is drawn by several statements. The sines of
0 to 89 degrees are a table. A turned line that ends exactly between two dots may end on the other one than QBasic's.

**Sound** is `engine/music.asm`, a seventh part of `brunlib`, which costs a program none of its 64K. The system has a tone call, but its waves
grow in steps of 16 cycles: a note of octave 4, where `PLAY` begins, is up to 15 cents (hundredths of a semitone) wrong, one of octave 6 up to 60.
So we write to the DAC ourselves. Half a wave is a loop, some whole times and a fraction that adds up. The clock's interrupts take about
3.5% of the time, which would make every note half a semitone too low. So the first sound of a program measures for 0.15 seconds how much time is ours.
Measured in the emulator: 65 to 5,000 Hz are within 5 cents, and eighth notes begin within 0.1% of their time. Notes of 15 ms are 1.3% too long and up to 25 cents off, for an interrupt
falls into them or not. A of octave 2 is 440 Hz. What a `PLAY` string may say, down to where a blank or a `;` can be, is QBasic's, and a wrong one is not played at all.

The program waits while it sounds, so `MB` is as `MF`, `PLAY(0)` is 0, and a `SOUND` ends before the next statement begins; in QBasic it goes on
in the background. `PLAY` has no `X` and no `=`, as `DRAW`, and there is no `ON PLAY`. Break ends a note at once.

**A string that is written in the program** is used where it stands, in the page of code. When a program has only one window for its code,
which graphics and DOUBLE together bring about, `PRINT USING`'s part took the place of that page, and printed something else. Now the
compiler has such a string copied first, as it did for the names of files.

**Not as in QBasic.** `SCREEN`'s pages: there is only 0. `COLOR` in text takes the nearest of NitrOS-9's 8 colours. `SCREEN 0`
goes back to the text as it was, and does not clear it. `PUT` with `PRESET` in 8 and 13 inverts among the 4 and 16 colours that are here. `DRAW` has no `X` and no
`=`, which need `VARPTR$`: error 5. After a turned `DRAW` a `STEP` counts from the dot, not from the fraction. Not there yet: `VIEW PRINT`, and `PAINT` with a
pattern: the last two are error 5 of the compiler.

**What there will be**, in this order, each compared dot by dot with our interpreter's picture:

1. **Done.** `SCREEN`, `CLS`, `COLOR`, `PALETTE`, `PSET`, `PRESET`, `POINT`, `LINE` with `B`, `BF` and a style, `STEP`.
2. **Done.** `CIRCLE` with arcs and aspect, `PAINT` with a border colour, `VIEW`, `WINDOW`, `PMAP`, `POINT` with one argument, `CLS` 0 to 2.
3. **Done.** `GET` and `PUT` with all five ways to put, `DRAW`, `PALETTE USING`.
4. **Done.** `SOUND` and `PLAY`: see below.
5. **Done.** Large arrays outside the 64K: see there.

Pages (`SCREEN , , a, v`, `PCOPY`) and `PAINT` with a pattern: perhaps later.

## Is it right

1. Every program runs in our interpreter on the Mac and in VCC, and must print
   the same. Where the two differ because of the 32 bits above, the test says so.
2. The NBS tests. The corpora stay out of this repository.
3. Random expressions, for each type and at its limits: `tests/rand.py`, `sng.py`,
   `mix.py`, `strs.py`, `procs.py`, and `fn.py` and `dbl.py` for the functions.
4. The compiler on the CoCo writes the same bytes as on the Mac.
5. Pictures: `tools/pictest.sh` runs the programs of `pictures`, most of them random lines, boxes and points, also far
   outside the screen, and the emulator's screen must be what our interpreter drew, dot for dot. (150 such programs were compared.)
6. Speed against BASIC09, with the same programs.
7. The manual: its examples run on both processors, and in QBasic 1.1 (`../tools/manual.py check basic`, `referee basic`).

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
6. `basic`: type and run. In this order:
   1. **Done.** `brun` runs a program from blocks that it is given; `basic`'s engine has the routines
      that copy to and from blocks, for `basic`. (`brun` has 146 bytes left of its 7,680, since what finds an error's line in a file is in `brunlib`.)
   2. **Done.** The compiler takes one line at a time from the store; the assembler for a line; joining.
      Checked against `bc` with random editing, on the Mac and on the CoCo. (`build/lines` is a test program for it.)
   3. **Done.** The prompt: entering, changing and deleting lines, `LIST`, `RUN`, `NEW`, `LOAD`, `SAVE`,
      and Break.
   4. **Done.** Statements without a number, `STOP`, `CONT` and `CLEAR`. (`brun` is full to the last byte.)
7. **Done.** Graphics and sound, then large arrays outside the 64K: see "Graphics and sound" for the order.

## Left out

`DEF SEG`, `CALL ABSOLUTE`, `INP`, `OUT`, `ON KEY` and other events, `CHAIN` and
`COMMON` (perhaps later), ISAM. They are refused with a message, and all names that QBasic
reserves are refused as variables, so that `POS(0)` or `COMMAND$` is not taken for an empty one.

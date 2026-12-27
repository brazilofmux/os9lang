# xBase: the design

Written 2026-12-26, before anything was built; step 1 is. Figures were measured in VCC, a 6309 at 1.79 MHz; one marked "guess" was not. A floppy in VCC is faster than a
real one.

A database language as dBASE III PLUS had it, for a CoCo 3 with a 6309 and NitrOS-9 Level 2: a prompt with a dot, tables in files, indexes, screens to fill in,
reports, and programs of the same commands.

## Which language

- **The commands of dBASE III PLUS,** at the prompt and in programs. That is what most books and old programs use.
- **What Clipper Summer '87 added for programs:** functions of one's own, arrays, `FOR`, `BEGIN SEQUENCE`, `@ ... PROMPT` and `MENU TO`, `VALID` and `WHEN`.
  And `LOCAL` from Clipper 5, as it is easy for a compiler and makes programs faster.
- **Not:** Clipper 5's objects, code blocks and preprocessor; the assistant's menus, `.QRY`, `.VUE` and `.CAT` files, `CALL` and `LOAD` of 8086 code.
- Where the two differ, `SET` or the design says which one we follow. A field goes before a variable of the same name, as in both; `M->` names the variable.

The files are theirs, so that a table can come from another computer and go back: `.dbf` and `.dbt` as dBASE III writes them, `.ndx` for indexes, `.frm` and `.lbl`
for reports and labels, `.mem` for variables.

## Values

| | in memory |
|---|---|
| a number | 32 bits with a sign, and how many decimals: 1234.56 is 123456 and 2 |
| a number that does not fit | a `double`, and how many decimals to show |
| a date | the number of its day, 32 bits |
| characters | up to 254, as in dBASE III |
| true or false | a byte |

A sum has as many decimals as the longer of its two numbers, a product as many as both together. That is Clipper's own rule for what it shows, so for sums, differences and
products the decimal number is exactly what it shows. A division, `SQRT()` and what is too large give a `double`.

Two reasons:

- **It is right.** Money has decimals that a `double` cannot hold. Harbour, a free Clipper, shows 1.005, 2.675 and 1.115 with two decimals as 1.01, 2.68 and 1.12; plain
  binary rounding gives 1.00, 2.67 and 1.11, so it has to correct for that. We need not. One difference is wanted: `0.1 + 0.2 = 0.3` is true here, and false in Harbour.
- **It is fast.** In a `.dbf` a number is text, and `LIST FOR AMOUNT > 1000` makes a number of it in every record:

| milliseconds each | |
|---|---|
| `atof` | 12 |
| `sprintf` with `%10.2f` | 24 |
| 10 characters to 32 bits and decimals, our C as P-code | 4.1 |
| the same as native code | 1.3 |

## Reading the disk

A table of 1,000 records of 100 characters, read once, in seconds:

| | hard disk | floppy |
|---|---|---|
| NitrOS-9 asked for each record | 2.8 | 3.8 |
| for each 512 characters | 0.8 | 2.0 |
| for each 4,096 | 0.6 | 1.7 |

300 records here and there took 1.4 s and 3.1 s. So asking the system costs more than the disk does, and it is asked seldom:

- **A cache** of pieces of files, for tables and indexes together, in blocks of memory outside the 64K, as ISLISP's cells are. The more memory is free, the larger it is.
- What was changed is written when its place is needed, when a file is closed, and before the program waits for a key. So at the prompt the disk is always up to date,
  and turning the machine off there loses nothing. While a command runs it can, as with any program.
- NitrOS-9 gives a process 16 open files, 3 of them for keyboard and screen. That leaves 13 for tables, memos, indexes and programs; dBASE III had 15 in all.
- **Other processes:** a table is opened for us alone at first (`SET EXCLUSIVE ON`). Sharing needs `RLOCK()` and `FLOCK()` and a cache that forgets. NitrOS-9 locks what
  is read from a file that is open for writing, by itself; how that fits together is to be tried before it is designed.

## Running commands

- **One compiler for the prompt and for programs,** as in ISLISP: a line becomes codes of a byte for a stack machine, and runs. There is no interpreter beside it.
- **`&name` is easy that way:** a line with a macro in it is kept as text, and compiled when it is reached. The same goes for an expression in a report's file.
- **Names are looked up when the program runs,** as nobody knows earlier which table is open. A name's place in the table is remembered until another one is opened or
  selected, so that `LIST FOR` looks once and not for each record. A `LOCAL` is a place in the frame.
- `DO name` compiles `name.prg` when it is needed, a file at a time. The codes stay in blocks outside the 64K, so the next `DO` finds them. Codes in a file come later, if
  compiling turns out to be slow.
- **The machine is written in C first.** Then what a condition over many records needs goes into 6309 assembler: codes, fields, comparisons. The C version stays, for the tests on
  the Mac, and both must give the same.

A goal, a guess until step 2: `COUNT FOR AMOUNT > 1000` over the table above in 5 seconds or less from a hard disk.

## On `crun`, and one `crun` for all

xBase is a C program in pages that `crun` runs, as ISLISP is. It gets no engine of its own. In time as much as possible of what our languages have in common
should be there once:

- **New languages are written in our C.** So Forth, Pascal and BASIC stay the only ones with engines of their own.
- **What ISLISP has and xBase needs goes into C's library:** blocks outside the 64K and the window to them, code of a stack machine in such a block, decimal numbers' digits, windows and keys.
  ISLISP then uses it from there, and its tests show that nothing changed.
- **One `CMDS` for all:** C, ISLISP and xBase on one disk with one `crun`. ISLISP 0.1 showed what is missing: it does not work with the next `crun`, and nothing says so. A program that
  is made for another `crun` must be refused with a message. `crun` has 1 byte left of its 7,680, so room must be found first.
- **Pascal and BASIC on `crun`** are a question for later. Their engines share the core in `../../engine` already, but C uses 126 of the 128 instructions, and theirs have strings, sets and
  checks of their own. Those would become functions of a library, which costs time at each use. To be measured with one of them before it is decided.

## How step 1 is made

What Clipper and dBASE do was asked of Harbour, not taken from memory. The rules, where the manuals say little:

- A number is shown 10 wide, and 1 more and its decimals if it has some; 20 if it does not fit. `VAL()`, `DAY()`, `MONTH()` and `YEAR()` give one that knows its own width, as a field does.
- A quotient, a remainder, a power and a root always have `SET DECIMALS` decimals. Harbour shows `10 / 5` as 2, as it works that out while it compiles; with variables it shows 2.00, and so do we always.
- A sign binds tighter than `**`: `-2 ** 2` is 4. Powers go from left to right: `2 ** 3 ** 2` is 64.
- `"abc" = "ab"` is true and `"ab" = "abc"` is not. With `SET EXACT ON` only blanks at the end may differ.
- `.AND.`, `.OR.` and `IIF()` do not look at what is not needed any more.

Where we differ from Harbour, and mean to:

- `0.1 * 3 = 0.3` is true. A remainder such as 0.765 is rounded to 0.77; Harbour's is a little less and gives 0.76.
- `&name` puts text into the line, as dBASE does it: with `a + 1` in `c`, `&c * 2` is `a + 1 * 2`. Clipper works out the macro first.
- 16 digits of a `double` are shown, then zeros. A date before the year 1 or after 9999 is an empty one.

Compared with Harbour: 14,400 random lines (`tools/oracle.sh`), of which 12 differ, all for the reasons above or in the width of a number of more than 15 characters. The CoCo prints
what the Mac prints: the tests, and 32 random programs of 100 lines.

A line like `x = x + 1` takes 12 ms, reading and compiling it included; long lines go at 1,100 characters in a second. The program is 46K, and some 16K are left for variables.

## Memory

The program is in pages outside the 64K. Inside are, at most 40K together: variables, the machine's stack, one record for each table that is open, the
line that is typed, and what the screen's fields need. Limits are dBASE III's where nothing is said: 128 fields and 4,000 characters in a record, 10 tables, 7 indexes for
each, 256 variables. With 512K, NitrOS-9 has 416K free. If the program takes 150K (guess; ISLISP has 186K), over 200K are left for cache and programs' codes.

## How it is tested

- **Harbour** runs the same programs on the Mac and must print the same, for all that Clipper has: expressions, functions, `STR()`, `TRANSFORM()`, order of
  records, and the `.dbf` files, compared byte for byte but for the date in them. Each difference is looked at; one that is wanted is written down here.
- What only the prompt of dBASE has (`LIST`'s and `DISPLAY`'s layout, `SET TALK`) Harbour does not show. There we go by the manuals, and say so.
- `.ndx` files: Harbour has another format, so the order of records is compared, and a checker of our own walks the tree.
- The Mac version runs with C's checks for memory on. The CoCo version runs the same tests in VCC, with 512K and with 2 MB. Screens are compared as pictures.
- No program or text of others goes into this repository.

## Steps

1. **Done.** The prompt: expressions, `?`, variables, dates, the functions for them, `SET` for what is shown.
2. **Tables:** `CREATE` from a list of fields, `USE`, `LIST`, `DISPLAY`, `GO`, `SKIP`, `APPEND BLANK`, `REPLACE`, `DELETE`, `PACK`, `LOCATE`, `COUNT`, `SUM`, `COPY`, `APPEND FROM`; `FOR`, `WHILE` and
   the scopes; ten areas; the cache. Then the conditions in assembler.
3. **Programs:** `DO`, `IF`, `DO CASE`, `DO WHILE`, `FOR`, procedures, parameters, functions, `LOCAL`, arrays, macros, `ON ERROR`, `BEGIN SEQUENCE`.
4. **Order:** `INDEX`, `SEEK`, `SET RELATION`, `SORT`, `TOTAL`, `UPDATE`, `JOIN`.
5. **Screens:** `@ ... SAY ... GET`, `READ`, pictures, `RANGE` and `VALID`, menus, `EDIT`, `BROWSE`, `APPEND`, and the form for `CREATE`.
6. **Paper and the rest:** memos, `REPORT FORM`, `LABEL FORM`, `SET PRINT`, text files in and out, `RUN`.
7. **Sharing** with locks, disks to publish, examples.

After step 2 it is useful for looking at tables, after step 4 for real programs without screens.

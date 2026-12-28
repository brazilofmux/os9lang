# xBase: the design

Written 2026-12-26, before anything was built; steps 1 and 2 are. Figures were measured in VCC, a 6309 at 1.79 MHz; one marked "guess" was not. A floppy in VCC is faster than a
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
- **Other processes:** a table is opened for us alone at first (`SET EXCLUSIVE ON`). For sharing see "How step 7 is made".

## Running commands

- **One compiler for the prompt and for programs,** as in ISLISP: a line becomes codes of a byte for a stack machine, and runs. There is no interpreter beside it.
- **`&name` is easy that way:** a line with a macro in it is kept as text, and compiled when it is reached. The same goes for an expression in a report's file.
- **Names are looked up when the program runs,** as nobody knows earlier which table is open. A name's place in the table is remembered until another one is opened or
  selected, so that `LIST FOR` looks once and not for each record. A `LOCAL` is a place in the frame.
- `DO name` compiles `name.prg` when it is needed, a file at a time. The codes stay in blocks outside the 64K until the prompt is back, so the next `DO` finds them. Codes in a file come later, if
  compiling turns out to be slow.
- **The machine is written in C first.** Then what a condition over many records needs goes into 6309 assembler: codes, fields, comparisons. The C version stays, for the tests on
  the Mac, and both must give the same.

The goal was 5 seconds for `COUNT FOR AMOUNT > 1000` over the table above. It takes 3.0 when the table is in the cache, and about 5 with reading it from a floppy in VCC.

### Where the time goes

All cycles counted in VCC, 2026-12-27, from the shell's prompt back to it, `crun` and the program included:

| | floppy | hard disk |
|---|---|---|
| start, `? 1`, end | 6.0 s, 94 % of it in the system | 3.0 s |
| the same with `COUNT FOR AMOUNT > 1000` | 13.0 s, 59 % | 9.6 s |

- The system's share is reading, one sector at a time: some 970 sectors to start, nearly all of them xBase itself, then each sector of the table once. A second `COUNT` reads none.
- Loading a page only when it is needed was looked at and left out: `? 1` alone touches 22 of the 27 pages. It would save a second at the start, and the disk would have to stay in the drive.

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

A line like `x = x + 1` takes 12 ms, reading and compiling it included; long lines go at 1,100 characters in a second. The program was 46K then, and some 16K were left for variables.

## How step 2 is made

`disk.c` is the cache, `table.c` the tables, `data.c` the commands for them.

- **The cache** has pieces of 2K, four in a block of 8K (C's `far.h`), and at most 256K. When all are taken, the one that was not used for a while goes. What is changed is written when its
  piece goes, when the file is closed, and before the program waits for a key: at the prompt a table on the disk is always complete, with the number of its records.
- **A record** is read when something in it is asked for, and written back when the pointer moves. While one goes from record to record in the same piece, its place is known without a search.
- **Conditions:** a field compared with a constant, anywhere in a `FOR` or `WHILE`, is compared as text in the record, without making a number of it. The usual code stays behind
  it, for a number that is blank, below 0 or written in another way than ours. This, and the place of the record, made a pass over 1,000 records 3.0 seconds instead of 10.6. No assembler was needed.
- **An open table's file** cannot be renamed or erased, "File is already open."; NitrOS-9 would wait for itself.

What the commands do was asked of Harbour again. The rules that are easily forgotten:

- `WHILE` without a scope begins at the current record, `FOR` without one at the first. `NEXT n` ends on the last record that it had, `ALL` and `REST` at the end of the file.
- `APPEND FROM` and `COPY` keep the mark of deleted records, and leave them out with `SET DELETED ON`.
- A number that does not fit into its field is an error, "Numeric overflow", and the field stays as it was. A text is cut.

Where we differ from Harbour, and mean to:

- In a table without records, or with none to be seen, `EOF()` and `BOF()` stay true whatever one does. Harbour's `EOF()` becomes false after `SKIP -1`, and `COUNT` then finds 1 record.
- Clipper and dBASE do not agree on some positions, and we take Clipper's. If no record can be seen (`SET FILTER`, `SET DELETED ON`), `BOF()` is false after `GO TOP` in dBASE III PLUS. `INDEX` leaves dBASE at the first record of the index, also if the filter hides it; `REINDEX` and `PACK` leave it behind the last one.
- `SET ORDER TO 0` in dBASE III PLUS: what `REPLACE` changes then does not get into the index, which is wrong from then on. Ours is kept.
- `ALL WHILE ...` begins at the first record. Harbour takes no notice of `ALL` there.
- Half a cent is rounded up: 16723.67 / 2 is 8361.84 in a field. Harbour shows 8361.835 and stores 8361.83.
- A blank number stays blank when it is copied to a field of another width, and an empty date plus 30 is an empty date in the file; Harbour writes `0.00` and `00000000`.

Compared with Harbour: some 550 random programs of 60 to 200 commands with two tables (`TABLES_FROM=1 tools/oracle.sh`), 220 of them with a cache of 8K, what they print and each `.dbf` file that they leave.
What still differed was looked at by its kind, not case by case; it was of the kinds above. The CoCo, with 512K and with 2 MB, prints what the Mac prints and leaves the same files but for the date in them: the tests, and 48 of these programs.
Not tried: a real CoCo, a file that dBASE itself wrote, and a disk that is full.

`SUM` of two fields takes 12 ms for a record, `REPLACE ALL` of one 15 ms. The program is 82K in nine pages, and 12K are left for the text of variables with one table open.

## How step 3 is made

`prog.c` reads and runs programs, `vars.c` has the variables of each call, `array.c` the arrays.

- **A file is read once,** into statements in blocks outside the 64K. `IF`, loops, calls, assignments, `?`, and `SKIP`, `GO`, `APPEND BLANK` and `REPLACE` without scope and conditions become codes.
  All other commands stay as text and are compiled each time they run, as at the prompt; so is every line with a macro in it.
- **Errors:** `IF`s and ends that do not match are found when the file is read, a mistake in an expression only when its line runs. An error names the line and the callers. At a terminal it asks whether
  to cancel or to ignore. After `ON ERROR` the program goes on with the next statement; `RETRY` does the line again. `ERROR()` gives dBASE's numbers as far as we remember them, unchecked, and 201 and up for errors of our own.
- **Arguments:** `DO p WITH x` gives `x` itself, `DO p WITH (x)` its value; a function gets values, and `@x` gives it `x` itself. A parameter that got nothing is undefined.
- **Arrays** are shared by assignment and as arguments, as in Clipper.
- `DO`s nest 24 deep at most.

Where we differ from Harbour, and mean to: a macro sees a `LOCAL`; a function that returns nothing gives `.F.`, not `NIL`.

Compared with Harbour: 198 random programs with nested loops, conditions, calls and sequences (`PROGRAMS_FROM=1 tools/oracle.sh`), all the same. The CoCo, with 512K and with 2 MB, prints
what the Mac prints: the tests, and 32 such programs. What Harbour cannot be asked, `ON ERROR` and the messages, was only checked by reading what our own tests print.
Not tried: a real CoCo, and a program that someone else wrote for dBASE.

A loop of `DO WHILE`, `i = i + 1` and `ENDDO` takes 7 ms for each turn, a call of a small function in a `FOR` 26 ms, and a loop over a table with an `IF`, a sum and `SKIP` 19 ms for a record.
The program is 108K in ten pages, and some 15K are left for the text of variables with one table open.

## How step 4 is made

`ndx.c` has the trees, `sort.c` sorts, `order.c` has the commands; `table.c` moves in the order of an index and brings indexes up to date.

- **`.ndx` files** are laid out as dBASE III's: pages of 512 bytes, keys of at most 100 characters, a number or a date as a `double`. An empty date comes last in an index, as with dBASE (in `SORT` it comes first).
- **A key changes** when the record is left, not at each `REPLACE`: a new record that gets its fields one by one goes into the tree once. A changed key goes behind those that are the same, as in Clipper.
- **Taking keys out** joins pages that would be left without one. Pages that are free are used again while the file is open; after that only `REINDEX` gets them back.
- **Making an index** sorts the keys first, as many as there is memory for at once, then runs from a file `xbsort.tmp`, that is mostly in the cache; the tree is built from below, with pages 7/8 full. `SORT` uses the same sorter.
- **`TRIM()` in a key:** keys are as long as the longest one when the index is made. A longer one that comes later is cut.
- **`SET RELATION`:** the other table moves when it is asked for something, not at each step of the first one. It follows a move, not a `REPLACE`.
- **Functions of a program** are not allowed in the expressions of `INDEX`, `SET FILTER` and `SET RELATION`. In `LIST FOR` and the like they are.
- If making an index fails, its file is erased; if `REINDEX` does, the file says that it is not good, and `SET INDEX TO` refuses it.

Where we differ from Harbour, and mean to:

- `TOTAL` without `FIELDS` adds up all numbers, as dBASE does; Clipper adds up none.
- `JOIN ... FIELDS` keeps the order of the list. A blank number stays blank.
- Where a record that is not in a `UNIQUE` index goes with `SKIP`: to the one before or behind its key. Harbour goes to an end of the table.
- After `APPEND BLANK` a related table is at its end, until the first one moves. In Harbour that depends on whether somebody looked at it before.
- A relation whose expression does not suit the other table's index is an error.

Compared with Harbour: 224 random programs of 40 to 45 commands, with up to 300 records and keys of 6 to 95 characters, 36 of them with a cache of 8K (`INDEXES_FROM=1 tools/oracle.sh`): what they print and the
tables that they leave. All that still differs is `EOF()`, `BOF()` and the related table while there is no record to be seen: about one program in ten gets there. With us both stay true then, also after `SEEK` (see step 2). Every index that was left passed `tools/indexcheck.py`, trees of up to 5 levels. One table of 20,000 records with keys of 95 characters was indexed and sorted on
the Mac and compared with Python's order. The CoCo, with 512K and with 2 MB, prints what the Mac prints and leaves the same tables and the same indexes, byte for byte: the tests, and 32 of these programs.

Compared with dBASE III PLUS 1.1 itself, in an emulator of a PC (`tools/dbase.sh 1 60`, `tools/dbase.sh 100 220 60`): 181 random programs, what they print, the tables and every index, entry by entry. It found two mistakes: dBASE refused our tables, as the
year in their first bytes was 126 and it takes none above 99, and an empty date came first in an index. Now 142 are the same in all. The others differ in what we mean to do as Clipper does (`SORT` and `TOTAL` with deleted records and blank numbers), or where dBASE
loses its place after `SET ORDER`, or shows a deleted record of a related table in spite of `SET DELETED ON`. dBASE finds its way in our `.ndx` files and changes them, and we in its files.

- With `SET ORDER TO 0` dBASE does not keep its open indexes up, and a new record is not in a `UNIQUE` one. With us both are.
- dBASE does not find a key that is longer than the field; we cut it, as Clipper does.
- The numbers of `ERROR()` are those of dBASE's own list of messages, where it has such an error.

Not tried: a real CoCo, and a disk that gets full while a tree changes.

With 1,000 records of 100 characters `INDEX ON` a name takes 23 seconds, on a number 31, `SORT` 48. `SEEK` takes 65 ms, `COUNT` in the order of an index 6 ms a record, `APPEND BLANK` and `REPLACE` with two indexes 150 ms.
The program is 143K in fourteen pages, and some 13K are left for the text of variables with one table open.

## How step 5 is made

`screen.c` has the window and the keys, `pict.c` pictures, `get.c` `@`, `READ` and menus, `edit.c` `EDIT`, `APPEND`, `BROWSE`, `INSERT` and the form of `CREATE`. All fields are edited by one function.

- **Pictures** in `SAY` and `TRANSFORM()` are Clipper's; how a field takes keys is dBASE III PLUS's, found by trying it.
- **For tests** the Mac version has a screen of its own: with `XBASE_KEYS=file` it writes what is on it, and where the cursor is, before each key.
- **`BREAK`** comes from NitrOS-9 twice, as a signal and as a key. Whoever takes one takes the other.
- **`SET FORMAT TO`:** the file runs like a program without parameters. `READ` in it starts another page; for each page it runs again.
- **`INSERT`** moves all records behind the new one, so it is slow in a long table. With an index in use it appends, as dBASE does.
- **`CREATE name`**, its form and the texts of all screens are our own.

Compared with dBASE III PLUS 1.1 in an emulator of a PC (`tools/dbasescreen.sh`): random programs with 30 or 40 random keys each, the whole screen and the cursor before each key. The last runs, with new numbers: `READ` 300 of 300 the
same; `EDIT`, `APPEND` and `BROWSE` mixed 637 of 640, and `APPEND` alone 100 of 100. What still differs in `BROWSE`: a few cases with a new record that is left untouched.

Rules of dBASE that are easily missed:

- After `READ` the cursor is on the last line but one, also if there was nothing to read.
- `PgDn` in `BROWSE` goes on from the lowest line that the cursor could reach. Records that the arrow brings in at the top do not count, until the cursor goes down again.
- A `Y` or `N` typed into a logical field of a table stays `Y` or `N`; for a variable it becomes `T` or `F`.
- `EDIT` shows a long field if its first line is on the page, also if the others go below it.

Where we differ from dBASE, and mean to:

- `Esc` (`BREAK`) also goes on after "press SPACE". After a mistake is put right, the message at the bottom comes back at once.
- `@S` counts only for its own field. A field of 80 or more characters does not write over the other rows of `BROWSE`.
- If the key of the index changes in `BROWSE`, the rows stay as they are until the page changes.
- `-.29`, typed into four places, is then shown by `?` as `-0.29`.

`TRANSFORM()` was compared with Harbour in 105 cases; 7 differ, and stay: a number too long for `@E 9.999,99`, `@E` and `@D` for text, `@R` for a date, letters in the picture of a logical value.

Menus, `VALID`, `WHEN`, `KEYBOARD`, `SET FORMAT`, `INSERT` and the form of `CREATE` were not compared with anything: their tests (`tests/screen/`) say what we think is right. On the CoCo one program with all sorts of keys (`coco.prg`), typed in VCC
with 512K and with 2 MB, ended with what the Mac shows. Not tried there: whole screens key by key, other window sizes, a real CoCo.

Starting takes 0.7 seconds longer than before this step; programs without screens run as fast as they did. The program is 185K in seventeen pages, and some 12K are left for the text of variables (measured in the same way it was 15K after step 4).

## How step 6 is made

`text.c` has where else output goes and text files, `memo.c` memos, `word.c` the text editor, `form.c` the files `.frm` and `.lbl`, `report.c` `REPORT FORM` and `LABEL FORM`, `design.c` the forms to make them.

- **Output** has one way: `out()` and `newline()`. A single byte says if there is more than the screen, so a program without paper hardly notices.
- **Memos** are read from their file as they are needed, by a value that only knows where they begin. `REPLACE` uses the old place again if the new text fits; the editor always writes behind the end, so that `BREAK` in `EDIT` finds the old text.
- **The editor** keeps the text as it is in the file and where each line on the screen begins; after a key only the lines that changed are written. A build with `-DCHECK` compares the screen with a new one after each key.
- **Pages** of a report: a group wants room for 2 lines, or 5 if it has subgroups, a total for 2; the first record stays with the heading of its group; a page that is new is not left again before something is on it.
  This was found with 960 reports made for the purpose.
- **The forms** and the texts of `CREATE REPORT` and `CREATE LABEL` are our own.

Compared with dBASE III PLUS 1.1: 320 random reports and 370 random label runs, all the same but for the last digit of some sums; dBASE prints the same as we do with files that our forms made (303 of 304, 160 of 160 labels). 640 random forms, typed
key by key into our screens, gave files with exactly what was wanted. 32 random programs with memos against Harbour: what differs is one rule, below. The editor: 400 times 400 random keys against a new picture of the screen.

Where we differ from dBASE, and mean to:

- Numbers are rounded in decimal, halves away from zero; dBASE rounds what is binary, so `-3.25` with one decimal is `-3.2` there. The widths of numbers are Clipper's: `STR(qty)` is as wide as the field, not 10.
- `SDF` and `DELIMITED`: `FOR` counts in `APPEND FROM`, too; a last line without an end is taken; dates and logical values are checked; no CTRL-Z at the end of files.
- A memo that ends with a line end is not followed by an empty line in `LIST`.
- If the headings of a report leave only three lines of a page or fewer, pages may break elsewhere.
- Logical values may be groups and stand on labels.

Harbour takes a word that ends exactly at the width of a line of a memo to the next line. We leave it, as dBASE does.

On the CoCo in VCC, with 512K and with 2 MB: all of `tests/`; by hand a report and labels made in the forms and printed, the text editor, a memo in `EDIT`, and `/p` over the serial line that VCC emulates. Not tried: a real printer, a real CoCo,
a disk that is full while a memo is written.

The program is 237K in 22 pages. It starts a second later than after step 5, programs take 4 to 8 % longer, and some 10K are left for the text of variables (it was 12K).

## How step 7 is made

**Tables for several processes** are in `share.c`. What NitrOS-9 6309 Level 2 does was tried first, with two processes:

- Reading through a path that is open for writing locks what was read, until the next access. A path has one lock. Reading through a path that is open only for reading locks nothing, but is refused where another has a lock.
- `SS.Lock` for the whole file stays while the path reads, writes and makes the file longer. Length 0 gives it back. With `SS.Ticks` 1 a refusal (252) comes at once, else after that time.
- All locks behind the end of a file count as the same one, so dBASE's way on a PC, locks far behind the end, does not work.
- Opening a file for oneself alone (mode $40) is refused if anybody has it open, but does not keep out those who come later.
- Two paths of one process do not lock out each other. A file that is open cannot be deleted. The locks of a process that ends are gone.

So:

- **The gate:** who works with a shared table locks all of the `.dbf`, until a key is waited for, or for 100 statements of a program. That way everybody sees a table, its indexes and its memos only as they are when a command is done.
  All shared tables that a process has open are locked together or not at all, so two processes cannot wait for each other. Who does not get them within 15 seconds or so gets error 108.
- **The cache forgets:** four bytes in the header, from 16 on, which dBASE keeps for networks, count the changes. If the number is another one when the gate opens, all pieces of that table are read anew.
- **`RLOCK()` and `FLOCK()`** lock a byte for each record, or all of it, in a file of its own, `name.lck`. So a record that is locked can still be read. The file stays when the table is closed; `ERASE` takes it along.
- **Alone** means open for oneself and locked. During `RUN` the lock is given back, so that another program can read or copy the table; a bit in the header keeps other xBases out. If the owner is gone, the bit is ignored.
- **`EDIT` and `BROWSE`** lock a record when it is changed for the first time, and only if it is still what the screen shows. If not, the change is refused and the new values are shown.

### What NitrOS-9 does when several open one file

Found on 2026-12-28 with COBOL's `tools/sharetest.sh`, which has five programs open and close one table all the time. xBase 0.1 and 0.2 did not know this: tables that several change at once could be damaged there, now and then, when one of them opened or closed the table
at the wrong moment. All of it is in `disk.c`, in `rawshare`, `early`, `longer` and `diskclose`. The first two of these were shown with a small assembler program, on NitrOS-9 3.3.0 with a 6309 and a 6809; the source of its RBF explains them. The others are what helped, or precautions.

- **Opening for change, closing and growing** each read the file's descriptor sector, change it and write it. If two do that at once, a piece that was just added to the file is lost. So: only while all of the file is locked. To open it, it is locked by way of a second path that only reads.
- **A path that is being opened** has the size of the directory, and whoever opens the file at that moment takes over that size; closing the file writes it to the disk. So the size from the second path counts, and that one is opened again if its size is the directory's.
- **Closing** a path that stands at the end of the file gives sectors behind it back. A test with two paths that both change the file did not do any harm; as a precaution we go to the beginning first.
- **The descriptor** could still be in the path's buffer after the file got longer, and be used again although another process has changed it. A test did not show that; as a precaution we read something.
- **The last sector** stays in the path's buffer, too, and a seek within it does not forget it. So: seek to two different sectors when a lock is given back.
- **Who had to wait for a lock** may go on without having it. So: `SS.Ticks` 1, and try again.
- **A path that only reads** does not see that the file got longer.
- Those who share a table have `name.lck` open. That way somebody who reads without locks, and somebody who shares, notice each other.

The rules are Clipper's, tried with Harbour: any attempt to lock gives up the lock before it, unless one has the whole file; a refused `USE` or `APPEND BLANK` sets `NETERR()` and the program goes on. With `ON ERROR` that is called, as in dBASE.
From dBASE is that commands for many records lock the file by themselves; Clipper wants an `FLOCK()` first.

Tested on the Mac with 4 and 6 processes at a time (`tools/sharetest.sh`): all changes of all processes are in the table, both trees and the memos are in order, and no command ever saw half of another one. Two mistakes that were put in on purpose
were found by it. On the CoCo in VCC with 2 MB: the same with two processes, whose new records came mixed. Not tried there: more than two, `EDIT` and `BROWSE` with somebody else at the same table, a second terminal.
With 512K the second xBase does not fit.

Programs that share nothing take at most 3 % longer than after step 6 (one test in each statement); the start and the memory for variables are as they were. The program is 245K.

## Memory

The program is in pages outside the 64K. Inside are, at most 40K together: variables, the machine's stack, one record for each table that is open, the
line that is typed, and what the screen's fields need. Limits are dBASE III's where nothing is said: 128 fields and 4,000 characters in a record, 10 tables, 7 indexes for
each, 256 variables. With 512K, NitrOS-9 has 416K free. If the program takes 150K (guess; ISLISP has 186K), over 200K are left for cache and programs' codes.

## How it is tested

- **Harbour** runs the same programs on the Mac and must print the same, for all that Clipper has: expressions, functions, `STR()`, `TRANSFORM()`, order of
  records, and the `.dbf` files, compared byte for byte but for the date in them. Each difference is looked at; one that is wanted is written down here.
- What only the prompt of dBASE has (`LIST`'s and `DISPLAY`'s layout, `SET TALK`) Harbour does not show. There we go by the manuals, and say so.
- **dBASE III PLUS 1.1** in an emulator of a PC runs programs with indexes; the `.ndx` files are compared, too. A checker of our own walks each tree.
- The Mac version runs with C's checks for memory on. The CoCo version runs the same tests in VCC, with 512K and with 2 MB. Screens are compared as pictures.
- No program or text of others goes into this repository.

## Steps

1. **Done.** The prompt: expressions, `?`, variables, dates, the functions for them, `SET` for what is shown.
2. **Done.** Tables: `CREATE` from a list of fields, `USE`, `LIST`, `DISPLAY`, `GO`, `SKIP`, `APPEND BLANK`, `REPLACE`, `DELETE`, `PACK`, `LOCATE`, `COUNT`, `SUM`, `COPY`, `APPEND FROM`; `FOR`, `WHILE` and
   the scopes; ten areas; the cache.
3. **Done.** Programs: `DO`, `IF`, `DO CASE`, `DO WHILE`, `FOR`, procedures, parameters, functions, `LOCAL`, arrays, macros, `ON ERROR`, `BEGIN SEQUENCE`.
4. **Done.** Order: `INDEX`, `SEEK`, `SET RELATION`, `SORT`, `TOTAL`, `UPDATE`, `JOIN`.
5. **Done.** Screens: `@ ... SAY ... GET`, `READ`, pictures, `RANGE` and `VALID`, menus, `EDIT`, `BROWSE`, `APPEND`, and the form for `CREATE`.
6. **Done.** Paper and the rest: memos, `REPORT FORM`, `LABEL FORM`, `SET PRINT`, text files in and out, `RUN`.
7. **Done.** Sharing with locks, disks to publish, examples.

8. **Done** (2026-12-27). What was left out before:
   - `STATIC` belongs to the statement that made it: the first time that is reached its values are worked out, later a call only gets a variable that refers to the one that is kept. It goes when the program is forgotten.
     Clipper wants constants there and works them out before the program starts; ours may be anything. `STATIC FUNCTION` and `STATIC PROCEDURE` are taken as if `STATIC` were not there.
   - `SUSPEND`, or `S` after an error, is a prompt inside of the program: `RESUME` goes on with the next statement, `CANCEL` ends all.
   - `ON KEY command` is as dBASE III PLUS has it, which was tried: between two statements, if there is a key that nobody has read, the command runs; it must read the key (`INKEY()`), or it comes again and again.
     It is not called while it runs already. Different: BREAK is not a key for it, in dBASE `ESC` is `ON ESCAPE`'s and then `ON KEY`'s, too.
   - A number that lacks one place loses the 0 before its point, as in dBASE: -0.3 is `-.3` in a field that is three wide, and there is no error. Only `STR()` gives `***`, as Clipper's does.
   - `BROWSE FIELDS`: 60 random programs with 40 keys each showed the same as dBASE III PLUS, key by key.

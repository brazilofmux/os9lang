# COBOL: the design

Written 2026-12-27, before anything is built. Figures were measured in VCC, a 6309 at 1.79 MHz; one marked "guess" was not.

COBOL for a CoCo 3 with a 6309 and NitrOS-9 Level 2: programs with screens to fill in, that work on the same tables as our xBase, and print reports.

## Which language

- **COBOL-85,** with its `END-IF`, `EVALUATE` and `PERFORM` in line.
- **`SCREEN SECTION`,** from the beginning. COBOL-85 has none: the compilers for small computers had it, and the standard only in 2002. Ours is that of Microsoft COBOL 5.0, which was Micro
  Focus's, as far as the 2002 standard does not say otherwise. Also theirs: `ACCEPT` and `DISPLAY` with `AT` or `LINE` and `COLUMN`, `CRT STATUS`, `LINE SEQUENTIAL` files, `COMP-3` and `COMP-5`, `GOBACK`.
- **`REPORT SECTION`,** a module of COBOL-85 that a compiler may leave out. A later step, but nothing before it may be in its way.
- Source lines in the old columns, or free (`-free`). `COPY` with `REPLACING`.
- **Not:** `ALTER`, segments, the communication and debugging modules, objects, `EXEC SQL`, and what later standards added, but for screens and some functions.
- What the compiler does not know it refuses, with the line and the word. It never leaves something out silently.

What programs use was counted in 773 programs of X-COBOL, a public collection from GitHub. Many are from mainframes, so it is no picture of the small computers of 1990:

| | in % of the programs | | in % of the programs |
|---|---|---|---|
| `MOVE`, `PERFORM`, `DISPLAY` | 79, 71, 59 | `STRING`, `UNSTRING`, `INSPECT` | 18, 7, 6 |
| `CALL`, `LINKAGE SECTION` | 34, 48 | `SCREEN SECTION` | 8 |
| `COPY` | 43 | indexed files, relative ones | 8, 1 |
| `EVALUATE` | 27 | `SORT`, `SEARCH` | 1, 1 |
| `OCCURS`, `REDEFINES` | 24, 16 | `REPORT SECTION` | 0.4 |
| `GO TO`, `PERFORM ... THRU` | 12, 10 | `ALTER` | 0.1 (one program) |

## A compiler, on `crun`

`cobol club.cob` makes `club`, and `crun club` runs it. Nothing new is needed below it:

    cob1     written in our C: reads COBOL, writes what c1 writes for C
    c2n, c3  as for C and Pascal: native code, and the program from it and the library
    coblib   the runtime, in C and assembler; c3 takes from it only what the program uses

- That is how Pascal came to `crun`. So `crun`, `c2n` and `c3` stay as they are, and there is no new instruction (`crun` has 24 bytes left).
- `cob1` keeps names, pictures and `COPY` files in blocks of memory outside the 64K, as xBase keeps its cache.
- Its size is a guess: 6,000 to 8,000 lines of C, 130K to 180K. xBase is 11,200 lines and 248K, so it fits. Compiling should go about as fast as for Pascal, some 4 lines in a second (guess).
- `CALL "NAME"` with a literal is bound by `c3`; so a program can be made of several files. `CALL` of a name in a variable finds only what was bound in. `CANCEL` sets the values back.

### Paragraphs

`PERFORM A THRU C`, `GO TO`, and simply running on into the next paragraph do not fit functions. So:

- **Each paragraph is a function.** It returns 0 to go on with the next one, or the number of the paragraph where a `GO TO` leads.
- `PERFORM` is a small loop: call a paragraph; if it returns a number, go there; else, if it was the last of the range, done; else the next.
- That gives `GO TO` out of a range and back its usual meaning. Ranges that overlap, which the standard leaves open, end where the innermost `PERFORM` says.
- **Pages come by themselves:** `c3` spreads functions over pages of 7,680 bytes. A paragraph that is too long for one is cut between two sentences: the first half runs on into the second.
- One paragraph without a `GO TO` out of it, the most frequent case, is called directly.

A `PERFORM` by way of the loop took 0.24 ms, and 0.40 for `THRU` with two paragraphs (native code; an empty body but for a counter).

### Data

All of `WORKING-STORAGE` is one area in the 64K, laid out as the standard says, so that `REDEFINES`, group moves and `CALL` work as they must. Room for it: about 25K to 30K (guess).
A table that needs more is refused at first. If programs want it, `OCCURS` on level 01 could go outside the 64K later.

## Numbers

18 digits, exactly. Fields are what COBOL says: a digit a byte, the sign in the last one (as Microsoft COBOL has it: `p` to `y` for -0 to -9), or `COMP` and `COMP-5` binary, `COMP-3` packed.

How to add two such fields? Both ways were written in assembler and timed (microseconds, the call from C included; 1,500 random sums were right):

| digits | add as digits | to 64 bits | 64 bits to digits | to 32 bits | 32 bits to digits |
|---|---|---|---|---|---|
| 5 | 290 | 670 | 680 | 500 | 540 |
| 9 | 350 | 910 | 940 (from P-code's time) | 650 | 730 |
| 18 | 480 | 1,390 | 1,470 (the same) | | |

By way of binary a sum needs two conversions there and one back: 2.0 ms for 9 digits, against 0.35. So:

- **`ADD`, `SUBTRACT`, `MOVE` and comparing work on the digits.** That is what COBOL programs do most.
- **`MULTIPLY`, `DIVIDE` and `COMPUTE` use 64 bits** and, where that is not enough, a slower way with more. No `double` anywhere, so no cent is lost.
- **`COMP` fields of up to 4 digits are C's `int`,** and up to 9 its `long`: counters and subscripts cost what they cost in C. The manual will say so, as it makes loops many times faster.
- `ROUNDED`, `ON SIZE ERROR`, and cutting off what does not fit, as the standard says.

## Screens

What makes COBOL worth having beside xBase. A screen is described once, with its fields, colours and pictures:

    01  MEMBER-SCREEN.
        05  BLANK SCREEN.
        05  LINE 3 COLUMN 5  VALUE "Name".
        05  LINE 3 COLUMN 15 PIC X(20) USING MEMBER-NAME.
        05  LINE 4 COLUMN 5  VALUE "Dues".
        05  LINE 4 COLUMN 15 PIC ZZ9.99 USING MEMBER-DUES REVERSE-VIDEO.

`DISPLAY MEMBER-SCREEN` shows it, `ACCEPT MEMBER-SCREEN` lets one fill it in. The compiler makes a table of it, and one routine works through the table.

- **Clauses:** `LINE` and `COLUMN` with `PLUS`; `VALUE`, `FROM`, `TO`, `USING`; `BLANK SCREEN` and `LINE`, `ERASE`; `HIGHLIGHT`, `REVERSE-VIDEO`, `UNDERLINE`, `BLINK`, the two colours;
  `AUTO`, `SECURE`, `REQUIRED`, `FULL`, `BELL`, `BLANK WHEN ZERO`, `JUSTIFIED`, `OCCURS`.
- **Keys:** down goes to the next field, up goes back, Enter ends from any field, and so do BREAK and the function keys. `CRT STATUS` says which it was. The CoCo has F1 and F2; ALT with a digit stands for the others.
- **Numbers are typed as one writes them:** `5` in `ZZ9.99` is 5.00. Microsoft's editor made 500.00 of it, unless one typed the point. Its other rules are known key by key, and followed where they do not surprise.
- Only what changed is sent to the window. The field editor, `lib/edit.c`, follows that of github.com/brazilofmux/slow32-public. Both windows, 80 and 40 columns.

## Files, and xBase

**An indexed file is a table of xBase,** a `.dbf` with an `.ndx` for each key. Not a filter or an export: it is the only format. So `xbase` can list, edit and report what a COBOL program wrote, and
the other way round, and nobody has to write a second index.

| COBOL | in the table |
|---|---|
| `PIC X(20)` | `C`, 20 |
| `PIC S9(5)V99`, also `COMP` and `COMP-3` | `N`, 9 wide, 2 decimals: text, as xBase wants it |
| `PIC 9(8)` for a field that is a date in the table | `D` |
| a group | its items |
| `OCCURS 12` | twelve fields: `SALES1` to `SALES12` |
| `REDEFINES` | nothing: it is there already |
| `MEMBER-LAST-NAME` | `MEMBER_LAS`: 10 characters; a number at the end if there are two such |
| `RECORD KEY`, `ALTERNATE KEY` | `.ndx`: the key's expression is one that xBase can work out |

- `READ` moves the fields into the record, `WRITE` and `REWRITE` back. dBASE III's limits hold: 128 fields, 4,000 characters, keys of 100. The compiler refuses a record beyond them, and tells why.
- `DELETE` marks a record, as xBase does, and COBOL does not see marked ones. A `WRITE` with the key of a marked record takes its place.
- **A relative file is a table without an index:** the relative key is the number of the record. Gaps are marked records.
- **`cobol -fd club.dbf`** writes the `FD` and record of a table that exists already, for `COPY`.
- `OPEN` compares the record with the table: file status 39 if they do not agree. Names may be different.
- Two programs at a time: locks as in xBase, in the same places in the file, so that COBOL and xBase respect each other.
- For this, `disk.c`, `share.c`, `ndx.c` and a part of `table.c` become a library for both. xBase's tests show whether it is still what it was. They are some 50K of object files, so a program
  with indexed files will have 50K to 70K (guess), and take a second longer to start.

Sequential files are plain: records of fixed length one after another, or lines of text (`LINE SEQUENTIAL`). `SORT` is xBase's way of sorting, with temporary files.

## Reports

`REPORT SECTION` describes pages as a screen is described: headings, detail lines, control breaks with their totals. `GENERATE` is then all a program needs to say. The compiler makes functions of the groups, and one
routine counts lines and pages. Whole module: `CONTROL`, `SUM`, `GROUP INDICATE`, `NEXT GROUP`, `USE BEFORE REPORTING`.

## Is it right

There has never been so much to ask, and each knows something else:

- **The author's own COBOL compiler** (`cobol/` in github.com/brazilofmux/slow32-public, MIT). It passes NIST's tests. It is many times too large for a CoCo, so it is no source for this one, but its notes and its
  260 short programs with their output are.
- **GnuCOBOL** as a second opinion.
- **Microsoft COBOL 5.0** for screens, run by github.com/brazilofmux/x86's DOS: it shows a field and the cursor after every key. As dBASE III PLUS was asked for xBase. Nothing of it comes into this project.
- **NIST's CCVS-85,** the official tests: 348 programs. Those for what we have must pass; how many fit into a CoCo will be seen.
- Random programs: arithmetic, pictures, moves, keys typed in fields.
- For files, our own xBase and dBASE III PLUS: do they read what COBOL wrote, and is the index in order.

## Steps

Each ends with something that runs on the CoCo.

1. **The language:** `DATA DIVISION` with pictures, `REDEFINES` and `OCCURS`; `MOVE` with editing, `ADD` to `COMPUTE`, `IF`, `EVALUATE`, `PERFORM`, `GO TO`; `DISPLAY` and `ACCEPT` as lines; `COPY`. Then time it,
   and measure how much room there is for data, before the rest is built on it.
2. **Screens:** the whole of `SCREEN SECTION`, `ACCEPT` and `DISPLAY` at a place, `CRT STATUS`, colours.
3. **Files:** sequential, lines, printing; `FILE STATUS`, `DECLARATIVES`.
4. **Tables:** indexed and relative files as xBase's, `-fd`. The example: a club's members, entered in COBOL, listed in xBase.
5. **The rest of the language:** `CALL` and `LINKAGE`, `STRING`, `UNSTRING`, `INSPECT`, `SEARCH`, `INITIALIZE`, parts of a field `NAME(1:5)`, the usual `FUNCTION`s.
6. **Reports:** the whole of `REPORT SECTION`.
7. **`SORT` and `MERGE`,** locks, NIST's tests again, examples, the disk. There is room on disk 3, with Pascal: 376K.

## What could go wrong

- **`cob1` gets too large.** Then it becomes two programs, data and procedures.
- **Too little room for data** in programs with screens and tables together: the cache is outside the 64K, but `WORKING-STORAGE` and the records are not. To be known after step 1, not at the end.
- **The words.** COBOL-85 has some 350 reserved words, and more ways to say a thing than any of our languages: "the language is done" is only true when the tests say so.

## Step 1, as it is (2026-12-27)

The language is there: `cobol prog` compiles `prog.cob` on the CoCo, and writes the same bytes there as the compiler does on a modern computer.
(What was still missing then is in step 5.)

Milliseconds for one statement, in the emulator, with the loop around it:

| Statement | ms |
|---|---|
| `ADD` of two fields with 9 digits | 1.0 |
| the same with `COMP-3` | 1.1 |
| `ADD 1` to a `COMP` field | 0.1 |
| `MOVE` to an edited field | 1.1 |
| `IF A > B` | 0.8 |
| `MULTIPLY`, `DIVIDE` with `GIVING` | 2.7, 5.5 |
| `COMPUTE B ROUNDED = A * U / 3` | 4.0 |
| `PERFORM` of an empty paragraph | 0.6 |

A small program can have a table of 42K; one of 44K does not start. Compiling takes 21 seconds for a program of 84 lines and 78 for one of 456.

## Step 2, as it is (2026-12-27)

All clauses above are there, groups in groups, `OCCURS`, tables with a subscript, `FROM` together with `TO`, `ACCEPT` and `DISPLAY` with `AT 0510`, `LINE` and `COLUMN` and what goes `WITH` them, a screen `AT` another place, `CRT STATUS`,
`CURSOR`, `ON EXCEPTION` and `ON ESCAPE`. `LOWLIGHT` and `PROMPT` are read, but nothing comes of them.

| Key | |
|---|---|
| down, up | the next field, the one before |
| left, right | in the field, and at its end on to the other |
| Enter | done: `CRT STATUS` 0000 |
| F1, F2; ALT-1 to ALT-9, ALT-0 | done: 1001 to 1010. F1 and F2 are ALT-1 and ALT-2 |
| shift-up, shift-down | done: 2001, 2002 |
| BREAK | 2005: the items stay as they were |
| shift-left | takes the last character back, and puts there what was typed over |
| shift-right | clears the rest of the field |
| CTRL-left, CTRL-right | the first field; the end of what is in this one, then the last field |

- `ACCEPT` of a screen that was never shown shows all of it; otherwise only the fields, so that a message of the program's stays. A screen without fields gives 8000 and waits for no key.
- Microsoft's `ACCEPT` shows a `USING` item as it was at the last `DISPLAY`, and puts that back into it, also when the program has changed it since. Ours shows what the item is now.
- There is nothing brighter than normal on a window: `HIGHLIGHT` is yellow, or blue where the back is a light colour, unless the program names a colour.
- A program that ends leaves the cursor on the last line.

One key takes about 21 ms in a text, 14 in a number. A program with a screen is 11K larger than one without `ACCEPT`.

How it was checked: 120,000 random fields with random keys gave the same after each key as slow32-public's editor, and one mistake put in by hand was found; of its 22 programs with screens 19 compile, and the fields hold the same afterwards but
for `scrkeys` (sequences of an ANSI terminal, which no CoCo sends). Two of the 19 show numbers with a point where that one leaves it out.
Typed at a window of the emulator, 80 columns and 40: letters, digits, the arrows, those with shift, Enter and BREAK. Not tried there: F1, F2 and ALT with a digit, which the emulator's test program cannot type. Nothing was tried on a real CoCo.

## Step 3, as it is (2026-12-27)

`SELECT` with `OPTIONAL`, `ASSIGN`, `ORGANIZATION [LINE] SEQUENTIAL`, `FILE STATUS`; `FD` with `RECORD CONTAINS`, `RECORD VARYING ... DEPENDING`, `RECORDING MODE` and `LINAGE`; `SAME RECORD AREA`; `OPEN` in all four ways, `CLOSE` with `LOCK`,
`READ ... INTO`, `WRITE ... FROM ... ADVANCING` with `END-OF-PAGE`, `REWRITE`, and `DECLARATIVES`. `BLOCK`, `LABEL`, `RESERVE`, `PADDING` are read, but nothing comes of them. `C01 IS name` in `SPECIAL-NAMES` gives a new page a name.
Not yet: `OPEN ... REVERSED`, `CODE-SET`, `EXTERNAL`, `GLOBAL`. A program can have 15 files, 13 of them open at a time.

- **Names:** `ASSIGN TO "members.dat"`, or a field with the name in it. `PRINTER` is `/p`, `DISPLAY` and `KEYBOARD` are the standard output and input.
- **Records** of one length are in the file as they are, one after another. If they can have several lengths, there are four bytes before each: the length with these four, and two zeros, as on IBM's machines. `RECORD CONTAINS 80` makes all of them 80 long.
- **Lines** end as all lines of OS-9 do. Blanks at the end are not written. What does not fit into the record when a line is read is lost: status 04.
- **Printing:** a file that some `WRITE ... ADVANCING` goes to is one of lines. Each line gets its end when the paper moves, so that something can be printed over it. OS-9 cannot return the carriage without a new line: backspaces do it.
- **Errors:** status 31 (no name, or one that OS-9 does not take), 34 (the disk is full), 35 (no such file), 37 (not allowed), 61 (in use elsewhere), and the usual ones of 85. If there is no phrase, no section in `DECLARATIVES` and
  no `FILE STATUS`, the program ends and says `file status 35: members.dat`.

Records and lines of 80 characters, with the loop around them:

| Statement | ms |
|---|---|
| `READ` of a record, of a line | 3.1, 4.1 |
| `WRITE` of a record, of a line, with two `MOVE`s | 8.4, 9.0 |
| `READ` and `REWRITE` | 25 |

A program with files is about 9K larger. Compiling takes 5 % longer than before.

How it was checked: `tools/nist.sh SQ` runs NIST's tests for sequential files on the emulated CoCo. 80 of the 84 programs compile; the four others want `REVERSED`, an `ALPHABET` or
`OCCURS ... DEPENDING`. One writes no report, nor does it with slow32-public's compiler, and one writes a file of 2 MB, for which there is no room on its disk. The other 78 say of 505 tests that they are good and of none that it failed;
the reports, with the 89 tests that somebody has to look at, are line for line those of slow32-public's compiler, and the same on a 6809 as on a 6309. 224 random programs of 30 to 70 statements with four files printed the same as with that compiler and
left the same in the files; 14 of them ran on a 6809 as well. A full disk was tried.
Two things are different there on purpose: `WRITE` of a short record to a file of lines writes no more than that record, and `READ INTO` takes a record of several lengths as long as it was read. Nothing was printed on real paper, and nothing was tried on a real CoCo.

## Step 4, as it is (2026-12-27)

`ORGANIZATION INDEXED` and `RELATIVE`, `ACCESS SEQUENTIAL`, `RANDOM` and `DYNAMIC`, `RECORD KEY`, `ALTERNATE RECORD KEY ... WITH DUPLICATES`, `RELATIVE KEY`; `READ` with `NEXT` and with `KEY`, `START` with `=`, `>`, `>=`, `NOT <` and also `<`, `<=`,
`DELETE`, `WRITE`, `REWRITE`, each with `INVALID KEY` and `NOT INVALID KEY`. Not yet: `READ PREVIOUS`, `START FIRST` and `LAST`, and records of several lengths (`DEPENDING ON`). A table that is open to be changed is this program's alone, and others get status 61, if `SELECT` or `OPEN` do not say otherwise: see step 7.

- **The files:** `ASSIGN TO "club"` is `club.dbf`, `RECORD KEY` is `club.ndx`, and the alternate keys are `club1.ndx`, `club2.ndx` ... in the order in which `SELECT` has them. In xBase: `use club index club, club1, club2`. An index that is not there is made by `OPEN`. One that
  xBase did not have open while it changed the table is wrong, as in xBase; `REINDEX` helps, or deleting it.
- **`cobol -fd club.dbf >club.cpy`** writes `FD` and record of a table for `COPY`.
- **A record** has the fields of its longest 01. Numbers are written as numbers, but not where the same place is described as something else, too (`REDEFINES`, another 01): then the field is of type `C` and has the characters as they are in memory, so that nothing gets lost.
  What is no number in a numeric item, such as blanks, is a number when it comes back. An item of more than 254 characters gets several fields. Too much for a table, and refused: 129 fields, 4,000 characters, a number of 20 characters (`S9(16)V99`), a key of 101, an eighth key.
- **A key** is an expression of xBase's: the field itself, `CODE+NAME`, `STR(NO,4)+NAME`, `SUBSTR(NAME,1,3)`, `DTOS(BORN)`. A key that is one number is in the order of numbers, also below 0. In a key of several fields a number must not have a sign.
- **`DELETE`** marks the record, and its place is used again by a `WRITE` with the same `RECORD KEY`. `PACK` in xBase takes the others away.
- What was changed goes to the disk when the program waits for somebody's `ACCEPT`, and at `CLOSE`. Break in between can leave a wrong index behind: delete it.
- **The disk is full:** status 34. `CLOSE` then keeps the records for which there was room, and the next `OPEN` makes the indexes again.

A program with indexed files is about 35K larger than one without: 36K to 42K, and that of the example, with its screens, 52K. Most of it is xBase's: `disk.c` and `ndx.c` are used by both. In a table of 500 records of 85 characters with two keys (6309, with the loop):

| Statement | ms |
|---|---|
| `READ NEXT` | 5 |
| `READ` by key | 26 |
| `READ` by key and `REWRITE` | 64 |
| `WRITE`, one key | 53 |

(xBase needs 63 for `APPEND BLANK` and `REPLACE`.) The compiler takes as long as before.

The example is `examples/roster.cob`: the members of a club are entered, looked for and changed on a screen; `xbase roster` lists them.

How it was checked:

- **NIST:** `tools/nist.sh IX` and `RL`. Of 42 and 35 programs 36 and 30 compile; the others want an `ALPHABET`, `OCCURS ... DEPENDING`, records of several lengths, or 11 keys. IX says that 345 tests of 346 are good, RL 792 of 797; none failed, and the other 6 delete themselves. A few programs are only there to be refused
  or go on with files of one that does not compile, and write no report or an empty one. The same on a 6809.
- **Random programs** with up to 400 keys, all statements, all ways of access: 263 of 264 printed what they print with slow32-public's compiler; 60 ran on a 6809. One did not, on purpose: if the record that was read last is deleted and one with the same `RECORD KEY` is written, `READ NEXT` goes on with the next key, as the standard has it.
  (Two more differences were kept out of the programs: `READ NEXT` after a `READ` or `START` that found nothing is status 46 here, and `DELETE` after a `REWRITE` that failed is 43.)
- **xBase** found 84 of the indexes to be what `REINDEX` makes. **dBASE III PLUS** listed 48 of the tables in the order of each index, found keys, appended a record and made the indexes again, all as xBase does.
- Not tried: a real CoCo, tables too large for a disk of 720K, Break while something is written.

## Step 5, as it is (2026-12-27)

- **Fields:** parts (`NAME(1:5)`, both numbers can be expressions), `OCCURS ... DEPENDING`, `RENAMES`, any expression as a subscript, `LENGTH OF`.
- **Statements:** `STRING`, `UNSTRING`, `INSPECT` (`TALLYING`, `REPLACING`, `CONVERTING`), `INITIALIZE`, `SEARCH` and `SEARCH ALL`, `ADD`, `SUBTRACT` and `MOVE CORRESPONDING`, `CALL`, `CANCEL`, `EXIT PROGRAM`, `GOBACK`.
- **`SPECIAL-NAMES`:** `ALPHABET` (with `PROGRAM COLLATING SEQUENCE`), `CLASS`, `SYMBOLIC CHARACTERS`, `CURRENCY SIGN`, `DECIMAL-POINT IS COMMA`, names of devices, and `SWITCH-1` to `SWITCH-15`: `crun prog +1` turns the first one on.
- **50 functions:** `ABS ACOS ANNUITY ASIN ATAN CHAR COS CURRENT-DATE DATE-OF-INTEGER DAY-OF-INTEGER E EXP EXP10 FACTORIAL FRACTION-PART INTEGER INTEGER-OF-DATE INTEGER-OF-DAY INTEGER-PART LENGTH LOG LOG10 LOWER-CASE MAX MEAN MEDIAN MIDRANGE
  MIN MOD NUMVAL NUMVAL-C ORD ORD-MAX ORD-MIN PI PRESENT-VALUE RANDOM RANGE REM REVERSE SIGN SIN SQRT STANDARD-DEVIATION SUM TAN TRIM UPPER-CASE VARIANCE WHEN-COMPILED`.

**`CALL`.** `cobol main sub1 sub2` compiles all three; the first file begins. `cobol -c sub1` makes only `sub1.o`, and `cobol main sub1.o` takes it as it is. A file can have several programs, also programs in programs.

- A program is looked for by its name when the `CALL` is done, so `CALL NAME` with a field works as well, and `ON EXCEPTION` says that there is none. If there is only one file, the compiler already misses a program that is not there.
- `BY REFERENCE` and `BY CONTENT`, `OMITTED`, `RETURNING`; no `BY VALUE`. An argument that `CALL` does not give has a place of its own, so that nothing else is overwritten.
- A program keeps its values until `CANCEL`, which also closes its files, or if it is `INITIAL`. `RETURN-CODE` is what the program ends with.
- `EXTERNAL` and `GLOBAL` are for items. Files cannot be shared in this way, and a `GLOBAL` table cannot have `DEPENDING`.

Not there: `ALTER` (on purpose), `GO TO` without a name, `STOP` with a literal, `SCREEN SECTION` together with `DECIMAL-POINT IS COMMA`. An expression can have 14 numbers waiting for others, as in `1 - (2 - (3 - ...))`; the compiler refuses more.

Milliseconds for one statement (6309; 500 times, and without the loop):

| Statement | ms |
|---|---|
| `CALL` with two arguments, and `GOBACK` | 1.8 |
| `STRING` of three pieces | 1.6 |
| `UNSTRING` into three fields | 8 |
| `INSPECT ... TALLYING`, 30 characters | 7 |
| `INSPECT ... CONVERTING` three characters in 30 | 14 |
| `MOVE A(N:3) TO B(2:3)` | 1.2 |
| `FUNCTION UPPER-CASE`, `MOD` | 3, 5 |

`cob1` has 158K now, and compiling takes 3 to 6 % longer: 86 seconds for the 456 lines of `tests/arith.cob`. Its variables had become too many for the 64K: two test programs could be compiled everywhere but on the CoCo. So `tools/messages.py` takes the texts of its messages out of there.

How it was checked:

- **NIST** (`tools/nist.sh`): no test failed. The programs that do not compile want what is not there.

| Module | programs that compile | tests that are good |
|---|---|---|
| NC, the nucleus | 92 of 95 | 4,366 of 4,381; 4 delete themselves, 11 are to be looked at |
| IC, `CALL` | 21 of 25 | 225 of 225 |
| IF, functions | 45 of 45 | 732 of 732 |
| SQ | 81 of 84 | 509 of 598; 89 are to be looked at |
| IX | 39 of 42 | 423 of 424; 1 deletes itself |
| RL | 30 of 35 | 792 of 797; 5 delete themselves |

  IC, IF and IX say the same on a 6809, and so did NC before `CALL` was there.
- **Random programs:** 240 with the new statements but `CALL` printed the same as with slow32-public's compiler, 120 of them on a 6809. Kept out of them: text that is no number moved to a number (`2-` is -2 here, and `1,234` is 1234), and two places where that compiler is wrong.
- Not tried: a real CoCo; `CALL` in random programs; large programs of many files.
- Later the same day three rules were put right, found by comparing with slow32-public's compiler and the standard: `REWRITE` and `DELETE` after a `WRITE` that was refused are 43; `OPEN EXTEND` of a relative file goes on behind the last record that is still there; what `INSPECT` looks for can be a number with a sign, and only its digits count.

## Step 6, as it is (2026-12-28)

The whole report module of COBOL-85: `src/report.c` makes the tables and functions, `lib/report.c` counts lines and pages.

- **`RD`:** `CONTROL` with `FINAL`, `PAGE LIMIT`, `HEADING`, `FIRST DETAIL`, `LAST DETAIL`, `FOOTING`, `CODE`. A file can have several reports, also at the same time.
- **Groups:** all seven types; `LINE n`, `PLUS n`, `NEXT PAGE`; `NEXT GROUP`; `COLUMN`, also `PLUS n`; `SOURCE`, `VALUE`, `SUM` with `UPON` and `RESET`, sums of sums; `GROUP INDICATE`. The clauses can be in any order. `VALUE` needs no picture.
- **Statements:** `INITIATE`, `GENERATE` of a `DETAIL` or a report, `TERMINATE`; `USE BEFORE REPORTING` with `SUPPRESS PRINTING`; `LINE-COUNTER` and `PAGE-COUNTER`, with `OF` when there are several.
- **The compiler looks at the page, too:** a line that is outside its part of the page, fields on top of each other, a second footing for the same control and so on are errors.

Where a group goes is as the tables of the standard say it:

- A group is never on two pages. A `DETAIL` or a `CONTROL HEADING` can go down to `LAST DETAIL`, a `CONTROL FOOTING` to `FOOTING`.
- `NEXT GROUP 5` when line 5 is behind us: the next page, and what comes there begins behind line 5.
- `TERMINATE` is a break of the most major control. With `FINAL`, the `NEXT GROUP` of a lower footing does not count then.
- `LINE NEXT PAGE` does nothing on a page that has no body group yet.
- There is no form feed: a page is `PAGE LIMIT` lines, the last one, too. Without `PAGE` it has no end.

Not there: what COBOL 2002 added (`PRESENT WHEN`, `OCCURS` and `VARYING` in a report), `GLOBAL` reports. A line has 256 characters at most.

300 lines with four fields each take 4 seconds on a 6309, loading the program included. `cob1` has 179K now; it takes 2 % longer for programs without a report.

How it was checked:

- **NIST:** RW, 40 of 40 tests are good. The numbers of the other modules did not change.
- `tests/reports1` is a usual report, `tests/reports2` has the odd cases, looked at line by line; `tests/wrongrp*` are the errors. All tests pass on a 6309 and a 6809, and the compiler on the CoCo writes the same as here, also for NIST's four programs.
- **Random reports:** 114 against slow32-public's compiler. 107 were the same. It refuses 3 because `GENERATE` of a report needs `CONTROL`, which ours now says as well. In 4 it puts one group on two pages.
  Kept out of them, because the two differ there and we follow the tables: control footings of several lines or between `LAST DETAIL` and `FOOTING`, `LINE n` and `LINE NEXT PAGE` of a `DETAIL`, `NEXT GROUP n`, `NEXT GROUP NEXT PAGE` of a `REPORT HEADING`, a `SUM` of a sum that has `RESET`.
- Still open: a sum with `RESET ON` a higher control, added up in a higher footing. We add it each time its own footing comes, that compiler only when it becomes 0.
- Not tried: a real CoCo, a real printer; random reports on a 6809.

## Step 7, as it is (2026-12-28)

### `SORT` and `MERGE`

`SORT` and `MERGE` of files, with `USING`, `GIVING`, `INPUT PROCEDURE`, `OUTPUT PROCEDURE`, `RELEASE`, `RETURN`, `DUPLICATES IN ORDER`, `COLLATING SEQUENCE`, and `SORT` of a table. `lib/sorter.c` does it with xBase's sort (`../xbase/src/sort.c`), and the command `dsort`
(`../sort`), which works by control statements as DFSORT does, uses the same. NIST's ST: 277 of 277 tests are good.

### Tables that several programs change at once

- **`SELECT`:** `SHARING WITH ALL OTHER` or `NO OTHER`; `LOCK MODE IS MANUAL`, `AUTOMATIC` or `EXCLUSIVE`, `WITH LOCK ON [MULTIPLE] RECORDS`. `LOCK MODE` without `SHARING` means `ALL OTHER`. `OPEN I-O SHARING WITH ... file` counts more than `SELECT`.
- **Statements:** `READ`, `WRITE`, `REWRITE`, `DELETE` with `[NO] LOCK`, `IGNORING LOCK`, `ADVANCING ON LOCK`, `RETRY n TIMES`, `FOR n SECONDS` or `FOREVER`, where the standard of 2023 has them; `RETRY` also in `OPEN`; `UNLOCK file`.
- **Status:** 51: somebody else has locked the record. 61: the table is open in a way that does not go together with this. 53: the program has no path left for one more lock. 54: more than 8 locks of one file.
- Only indexed and relative files have locks. `SHARING WITH READ ONLY` is not there. `OPEN OUTPUT` is always alone.
- `OPEN INPUT` without `SHARING` reads without locks, as fast as before, and is refused while somebody has the table open to share it; and the other way round.
- **With xBase:** the same locks, in the same file `name.lck`, so both can work with a table at the same time. xBase must be the one of this version: older ones do not open the `.lck` first, and see below.

How it works is as in xBase (`../xbase/docs/design.md`, "How step 7 is made"), but the table is ours only for one statement. A record that is locked costs a path, because NitrOS-9 keeps one lock for each path.

How it was checked: `tools/sharetest.sh` lets three COBOL programs, xBase and one that only reads work with the same table at the same time, under NitrOS-9, with random steps. What they say they did must be in the table at the end, the indexes must be in order and complete,
and nobody may see half a change. It found what "What NitrOS-9 does when several open one file" in xBase's document is about; since then 280 runs on a 6309 and 30 on a 6809 were all good. Without the lock of the table, all of them fail.
Two programs of slow32-public's tests for locks say the same with its compiler, but for the number of locks. NIST's numbers are those of step 5; ST is new.
Not tried: a real CoCo, more than five programs at once, a table on a floppy that gets full while several write to it, and a hard disk of a real driver.
`IX215A` stops with status 30, as it did before: with its variables there is no room in the 64K for the window to the cache.

### Reports, later

A field can have several `SUM`s, each with its own `UPON`; a `DETAIL` that is named twice behind `UPON` is added twice; and the name of a line or of a group of fields can stand behind `OF`: `SUM TOTAL OF FIRST-LINE`. `tests/reports3` has these.

### Examples and the disk

`examples/` has `hello`, `sales` (`SORT` and a report with control breaks), `roster` and `tickets` (locks). COBOL and its library need 378K, too much beside Pascal, so they have a disk of their own with `dsort`: os9lang-4, and os9lang-6809-3.
All examples were compiled and run from these disks in the emulator, `roster` there only compiled. Seconds to compile, on a 6309: `hello` 18, `sales` 41, `tickets` 46, `roster` 59; on a 6809 about 1.7 times that. `sales` runs for 3.5 seconds.

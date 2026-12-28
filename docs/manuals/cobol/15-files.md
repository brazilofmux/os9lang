# Files {#files}

This chapter is about files that are read from the beginning to the end: records of fixed length, and lines of text. Those with keys are tables of xBase, in chapter 16.

## SELECT {#select}

`SELECT` [`OPTIONAL`] *file* `ASSIGN` [`TO`] *where* [*clauses*] `.`
:   Each file has one, in `FILE-CONTROL` of the `INPUT-OUTPUT SECTION`. The clauses can be in any order. With `OPTIONAL` the file need not be there when it is opened to be read.

*where* is one of these:

| | |
|--------------|--------------------------|
| `"stock.dat"` | the name of the file, as the shell takes it: also `"/d1/stock.dat"` |
| an item | the name is in it when `OPEN` comes |
| `PRINTER` | `/p` |
| `KEYBOARD`, `DISPLAY` | the standard input and output |

`DISK` or `DISC` in front of the name is allowed. The other clauses:

[`ORGANIZATION` [`IS`]] [`RECORD`] `SEQUENTIAL`
:   Records, one after another. That is what a file is if nothing is said.

[`ORGANIZATION` [`IS`]] `LINE SEQUENTIAL`
:   Lines of text, as an editor writes them.

[`FILE`] `STATUS` [`IS`] *item*
:   Two characters that say after each statement how it went (section 15.8).

`RESERVE` *n* `AREAS`, `PADDING` [`CHARACTER`] [`IS`] *c*, `RECORD DELIMITER` [`IS`] *name*
:   Are allowed, and do nothing.

In `I-O-CONTROL`, `SAME RECORD AREA FOR` *file* ... gives the records of these files the same place in memory. What else can be there is passed over.

A program can have 15 files, of which 13 are open at a time.

## FD {#fd}

`FD` *file* [*clauses*] `.`
:   Then come the records of the file, each with level 01. All of them have the same place: they are different descriptions of what was read last, or is to be written.

`RECORD` [`CONTAINS`] *n* [`CHARACTERS`]
:   All records are so long, whatever the descriptions say.

`RECORD` [`CONTAINS`] *n* `TO` *m*, `RECORDING MODE` [`IS`] `V`
:   They have different lengths. `F`: they have not.

`RECORD` [`IS`] `VARYING` [`IN`] [`SIZE`] [[`FROM`] *n*] [`TO` *m*] [`CHARACTERS`] [`DEPENDING` [`ON`] *item*]
:   The same. *item* says before `WRITE` how long the record is, and after `READ` how long it was.

`LINAGE`
:   Pages: section 15.7.

`REPORT`, `REPORTS`
:   Reports: chapter 19.

`BLOCK CONTAINS`, `LABEL RECORDS`, `VALUE OF`, `DATA RECORDS`
:   Are allowed, and do nothing.

If all records have one length, the file has them one behind the other and nothing else. If their descriptions have different lengths, or the clauses say so, there are four bytes before each: the length, these four included, in the first two, and two zeros. That is how IBM's machines have it.

## OPEN and CLOSE {#open}

`OPEN` `INPUT` / `OUTPUT` / `I-O` / `EXTEND` *file* ... ...
:   `INPUT` to read; `OUTPUT` makes a new file, and an old one is lost; `I-O` to read and change; `EXTEND` to go on writing at the end.

`CLOSE` *file* [[`WITH`] `LOCK`] ...
:   With `LOCK` this program cannot open it again. `REEL`, `UNIT`, `FOR REMOVAL` and `NO REWIND` are allowed, and do nothing.

## READ and WRITE {#read}

`READ` *file* [`NEXT`] [`RECORD`] [`INTO` *item*] [[`AT`] `END` *statements*] [`NOT` [`AT`] `END` *statements*] [`END-READ`]
:   The next record. `INTO` also moves it to the item.

`WRITE` *record* [`FROM` *item*] [*pages*] [`END-WRITE`]
:   `FROM` first moves the item to the record. The name is that of a record, not of the file. *pages*: section 15.6.

`REWRITE` *record* [`FROM` *item*] [`END-REWRITE`]
:   Writes the record that was read last again, in a file that is open with `I-O`. It must have the same length. Lines cannot be written again.

```{.cobol .run}
FILE-CONTROL.
    SELECT STOCK ASSIGN TO "stock.dat" FILE STATUS IS ST.
FILE SECTION.
FD  STOCK.
01  ITEM-REC.
    05  ITEM-NAME PIC X(6).
    05  PIECES    PIC 9(3).
WORKING-STORAGE SECTION.
01 ST PIC XX.
01 WHAT PIC X(9).
PROCEDURE DIVISION.
    OPEN OUTPUT STOCK.
    WRITE ITEM-REC FROM "bolts 120".
    WRITE ITEM-REC FROM "nuts  080".
    CLOSE STOCK.
    OPEN I-O STOCK.
    READ STOCK. SUBTRACT 20 FROM PIECES. REWRITE ITEM-REC.
    CLOSE STOCK.
    OPEN EXTEND STOCK. WRITE ITEM-REC FROM "screws300". CLOSE STOCK.
    OPEN INPUT STOCK.
    PERFORM UNTIL ST = "10"
        READ STOCK INTO WHAT
            AT END DISPLAY "that is all, " ST
            NOT AT END DISPLAY WHAT " " ST
        END-READ
    END-PERFORM.
    CLOSE STOCK.
```

```{.output}
bolts 100 00
nuts  080 00
screws300 00
that is all, 10
```

## Lines {#line-files}

A line is as long as its record without the blanks at its end; these are not written. When a line is read, the rest of the record gets blanks. A line that is too long loses what does not fit, and the status is `04`.

```{.cobol file="names.txt"}
Ada
Grace Hopper
```

```{.cobol .run .differs}
FILE-CONTROL.
    SELECT NAMES ASSIGN TO "names.txt"
        ORGANIZATION IS LINE SEQUENTIAL FILE STATUS IS ST.
FILE SECTION.
FD  NAMES.
01  A-NAME PIC X(6).
WORKING-STORAGE SECTION.
01 ST PIC XX.
PROCEDURE DIVISION.
    OPEN INPUT NAMES.
    READ NAMES. DISPLAY "[" A-NAME "] " ST.
    READ NAMES. DISPLAY "[" A-NAME "] " ST.
    READ NAMES. DISPLAY ST.
    CLOSE NAMES.
```

```{.output}
[Ada   ] 00
[Grace ] 04
10
```

## Printing {#advancing}

`WRITE` *record* [`FROM` *item*] `BEFORE` / `AFTER` [`ADVANCING`] *n* [`LINES`]
:   Moves the paper so many lines, before or after the record is written. With 0 the next one is written over it.

`WRITE` *record* [`FROM` *item*] `BEFORE` / `AFTER` [`ADVANCING`] `PAGE`
:   Goes to a new page: a form feed. A name for `C01` in `SPECIAL-NAMES` can stand for `PAGE`.

A file that some `WRITE` with `ADVANCING` goes to is one of lines, whatever `SELECT` says. A `WRITE` without it is `AFTER ADVANCING 1 LINE` there.

```{.cobol .run}
FILE-CONTROL.
    SELECT PAPER ASSIGN TO DISPLAY.
FILE SECTION.
FD  PAPER.
01  P-LINE PIC X(20).
PROCEDURE DIVISION.
    OPEN OUTPUT PAPER.
    WRITE P-LINE FROM "Title" BEFORE ADVANCING 2 LINES.
    WRITE P-LINE FROM "first" BEFORE ADVANCING 1 LINE.
    WRITE P-LINE FROM "second" BEFORE ADVANCING 1 LINE.
    CLOSE PAPER.
```

```{.output}
Title

first
second
```

## Pages {#linage}

`LINAGE` [`IS`] *n* [`LINES`] [[`WITH`] `FOOTING` [`AT`] *f*] [[`LINES`] [`AT`] `TOP` *t*] [[`LINES`] [`AT`] `BOTTOM` *b*]
:   In the `FD`: a page has *n* lines to write on, with *t* empty ones above and *b* below. Each can be an item. There is no form feed then: a page is so many lines.

`WRITE` ... [`AT`] `END-OF-PAGE` / `EOP` *statements* [`NOT` [`AT`] `END-OF-PAGE` *statements*] [`END-WRITE`]
:   What to do when the line *f* is reached, or the page is full.

`LINAGE-COUNTER` is the line that we are on. If there are several such files, `LINAGE-COUNTER OF` *file*.

```{.cobol .run .differs}
FILE-CONTROL.
    SELECT PAPER ASSIGN TO "paper.txt"
        ORGANIZATION IS LINE SEQUENTIAL.
FILE SECTION.
FD  PAPER LINAGE IS 5 LINES WITH FOOTING AT 4 LINES AT BOTTOM 1.
01  P-LINE PIC X(20).
WORKING-STORAGE SECTION.
01 I PIC 9.
PROCEDURE DIVISION.
    OPEN OUTPUT PAPER.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 6
        WRITE P-LINE FROM I
            AT END-OF-PAGE
                DISPLAY "after " I " at line " LINAGE-COUNTER
                WRITE P-LINE FROM "goes on" AFTER ADVANCING PAGE
        END-WRITE
    END-PERFORM.
    CLOSE PAPER.
```

```{.output}
after 3 at line 0004
after 6 at line 0004
```

## FILE STATUS {#status}

| Status | |
|----|--------------------------|
| `00` | good |
| `02` | good; there is another record with the same alternate key |
| `04` | the record that was read has another length than it should |
| `05` | an `OPTIONAL` file was not there |
| `07` | `CLOSE` said something about a tape |
| `10` | the end |
| `14` | the number of the record is too large for the `RELATIVE KEY` |
| `21` | the keys are not in order, or the `RECORD KEY` was changed |
| `22` | there is such a key already |
| `23` | there is no such record |
| `24` | there is no room for the number of the record |
| `30` | the disk or the driver has an error |
| `31` | this is no name of a file |
| `34` | the disk is full |
| `35` | there is no such file |
| `37` | that is not allowed with this file |
| `38` | it was closed `WITH LOCK` |
| `39` | the table's fields are not those of the record |
| `41` | it is open already |
| `42` | it is not open |
| `43` | no record was read before `REWRITE` or `DELETE` |
| `44` | the record has a length that cannot be |
| `46` | there is no next record, as the last `READ` found none |
| `47` | it is not open to read |
| `48` | it is not open to write |
| `49` | it is not open with `I-O` |
| `51` | another program has locked the record |
| `53` | there is no path left for one more lock |
| `54` | there are too many locks |
| `61` | another program has the file open |

## Errors {#declaratives}

`AT END` and `INVALID KEY` are for what is expected. For everything else there is a place of its own:

```
PROCEDURE DIVISION.
DECLARATIVES.
name SECTION.
    USE AFTER ERROR PROCEDURE ON file.
paragraph.
    statements
END DECLARATIVES.
```

`USE` [`AFTER`] [`STANDARD`] `ERROR` / `EXCEPTION PROCEDURE` [`ON`] *file* ... / `INPUT` / `OUTPUT` / `I-O` / `EXTEND`
:   The section is done if a statement for one of these files has an error for which it has no phrase itself; then the program goes on behind the statement. A file that is named counts more than the way in which it is open.

If there is no phrase, no such section and no `FILE STATUS`, the program ends with a message.

```{.cobol .run}
FILE-CONTROL.
    SELECT NONE ASSIGN TO "nosuch" FILE STATUS IS ST.
FILE SECTION.
FD  NONE.
01  R PIC X.
WORKING-STORAGE SECTION.
01 ST PIC XX.
PROCEDURE DIVISION.
DECLARATIVES.
FILE-ERROR SECTION.
    USE AFTER ERROR PROCEDURE ON NONE.
SAY-IT.
    DISPLAY "status " ST.
END DECLARATIVES.
MAIN SECTION.
BEGIN.
    OPEN INPUT NONE.
    DISPLAY "goes on".
    READ NONE AT END DISPLAY "never".
    STOP RUN.
```

```{.output}
status 35
goes on
status 47
```

Without them:

```{.cobol .run .differs}
FILE-CONTROL.
    SELECT NONE ASSIGN TO "nosuch".
FILE SECTION.
FD  NONE.
01  R PIC X.
PROCEDURE DIVISION.
    OPEN INPUT NONE.
    DISPLAY "never".
```

```{.output}
file status 35: nosuch
```

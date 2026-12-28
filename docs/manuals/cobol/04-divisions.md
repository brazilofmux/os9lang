# The parts of a program {#divisions}

## The four divisions {#four}

```
IDENTIFICATION DIVISION.          (or ID DIVISION)
PROGRAM-ID. name.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
SPECIAL-NAMES.  ...
INPUT-OUTPUT SECTION.
FILE-CONTROL.   SELECT ...
DATA DIVISION.
FILE SECTION.                     FD, SD and their records
WORKING-STORAGE SECTION.
LINKAGE SECTION.                  what a program is given by CALL
REPORT SECTION.
SCREEN SECTION.
PROCEDURE DIVISION.
```

Only `PROCEDURE DIVISION` must be there. The others can be left out, and so can each section; those that are there come in this order. `WORKING-STORAGE` and `LINKAGE` can also change places, and come more than once.

## IDENTIFICATION DIVISION {#identification}

`IDENTIFICATION DIVISION`, `ID DIVISION`
:   Begins a program.

`PROGRAM-ID` *name* [`IS`] [`INITIAL`] [`COMMON`] [`PROGRAM`]
:   The program's name, which `CALL` uses; it can also be a literal. `INITIAL`: it begins anew at each `CALL` (section 14.3). `COMMON` is allowed, but not needed. `RECURSIVE` is refused: a program cannot call itself.

`AUTHOR`, `INSTALLATION`, `DATE-WRITTEN`, `DATE-COMPILED`, `SECURITY`, `REMARKS`
:   With a text behind them: comments.

## ENVIRONMENT DIVISION {#environment}

The `ENVIRONMENT DIVISION` tells about the computer. Its `CONFIGURATION SECTION` has these, and `SPECIAL-NAMES` (section 4.5):

`SOURCE-COMPUTER`, `OBJECT-COMPUTER`
:   A comment, but for two phrases: `SOURCE-COMPUTER.` *name* `WITH DEBUGGING MODE` makes the lines count that have a `D` in column 7, and `OBJECT-COMPUTER.` *name* `PROGRAM COLLATING SEQUENCE IS` *alphabet* sets the order of characters.

`INPUT-OUTPUT SECTION` has `FILE-CONTROL` with a `SELECT` for each file (chapter 15), and `I-O-CONTROL`.

## DATA DIVISION and PROCEDURE DIVISION {#procedure}

The data are in chapter 5.

The procedures are sentences, which end with a period, in paragraphs, in sections. All of these are optional: a program can begin with a statement right away, and need not have sections at all.

*name* `SECTION` `.`
:   Begins a section, which goes on to the next one. A number behind `SECTION`, once for segments, is ignored.

*name* `.`
:   Begins a paragraph, which goes on to the next one or to the end of its section.

Two paragraphs can have the same name if they are in different sections. In its own section the name alone is enough; elsewhere say *paragraph* `OF` *section*.

The program begins with the first sentence that is not in `DECLARATIVES` (section 15.9), and goes on from one paragraph into the next, until a `STOP RUN` or its end.

`END PROGRAM` *name* `.`
:   The end, which is only needed if there is something behind it (section 14.4).

```{.cobol .run .whole}
PROCEDURE DIVISION.
FIRST-PART SECTION.
    PERFORM SHOW.
    PERFORM SHOW OF SECOND-PART.
    STOP RUN.
SHOW.
    DISPLAY "the first one".
SECOND-PART SECTION.
SHOW.
    DISPLAY "the second one".
```

```{.output}
the first one
the second one
```

## SPECIAL-NAMES {#special-names}

What is here gives names to things, or changes a rule for the whole program. The entries can be in any order; one period stands behind the last of them.

`DECIMAL-POINT IS COMMA`
:   The comma and the point change places, in numbers and in pictures.

`CURRENCY SIGN IS` *literal*
:   Another character than `$` for pictures.

`ALPHABET` *name* `IS` `NATIVE` / `STANDARD-1` / `STANDARD-2` / *literals*
:   An order of characters, for `PROGRAM COLLATING SEQUENCE` and `SORT`. The first three are ASCII, as it is. Else the characters come in the order in which they are named: `"ABC"`, `"A" THRU "Z"`, or numbers from 1 on; what has `ALSO` between it has the same place. The others follow behind them.

`CLASS` *name* `IS` *literals*
:   Characters that belong together: `IF CODE-1 IS` *name* asks whether all characters are among them (section 8.4).

`SYMBOLIC CHARACTERS` *name* ... `IS` *number* ...
:   Names for single characters, which are then used like `SPACE`. The numbers begin with 1, so *33* is the blank.

`SWITCH-1` [`IS` *name*] [`ON STATUS IS` *condition*] [`OFF STATUS IS` *condition*]
:   A switch, `SWITCH-0` to `SWITCH-15`, also called `UPSI-0` and so on: `crun prog +1` turns it on, and `SET` *name* `TO ON` or `OFF` changes it.

`CRT STATUS IS` *item*, `CURSOR IS` *item*
:   For forms (section 18.6).

`C01 IS` *name*, `FORMFEED IS` *name*
:   A name for `PAGE` in `WRITE ... ADVANCING`.

`CONSOLE IS` *name*
:   A name for `ACCEPT` and `DISPLAY UPON`; also with `SYSIN`, `SYSOUT`, `SYSERR` and `PRINTER`. All of them are the standard input or output here.

```{.cobol .run cmd="crun prog" args="+1" .differs}
SPECIAL-NAMES.
    DECIMAL-POINT IS COMMA
    CURRENCY SIGN IS "E"
    CLASS VOWEL IS "A" "I" "O" "U"
    SYMBOLIC CHARACTERS STAR IS 43
    SWITCH-1 IS LOUD ON STATUS IS SHOUTING.
WORKING-STORAGE SECTION.
01 PRICE PIC 9(5)V99 VALUE 1234,5.
01 SHOWN PIC E.EEE.EE9,99.
01 WORD-1 PIC XXX VALUE "OUI".
PROCEDURE DIVISION.
    MOVE PRICE TO SHOWN.
    DISPLAY SHOWN STAR.
    IF WORD-1 IS VOWEL DISPLAY "only vowels".
    IF SHOUTING DISPLAY "LOUD" ELSE DISPLAY "quiet".
    SET LOUD TO OFF.
    IF SHOUTING DISPLAY "LOUD" ELSE DISPLAY "quiet".
```

```{.output}
   E1.234,50*
only vowels
LOUD
quiet
```

`PROGRAM COLLATING SEQUENCE` is the order for comparing texts, for `SORT`, for level 88 and for the functions `MAX`, `MIN`, `ORD` and `CHAR`. `HIGH-VALUE` and `LOW-VALUE` are then its last and its first character.

```{.cobol .run .whole .differs}
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
OBJECT-COMPUTER. COCO PROGRAM COLLATING SEQUENCE IS VOWELS-FIRST.
SPECIAL-NAMES.
    ALPHABET VOWELS-FIRST IS "A" ALSO "a" "E" "I" "O" "U".
PROCEDURE DIVISION.
    IF "U" < "B" DISPLAY "U is before B".
    IF "A" = "a" DISPLAY "no difference".
    DISPLAY FUNCTION MIN("DOG" "CAT" "OWL") " " FUNCTION ORD("E").
    STOP RUN.
```

```{.output}
U is before B
no difference
OWL 2
```

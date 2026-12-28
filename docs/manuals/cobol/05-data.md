# Data {#data}

## Items and levels {#levels}

*level* [*name* / `FILLER`] [*clauses*] `.`
:   An item. The clauses can be in any order. An item without a name is one that only takes up room, whether it has `FILLER` or not.

An item without `PIC` is a group of those that follow it with a higher level. `01` begins a record, `02` to `49` are in one. `77` is an item by itself, just as an `01` with a picture. `66` and `88` are something else (sections 5.9 and 5.10).

A group is a text to everything that works with it as a whole, whatever is in it.

A name need not be the only one of its kind if its groups tell it apart: *name* `OF` *group* `OF` *group* ..., where `IN` is the same and groups can be left out. The last one can also be a file.

```{.cobol .run}
01 ORDER-IN.
   05 CUSTOMER.
      10 NAME PIC X(8) VALUE "Hopper".
      10 TOWN PIC X(8) VALUE "New York".
   05 AMOUNT PIC 9(4) VALUE 1250.
01 ORDER-OUT.
   05 CUSTOMER.
      10 NAME PIC X(8).
      10 TOWN PIC X(8).
PROCEDURE DIVISION.
    MOVE CUSTOMER OF ORDER-IN TO CUSTOMER OF ORDER-OUT.
    DISPLAY NAME OF ORDER-OUT TOWN IN CUSTOMER IN ORDER-OUT "|".
    DISPLAY ORDER-IN.
```

```{.output}
Hopper  New York|
Hopper  New York1250
```

## PICTURE {#picture}

`PIC` / `PICTURE` [`IS`] *picture*
:   What the item looks like. A character with a number in parentheses, `X(5)`, stands for so many of them.

Three kinds of items can be used as they are:

| Picture | Is |
|------|------------------------|
| `X` | any character: a text |
| `A` | a letter or a blank |
| `9` | a digit |
| `S` | first of all: the number has a sign |
| `V` | where the point is; it takes no room |
| `P` | a digit that is always 0 and takes no room, at the beginning or the end |

`A`, `X` and `9` mixed are a text. A number can have 18 digits. If it has no `S` it loses the sign of what is moved to it.

```{.cobol .run}
01 WHOLE     PIC 9(5)     VALUE 42.
01 WITH-SIGN PIC S9(3)    VALUE -7.
01 CENTS     PIC 9(3)V99  VALUE 3.5.
01 THOUSANDS PIC 9(3)P(3) VALUE 25000.
01 TINY      PIC VP(3)99  VALUE 0.00012.
PROCEDURE DIVISION.
    DISPLAY WHOLE " " WITH-SIGN " " CENTS " " THOUSANDS " " TINY.
    MOVE -5 TO WHOLE. DISPLAY WHOLE.
    MOVE 1234567 TO THOUSANDS. DISPLAY THOUSANDS.
```

```{.output}
00042 -007 003.50 025000 .00012
00005
234000
```

## Edited pictures {#edited}

These are for reading. An item with one of them is no number any more, but a number can be moved to it:

| Picture | Is |
|------|------------------------|
| `Z` | a digit, or a blank if it is a zero in front |
| `*` | the same with a star instead of the blank |
| `+` | the sign, `+` or `-` |
| `-` | the sign, a blank or `-` |
| `CR`, `DB` | at the end: these letters if it is below 0, else two blanks |
| `$` | the currency sign |
| `.` | the point |
| `,` | a comma; in front of all digits what is there instead of a zero |
| `B` `0` `/` | a blank, a zero, a slash |

More than one `+`, `-` or `$` is one that moves up to the first digit. `B`, `0` and `/` can also be in a text, with `X` and `A`.

If the whole picture has no `9` and the number is 0, the item is all blanks; with `*` it is stars, but for the point.

```{.cobol .run}
01 N PIC S9(5)V99.
01 E1 PIC ZZ,ZZ9.99-.
01 E2 PIC $$$,$$9.99CR.
01 E3 PIC **,***.99.
01 E4 PIC +++,++9.
01 E5 PIC ---,---.--.
01 E6 PIC 9(5).99.
PROCEDURE DIVISION.
    MOVE 1234.5 TO N PERFORM SHOW-IT.
    MOVE -7.25 TO N PERFORM SHOW-IT.
    MOVE 0 TO N PERFORM SHOW-IT.
    STOP RUN.
SHOW-IT.
    MOVE N TO E1 E2 E3 E4 E5 E6.
    DISPLAY "[" E1 "][" E2 "][" E3 "][" E4 "][" E5 "][" E6 "]".
```

```{.output}
[ 1,234.50 ][ $1,234.50  ][*1,234.50][ +1,234][  1,234.50][01234.50]
[     7.25-][     $7.25CR][*****7.25][     -7][     -7.25][00007.25]
[     0.00 ][     $0.00  ][******.00][     +0][          ][00000.00]
```

```{.cobol .run}
01 D PIC 99/99/9999.
01 T PIC XXBXXX/XX.
01 P PIC 999B999.
PROCEDURE DIVISION.
    MOVE 12281986 TO D. MOVE "ABCDEFG" TO T. MOVE 5550123 TO P.
    DISPLAY D "  " T "  " P.
```

```{.output}
12/28/1986  AB CDE/FG  550 123
```

An edited picture can have up to 250 characters.

## USAGE {#usage}

[`USAGE` [`IS`]] *usage*
:   How a number is kept. On a group it is that of all numbers in it.

| Usage | Bytes | |
|------------|--------|----------------|
| `DISPLAY` | one for each digit | what is not said otherwise |
| `COMP`, `COMPUTATIONAL`, `BINARY`, `COMP-4` | 2 up to 4 digits, 4 up to 9, 8 up to 18 | binary, the highest byte first. Holds as many digits as the picture says |
| `COMP-5` | the same | binary, and holds as much as there is room for: `S9(4)` up to 32767 |
| `COMP-3`, `PACKED-DECIMAL` | half as many as digits, and one | two digits in a byte |
| `INDEX` | 2 | a subscript; has no picture |

The longer forms `COMPUTATIONAL-3`, `COMPUTATIONAL-4` and `COMPUTATIONAL-5` are the same. `COMP-1` and `COMP-2`, or `COMPUTATIONAL-1` and `COMPUTATIONAL-2`, numbers in floating point, are not there; nor is `POINTER`.

These say how many bytes there are, and have no picture. They are as `COMP-5`:

| Usage | Bytes |
|------------------------------------|--------|
| `BINARY-SHORT`, `SIGNED-SHORT`, `UNSIGNED-SHORT` | 2 |
| `BINARY-LONG`, `SIGNED-INT`, `UNSIGNED-INT` | 4 |
| `BINARY-DOUBLE`, `SIGNED-LONG`, `UNSIGNED-LONG` | 8 |

The `BINARY-` ones are those of the standard of 2002, and have a sign if `UNSIGNED` is not behind them; the others are GnuCOBOL's.

```{.cobol .run}
01 T.
   05 A USAGE BINARY-SHORT.
   05 B USAGE BINARY-LONG UNSIGNED.
   05 C USAGE SIGNED-INT VALUE -5.
PROCEDURE DIVISION.
    MOVE -32768 TO A. MOVE 4000000000 TO B. ADD 3 TO C.
    IF A = -32768 AND B = 4000000000 AND C = -2 DISPLAY "right".
    DISPLAY LENGTH OF T.
```

```{.output}
right
10
```

A `COMP` or `COMP-5` item of up to 4 digits is by far the fastest for counting (section 21.1).

```{.cobol .run}
01 T.
   05 A PIC S9(4).
   05 B PIC S9(4) COMP.
   05 C PIC S9(9) COMP.
   05 D PIC S9(7)V99 COMP-3.
   05 E PIC 9(10) BINARY.
01 F PIC S9(4) COMP.
01 G PIC S9(4) COMP-5.
PROCEDURE DIVISION.
    DISPLAY LENGTH OF A " " LENGTH OF B " " LENGTH OF C " "
        LENGTH OF D " " LENGTH OF E " " LENGTH OF T.
    MOVE 12345 TO F G. DISPLAY F " " G.
```

```{.output}
4 2 4 5 8 23
+2345 +12345
```

## SIGN {#sign}

[`SIGN` [`IS`]] `LEADING` / `TRAILING` [`SEPARATE` [`CHARACTER`]]
:   Where the sign of a `DISPLAY` number is. On a group it is that of all numbers in it.

Without it, the sign is in the last digit: a negative number ends with one of the letters `p` to `y` instead of `0` to `9`. With `LEADING` the first digit has it. With `SEPARATE` there is one more character, `+` or `-`.

```{.cobol .run .differs}
01 A PIC S999 VALUE -123.
01 A-TEXT REDEFINES A PIC X(3).
01 B PIC S999 LEADING VALUE -123.
01 B-TEXT REDEFINES B PIC X(3).
01 C PIC S999 SIGN IS TRAILING SEPARATE CHARACTER VALUE -123.
01 C-TEXT REDEFINES C PIC X(4).
PROCEDURE DIVISION.
    DISPLAY A-TEXT " " B-TEXT " " C-TEXT.
    DISPLAY A " " B " " C.
```

```{.output}
12s q23 123-
-123 -123 -123
```

## VALUE {#value}

`VALUE` [`IS`] *literal*
:   What the item has at the beginning. A number for numbers, a text for others, also for edited ones; a figurative constant or `ALL` for either. On a group it is a text.

Without it a text begins with blanks and a number with 0. (The standard leaves that open, so a program for other compilers should say it.) An item in a file, in `LINKAGE`, one that is `EXTERNAL`, or one that redefines something can have no `VALUE`.

In a table each element gets the same.

## REDEFINES {#redefines}

*level* *name* `REDEFINES` *other* ...
:   The item has the same place as *other*, which comes before it at the same level. It can be longer or shorter.

```{.cobol .run}
01 TODAY PIC 9(8) VALUE 20261228.
01 PARTS REDEFINES TODAY.
   05 THE-YEAR  PIC 9(4).
   05 THE-MONTH PIC 99.
   05 THE-DAY   PIC 99.
PROCEDURE DIVISION.
    MOVE 1 TO THE-DAY.
    DISPLAY TODAY " " THE-MONTH "/" THE-DAY "/" THE-YEAR.
```

```{.output}
20261201 12/01/2026
```

## Other clauses {#clauses}

`JUST` / `JUSTIFIED` [`RIGHT`]
:   What is moved to this text stands at its right end, and what is too long loses characters on the left. Not for numbers and edited items.

`BLANK` [`WHEN`] `ZERO`
:   A 0 is shown as blanks. For edited numbers, and for whole ones without a sign, which become edited ones by it.

`SYNC` / `SYNCHRONIZED` [`LEFT` / `RIGHT`]
:   Is allowed, and does nothing: neither processor has places where a number must begin.

`OCCURS`
:   A table: chapter 12.

`EXTERNAL`, `GLOBAL`
:   Items that several programs share: section 14.5.

```{.cobol .run}
01 R PIC X(6) JUSTIFIED RIGHT.
01 N PIC 9(4) BLANK WHEN ZERO.
01 E PIC ZZ9.99 BLANK WHEN ZERO.
PROCEDURE DIVISION.
    MOVE "abc" TO R. DISPLAY "[" R "]".
    MOVE "abcdefgh" TO R. DISPLAY "[" R "]".
    MOVE 0 TO N E. DISPLAY "[" N "][" E "]".
    MOVE 5 TO N E. DISPLAY "[" N "][" E "]".
```

```{.output}
[   abc]
[cdefgh]
[    ][      ]
[0005][  5.00]
```

## Level 66 {#level66}

`66` *name* `RENAMES` *first* [`THRU` *last*] `.`
:   Another name for an item of the record above, or a group of all items from *first* to *last*, whatever groups they are in. It comes behind the whole record. `THROUGH` is the same as `THRU`, here and everywhere.

```{.cobol .run}
01 REC.
   05 A PIC XX VALUE "aa".
   05 G.
      10 B PIC XX VALUE "bb".
      10 C PIC XX VALUE "cc".
   05 D PIC XX VALUE "dd".
   66 MIDDLE RENAMES A THRU B.
   66 LAST-ONE RENAMES D.
PROCEDURE DIVISION.
    DISPLAY MIDDLE " " LAST-ONE.
```

```{.output}
aabb dd
```

## Level 88: conditions {#level88}

`88` *name* `VALUE` / `VALUES` [`IS` / `ARE`] *literal* [`THRU` *literal*] ... `.`
:   A name for the question whether the item above has one of these values. It takes no room.

`IF` *name* asks it, and `SET` *name* `TO TRUE` moves the first of the values to the item. The item can be a group, or in a table; then the name has the subscripts.

```{.cobol .run}
01 AGE PIC 999.
   88 CHILD VALUE 0 THRU 12.
   88 TEENAGER VALUES ARE 13 THRU 19.
   88 PRICE-REDUCED VALUE 0 THRU 17, 65 THRU 999.
01 ANSWER PIC X.
   88 YES VALUE "Y" "y".
PROCEDURE DIVISION.
    MOVE 15 TO AGE.
    IF CHILD DISPLAY "child".
    IF TEENAGER DISPLAY "teenager".
    IF PRICE-REDUCED DISPLAY "reduced".
    SET YES TO TRUE. DISPLAY ANSWER.
    SET CHILD TO TRUE. DISPLAY AGE.
```

```{.output}
teenager
reduced
Y
000
```

## Parts of an item {#refmod}

*item* `(` *from* `:` [*length*] `)`
:   So many characters of it, beginning with number *from*; without *length* all up to its end. Both can be expressions. Such a part is a text, also of a number. *from* and *length* are at most 32767 if they are not literals.

It can be used wherever a text can, also as what receives something. It must be a text or a `DISPLAY` number. With subscripts these come first: `NAME(I) (1:3)`.

```{.cobol .run}
01 T PIC X(10) VALUE "0123456789".
01 N PIC 9(6) VALUE 123456.
01 I PIC 99 VALUE 4.
PROCEDURE DIVISION.
    DISPLAY T(1:3) " " T(8:) " " T(I + 1:2) " " N(2:2).
    MOVE "***" TO T(I:3). DISPLAY T.
    MOVE "x" TO T(I:3). DISPLAY T.
```

```{.output}
012 789 45 23
012***6789
012x  6789
```

A part that is not in the item is an error: of the compiler if it can see it, else of the program while it runs (section 2.4).

## Special registers {#registers}

These need not be declared:

`RETURN-CODE`
:   What the program ends with; also what the last program left there that was called (section 14.2). A `PIC S9(9) COMP-5`.

`LENGTH OF` *item*
:   How many bytes it has.

`LINAGE-COUNTER`
:   The line of the page: section 15.7.

`LINE-COUNTER`, `PAGE-COUNTER`
:   Of a report: section 19.6.

# The text of a program {#text}

## Lines {#lines}

There are two forms. The first line that is not empty and no comment shows which one it is, unless `-free` or `-fixed` says so: if a word begins in one of the columns 1 to 6, the form is free.

**Columns:** 1 to 6 are for a number, which is not looked at; so is everything from column 73 on. Column 7 says what line it is:

| Column 7 | |
|---|-------------------------|
| blank | a line of the program |
| `*` or `/` | a comment |
| `-` | goes on with the line before |
| `D` | only counts with `WITH DEBUGGING MODE`, else a comment |

The rest, 8 to 72, is the text. Column 8 for headings and 12 for statements is a habit, not a rule here.

**Free:** there are no columns, a line can have 399 characters, and only `*>` begins a comment. A literal must end in its line, and there is no `&` to join two.

`*>` begins a comment in both forms, also behind something. A line can also say what the form is from there on: `>>SOURCE FORMAT IS FREE` and `>>SOURCE FORMAT IS FIXED`, or `$SET SOURCEFORMAT"FREE"`. Another line with `>>` is an error; another one with `$` is ignored.

```{.cobol .run}
000100 IDENTIFICATION DIVISION.                                         EX01
000200 PROGRAM-ID. LINES1.                                              EX02
000300 ENVIRONMENT DIVISION.                                            EX03
000400 CONFIGURATION SECTION.                                           EX04
000500 SOURCE-COMPUTER. COCO WITH DEBUGGING MODE.                       EX05
000600 PROCEDURE DIVISION.                                              EX06
000700* a comment                                                       EX07
000800     DISPLAY "one"  *> another one                                EX08
000900D    DISPLAY "only for debugging"                                 EX09
001000      DISPLAY "A text that goes on to column 72, and then goes on EX10
001100-    "in the next line.".                                         EX11
001200     STOP RUN.                                                    EX12
```

```{.output}
one
only for debugging
A text that goes on to column 72, and then goes on in the next line.
```

## Words {#words}

Names have letters, digits, `-` and `_`. They have at least one letter, and at most 60 characters (30 in the standard). They do not begin or end with a `-`. Small letters are the same as capitals: `Total` is `TOTAL`.

A paragraph can also be named by digits alone.

The words of COBOL that are in the index cannot be names. Fewer are reserved here than in the standard: some, such as `PAGE`, `FOOTING`, `KEYBOARD` or `SUM`, only count as COBOL's in their places.

A comma or a semicolon with a blank behind it is like a blank. A period ends a sentence.

`NULL` and `WORDS` are reserved, too, though nothing here needs them.

## Numbers and texts {#literals}

`-12.50`
:   A number: up to 18 digits, with a point that is not the last character.

`"text"`, `'text'`
:   A text of up to 250 characters. The quote itself is written twice, or the other one is used around it.

`X"1B32"`
:   A text of the characters with these numbers, two hexadecimal digits for each.

`""` is one blank, as no field can be empty.

```{.cobol .run}
    DISPLAY "She said ""no"".".
    DISPLAY 'It''s "quoted"'.
    DISPLAY X"434F434F".
    DISPLAY -12.50.
    DISPLAY "[" "" "]".
```

```{.output}
She said "no".
It's "quoted"
COCO
-12.50
[ ]
```

## Figurative constants {#figurative}

They are as long as what they are compared with or moved to.

`ZERO`, `ZEROS`, `ZEROES`
:   The number 0, or a text of zeros.

`SPACE`, `SPACES`
:   Blanks.

`HIGH-VALUE`, `HIGH-VALUES`
:   The highest character, `X"FF"`; or the last one of the program's order (section 4.5).

`LOW-VALUE`, `LOW-VALUES`
:   The lowest one, `X"00"`.

`QUOTE`, `QUOTES`
:   The character `"`.

`ALL` *literal*
:   The text again and again. `ALL ZERO` is `ZERO`.

```{.cobol .run}
01 LINE-1 PIC X(12).
01 AMOUNT PIC 9(4)V99.
PROCEDURE DIVISION.
    MOVE ALL "-=" TO LINE-1. DISPLAY LINE-1.
    MOVE QUOTES TO LINE-1. DISPLAY LINE-1.
    MOVE ZERO TO LINE-1 AMOUNT. DISPLAY LINE-1 " " AMOUNT.
    IF LINE-1 = ZEROS DISPLAY "zeros".
    DISPLAY "[" SPACE "][" ALL "ab" "]".
```

```{.output}
-=-=-=-=-=-=
""""""""""""
000000000000 0000.00
zeros
[ ][ab]
```

In `DISPLAY`, where there is no length to go by, they are there once.

## Characters {#characters}

Each has a byte, and its number is that of ASCII; `X"0D"` is the end of a line. The order is that of the numbers, so capitals are before small letters, and digits before both (section 8.2).

## COPY {#copy}

`COPY` *file* [`OF` / `IN` *folder*] [`REPLACING` *this* `BY` *that* ...] `.`
:   The text of the file stands here instead. *file* is a name, which becomes one in small letters, or a literal.

The file is looked for as it is, then with `.cpy`, `.CPY`, `.cbl` and `.cob`; each first in the data directory (or in *folder*), then in that of `-I`. It can have `COPY`, too.

*this* and *that* are a word, a literal, or `==`several words`==`. What is replaced are whole words, not parts of them. To make parts, put them in parentheses or colons in the file, which end a word:

```{.cobol file="person.cpy"}
01 :TAG:-DATA.
   05 :TAG:-NAME PIC X(10).
   05 :TAG:-AGE  PIC 9(SIZE).
```

```{.cobol .run}
COPY person REPLACING ==:TAG:== BY OLD ==SIZE== BY ==3==.
COPY "person.cpy" REPLACING ==:TAG:== BY NEW ==SIZE== BY ==2==.
PROCEDURE DIVISION.
    MOVE "Ada" TO OLD-NAME MOVE 36 TO OLD-AGE.
    MOVE CORRESPONDING OLD-DATA TO NEW-DATA.
    MOVE OLD-NAME TO NEW-NAME MOVE OLD-AGE TO NEW-AGE.
    DISPLAY OLD-DATA "|" NEW-DATA "|".
```

```{.output}
Ada       036|Ada       36|
```

`REPLACE` as a statement for all of a program is not there.

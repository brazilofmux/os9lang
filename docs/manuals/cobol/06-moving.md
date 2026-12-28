# Moving {#moving}

## MOVE {#move}

`MOVE` *from* `TO` *item* ...
:   Gives each item what *from* has, in the way that fits the item.

What happens depends on the item that receives it:

- **A text** gets the characters from the left (`JUSTIFIED`: from the right). What is too long is cut off, what is too short gets blanks. A number that is moved to a text comes as its digits, without a sign; it must have no digits behind a point.
- **A number** is lined up at its point. Digits that have no place are lost, at both ends, and so is the sign if there is no `S`. Nothing is rounded.
- **An edited item** gets a number in the way its picture says, or a text with what is inserted.
- **A group,** on either side: the bytes as they are, without any change. That is a text.

```{.cobol .run}
01 T PIC X(5).
01 N PIC 9(3)V9.
01 S PIC S99 VALUE -12.
PROCEDURE DIVISION.
    MOVE "abcdefg" TO T. DISPLAY "[" T "]".
    MOVE S TO T. DISPLAY "[" T "]".
    MOVE 98765.4321 TO N. DISPLAY N.
    MOVE S TO N. DISPLAY N.
```

```{.output}
[abcde]
[12   ]
765.4
012.0
```

A text that is moved to a number should have only digits. If it has something else, this one looks for a number in it, as a person would: blanks around it, a sign before or behind it, and a point are understood. The standard leaves that open, and other compilers do other things.

```{.cobol .run .differs}
01 N PIC S9(3)V99.
PROCEDURE DIVISION.
    MOVE "42" TO N. DISPLAY N.
    MOVE " 7 " TO N. DISPLAY N.
    MOVE "-1.5" TO N. DISPLAY N.
    MOVE "2-" TO N. DISPLAY N.
    MOVE "1,234" TO N. DISPLAY N.
    MOVE "none" TO N. DISPLAY N.
```

```{.output}
+042.00
+007.00
-001.50
-002.00
+234.00
+000.00
```

An edited item can be moved to a number, which gets its value back:

```{.cobol .run}
01 E PIC $$,$$9.99-.
01 N PIC S9(5)V99.
PROCEDURE DIVISION.
    MOVE -1234.5 TO E. DISPLAY E.
    MOVE E TO N. DISPLAY N.
```

```{.output}
$1,234.50-
-01234.50
```

These moves are refused:

| From | To |
|---------|--------------|
| a number | a text of letters (`A`) |
| a text of letters | a number |
| a number with digits behind the point | a text |

```{.cobol .run}
01 L PIC A(3).
01 T PIC X(3).
01 N PIC 9V9 VALUE 1.5.
PROCEDURE DIVISION.
    MOVE N TO L.
    MOVE L TO N.
    MOVE N TO T.
```

```{.output}
prog.cob:5: a number cannot be moved to a field of letters
prog.cob:6: letters cannot be moved to a number
prog.cob:7: a number with decimals cannot be moved to a text
3 errors
```

If items overlap, what comes out is that of a move byte by byte or better; do not count on it.

## MOVE CORRESPONDING {#move-corresponding}

`MOVE CORRESPONDING` / `CORR` *group* `TO` *group* ...
:   Moves each item of the first group to the one with the same name in the second one. Items in groups must be in groups of the same names. Those with `OCCURS` or `REDEFINES`, and `FILLER`, are left alone.

```{.cobol .run}
01 DATE-IN.
   05 YY PIC 9(4) VALUE 2026.
   05 MM PIC 99 VALUE 12.
   05 DD PIC 99 VALUE 28.
01 DATE-OUT.
   05 MM PIC Z9.
   05 FILLER PIC X VALUE "/".
   05 DD PIC Z9.
   05 FILLER PIC X VALUE "/".
   05 YY PIC 9(4).
PROCEDURE DIVISION.
    MOVE CORRESPONDING DATE-IN TO DATE-OUT.
    DISPLAY DATE-OUT.
```

```{.output}
12/28/2026
```

## INITIALIZE {#initialize}

`INITIALIZE` *item* ... [`REPLACING` *kind* [`DATA`] `BY` *value* ...]
:   Numbers become 0 and texts blanks, in all of a group and in all elements of its tables. `FILLER` and what redefines something are left alone.

*kind* is `ALPHABETIC`, `ALPHANUMERIC`, `ALPHANUMERIC-EDITED`, `NUMERIC` or `NUMERIC-EDITED`. With `REPLACING` only the items of these kinds change, and get *value*.

It does not bring back what `VALUE` says.

```{.cobol .run}
01 G.
   05 A PIC X(3) VALUE "abc".
   05 FILLER PIC X VALUE "-".
   05 N PIC 9(3) VALUE 123.
   05 E PIC ZZ9 VALUE " 12".
   05 T PIC 99 OCCURS 3 VALUE 77.
PROCEDURE DIVISION.
    DISPLAY G "|".
    INITIALIZE G REPLACING NUMERIC DATA BY 5. DISPLAY G "|".
    INITIALIZE G. DISPLAY G "|".
```

```{.output}
abc-123 12777777|
abc-005 12050505|
   -000  0000000|
```

## SET {#set}

`SET` *condition* ... `TO TRUE`
:   Gives the item of a level 88 its first value.

`SET` *index* ... `TO` *number*
:   Sets an index of a table, or an item with `USAGE INDEX`. Any other item for whole numbers will do as well.

`SET` *index* ... `UP BY` / `DOWN BY` *number*
:   Adds to it, or takes away.

`SET` *switch* ... `TO ON` / `OFF`
:   Turns a switch of `SPECIAL-NAMES` on or off.

With several indexes the number is read once, before the first of them changes, as the standard has it. GnuCOBOL reads it again for each, and shows `31` here:

```{.cobol .run .differs}
01 T VALUE "35124".
   05 N PIC 9 OCCURS 5 INDEXED BY I J.
01 P PIC 9.
01 Q PIC 9.
PROCEDURE DIVISION.
    SET I TO 1. SET I J TO N (I).
    SET P TO I. SET Q TO J. DISPLAY P Q.
```

```{.output}
33
```

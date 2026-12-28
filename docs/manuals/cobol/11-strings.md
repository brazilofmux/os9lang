# Texts {#strings}

## STRING {#string}

`STRING` *text* ... `DELIMITED` [`BY`] `SIZE` / *text* ... `INTO` *item* [[`WITH`] `POINTER` *number*] [[`NOT`] `ON OVERFLOW` ...] [`END-STRING`]
:   Puts texts together in *item*, one behind the other. Of each text all is taken, or with a delimiter what is before the first one in it. `DELIMITED` counts for all texts in front of it.

*item* is not cleared first: what is behind the last text stays. With `POINTER` it begins at that place, and the number then is the place behind the last character. The overflow is that there was no room for all, or that the pointer is outside.

There can be 60 texts. They must be texts, or whole `DISPLAY` numbers.

```{.cobol .run}
01 FIRST-NAME PIC X(10) VALUE "Grace".
01 LAST-NAME PIC X(10) VALUE "Hopper".
01 WHOLE PIC X(16).
01 P PIC 99.
PROCEDURE DIVISION.
    STRING FIRST-NAME DELIMITED BY SPACE " " LAST-NAME
        DELIMITED BY SIZE INTO WHOLE.
    DISPLAY "[" WHOLE "]".
    MOVE ALL "." TO WHOLE. MOVE 3 TO P.
    STRING "ab" "cd" DELIMITED BY SIZE INTO WHOLE WITH POINTER P.
    DISPLAY "[" WHOLE "] " P.
    STRING "a longer text" DELIMITED BY SIZE INTO WHOLE POINTER P
        ON OVERFLOW DISPLAY "no room"
        NOT ON OVERFLOW DISPLAY "good"
    END-STRING.
    DISPLAY "[" WHOLE "] " P.
```

```{.output}
[Grace Hopper    ]
[..abcd..........] 07
no room
[..abcda longer t] 17
```

## UNSTRING {#unstring}

`UNSTRING` *text* [`DELIMITED` [`BY`] [`ALL`] *text* [`OR` [`ALL`] *text*] ...] `INTO` *item* [`DELIMITER` [`IN`] *item*] [`COUNT` [`IN`] *number*] ... [[`WITH`] `POINTER` *number*] [`TALLYING` [`IN`] *number*] [[`NOT`] `ON OVERFLOW` ...] [`END-UNSTRING`]
:   Takes a text apart at its delimiters, and moves the pieces to the items.

With `ALL` several delimiters in a row are one; without it there are empty pieces between them, which give blanks or 0. `DELIMITER` gets the delimiter that ended the piece, and `COUNT` how many characters the piece has. `TALLYING` adds the number of items that got something; it is not set to 0 first. Subscripts of `POINTER` and `TALLYING` are read once, at the start; those of the other items just before each `INTO` item is filled, as COBOL-85 has it, so in `INTO A T(A)` the second one goes by the new `A`. COBOL 2023 reads them all at the start.

Without `DELIMITED` each item gets as many characters as it has room for.

The overflow is that some of the text is left, or that the pointer is outside. There can be 60 items and 60 delimiters.

```{.cobol .run}
01 T PIC X(20) VALUE "Ada,1815,,London".
01 WHO PIC X(6).
01 BORN PIC 9(4).
01 E PIC X(3).
01 TOWN PIC X(8).
01 D PIC X.
01 L PIC 99.
01 N PIC 9 VALUE 0.
PROCEDURE DIVISION.
    UNSTRING T DELIMITED BY "," INTO WHO DELIMITER IN D COUNT IN L
        BORN E TOWN TALLYING IN N.
    DISPLAY WHO "|" D "|" L "|" BORN "|" E "|" TOWN "|" N.
    UNSTRING T DELIMITED BY ALL "," OR SPACE INTO WHO BORN TOWN E.
    DISPLAY WHO "|" BORN "|" TOWN "|" E "|".
    MOVE "20261228" TO T. UNSTRING T INTO BORN L D
        ON OVERFLOW DISPLAY "more is there".
    DISPLAY BORN "-" L "-" D.
```

```{.output}
Ada   |,|03|1815|   |London  |4
Ada   |1815|London  |   |
more is there
2026-12-2
```

## INSPECT {#inspect}

`INSPECT` *item* `TALLYING` *number* `FOR` *what* [*where*] ...
:   Counts, and adds to *number*; that is not set to 0 first. Its subscripts are read before anything is counted. *what* is `CHARACTERS`, `ALL` *text* ... or `LEADING` *text* ....

`INSPECT` *item* `REPLACING` *what* `BY` *text* [*where*] ...
:   *what* is as above, or `FIRST` *text*. What is replaced must be as long as what replaces it; a figurative constant is always long enough.

`INSPECT` *item* `CONVERTING` *characters* `TO` *characters* [*where*]
:   Each of the first characters becomes the one at the same place in the second text.

*where* is `BEFORE` [`INITIAL`] *text*, `AFTER` [`INITIAL`] *text*, or both: only the part up to the first such text, or behind it. If `BEFORE` does not find it, all of the item counts; if `AFTER` does not, nothing.

One `INSPECT` can count and then replace. Several things to look for are tried in their order at each place, and a character counts only once.

```{.cobol .run}
01 T PIC X(24) VALUE "one potato, two potatoes".
01 N PIC 99 VALUE 0.
01 M PIC 99 VALUE 0.
PROCEDURE DIVISION.
    INSPECT T TALLYING N FOR ALL "o" M FOR CHARACTERS BEFORE ",".
    DISPLAY N " " M.
    INSPECT T REPLACING ALL "potato" BY "tomato" AFTER "," 
        FIRST "o" BY "O".
    DISPLAY T.
    INSPECT T CONVERTING "aeiou" TO "AEIOU" BEFORE INITIAL ",".
    DISPLAY T.
    MOVE "000120" TO T. INSPECT T REPLACING LEADING "0" BY "*".
    DISPLAY T.
```

```{.output}
06 07
One potato, two tomatoes
OnE pOtAtO, two tomatoes
***120
```

An item that is a number with a sign is looked at without it.

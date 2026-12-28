# Tables {#tables}

## OCCURS {#occurs}

`OCCURS` *n* [`TIMES`] [`ASCENDING` / `DESCENDING` [`KEY`] [`IS`] *item* ...] ... [`INDEXED` [`BY`] *index* ...]
:   The item is there *n* times. Not for level 01 or 77. *n* is at most 32767. A table can be in another one, up to 7 of them.

*name* `(` *subscript* ... `)`
:   One element, counted from 1. For a table in a table there is a subscript for each, the outer one first. A comma between them is good to read, but not needed.

A subscript is a number, an item, an index or an expression, and must be whole. One that is outside of the table ends the program with an error (section 2.4); others go on and spoil something.

```{.cobol .run}
01 T.
   05 ROW-1 OCCURS 3 TIMES.
      10 CELL PIC 99 OCCURS 4 TIMES.
01 I PIC 9.
01 J PIC 9.
PROCEDURE DIVISION.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
        AFTER J FROM 1 BY 1 UNTIL J > 4
        COMPUTE CELL(I, J) = I * J
    END-PERFORM.
    MOVE 2 TO I.
    DISPLAY ROW-1(I) " " CELL(I + 1, 4) " " CELL(3 I).
    DISPLAY T.
```

```{.output}
02040608 12 06
010203040204060803060912
```

## Tables that grow {#depending}

`OCCURS` *least* `TO` *most* [`TIMES`] `DEPENDING` [`ON`] *item* ...
:   The table has as many elements as the item says. There is always room for *most*.

What depends on it is how long the group is that it is in: for `MOVE`, `DISPLAY`, `WRITE`, `LENGTH` and comparing. Only one such table can be in a record, as the last thing in it, and not in another table. A group that has the item in itself gets all of its room if something is moved to it.

A subscript is checked against *most*, not against the item.

```{.cobol .run .differs}
01 N PIC 9 VALUE 3.
01 G.
   05 L PIC X OCCURS 1 TO 8 TIMES DEPENDING ON N.
PROCEDURE DIVISION.
    MOVE "abcdefgh" TO G. DISPLAY "[" G "]".
    MOVE 5 TO N. MOVE "vwxyz" TO G. DISPLAY "[" G "]".
    DISPLAY FUNCTION LENGTH(G).
```

```{.output}
[abc]
[vwxyz]
5
```

## Indexes {#indexes}

`INDEXED BY` *index* makes an index for the table. It is a subscript that is kept as a number of 16 bits, not a distance in bytes, so `SET` can move it to any other item. It changes with `SET` and with `PERFORM VARYING`. It can be displayed and compared as a number, too, which the standard does not promise.

## SEARCH {#search}

`SEARCH` *table* [`VARYING` *item*] [[`AT`] `END` *statements*] `WHEN` *condition* *statements* ... [`END-SEARCH`]
:   Goes through the table, from where its first index is now, until one of the conditions is true, and does the statements behind that one. The index then shows the element. `VARYING` names another index of the table to be used, or an item that is to go with it. If the index is below 1 or behind the last element at the start, that is the `END`.

`SEARCH ALL` *table* [[`AT`] `END` *statements*] `WHEN` *key* `=` *value* [`AND` *key* `=` *value*] ... *statements* [`END-SEARCH`]
:   Looks at the middle one, and then in the half where it must be; so it needs only 10 steps for 1,000 elements. The table must have a `KEY`, and be in that order. It does not matter where the index is.

The table needs `INDEXED BY`, and stands without a subscript. For one in another table the indexes of the outer ones must be set.

```{.cobol .run .differs}
01 TOWNS.
   05 FILLER PIC X(12) VALUE "BBerlin".
   05 FILLER PIC X(12) VALUE "LLondon".
   05 FILLER PIC X(12) VALUE "PParis".
   05 FILLER PIC X(12) VALUE "TTokyo".
01 TOWN-TABLE REDEFINES TOWNS.
   05 TOWN OCCURS 4 ASCENDING KEY IS LETTER INDEXED BY T.
      10 LETTER PIC X.
      10 NAME PIC X(11).
PROCEDURE DIVISION.
    SET T TO 1.
    SEARCH TOWN
        AT END DISPLAY "no such town"
        WHEN NAME(T) = "Paris" DISPLAY "Paris is number " T
    END-SEARCH.
    SEARCH ALL TOWN
        AT END DISPLAY "none with X"
        WHEN LETTER(T) = "X" DISPLAY NAME(T).
    SEARCH ALL TOWN WHEN LETTER(T) = "T" DISPLAY NAME(T).
```

```{.output}
Paris is number +00003
none with X
Tokyo
```

## Sorting a table {#sort-table}

`SORT` *table* [[`ON`] `ASCENDING` / `DESCENDING` [`KEY`] [*item* ...]] ... [`DUPLICATES`] [`COLLATING SEQUENCE` *alphabet*]
:   Puts its elements in order. Without an item the whole element is the key; without any `KEY` those of its `OCCURS` count. Elements with the same keys stay in the order that they had.

This is of the standard of 2002. A table in another table cannot be sorted.

```{.cobol .run}
01 G.
   05 SCORE OCCURS 4.
      10 WHO PIC X(4).
      10 POINTS PIC 99.
01 L PIC X(6) VALUE "banana".
01 M REDEFINES L.
   05 C PIC X OCCURS 6.
PROCEDURE DIVISION.
    MOVE "Ann 12Bob 07Cid 31Dee 12" TO G.
    SORT SCORE ON DESCENDING KEY POINTS.
    DISPLAY G.
    SORT C ASCENDING. DISPLAY L.
```

```{.output}
Cid 31Ann 12Dee 12Bob 07
aaabnn
```

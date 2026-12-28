# Arithmetic {#arithmetic}

## The four statements {#four-statements}

`ADD` *a* ... `TO` *b* ... , `ADD` *a* ... [`TO` *b*] `GIVING` *c* ...
:   The sum of all *a* is added to each *b*; or it goes, with *b*, to each *c*.

`SUBTRACT` *a* ... `FROM` *b* ... , `SUBTRACT` *a* ... `FROM` *b* `GIVING` *c* ...
:   The sum of all *a* is taken from each *b*.

`MULTIPLY` *a* `BY` *b* ... , `MULTIPLY` *a* `BY` *b* `GIVING` *c* ...
:   *a* times *b*.

`DIVIDE` *a* `INTO` *b* ... , `DIVIDE` *a* `INTO` *b* `GIVING` *c* ... , `DIVIDE` *b* `BY` *a* `GIVING` *c* ...
:   *b* divided by *a*.

`REMAINDER` *r*
:   Behind the one result of `DIVIDE ... GIVING`: what is left when the result, as it was stored without rounding, times the divisor is taken away.

`ADD CORRESPONDING` *group* `TO` *group*, `SUBTRACT CORRESPONDING` *group* `FROM` *group*
:   For each number that has the same name in both, as with `MOVE CORRESPONDING`.

*a* and *b* are numbers of up to 18 digits. What is a result must be an item, a number; behind `GIVING` it can also be an edited one. Behind each result there can be `ROUNDED`. At the end there can be `ON SIZE ERROR` and `NOT ON SIZE ERROR`, and `END-ADD`, `END-SUBTRACT`, `END-MULTIPLY` or `END-DIVIDE`.

```{.cobol .run}
01 A PIC 999 VALUE 17.
01 B PIC 999 VALUE 5.
01 C PIC 999V99.
01 E PIC ZZ9.99.
PROCEDURE DIVISION.
    ADD 1 2 3 TO A B. DISPLAY A " " B.
    ADD A B GIVING C E. DISPLAY C " " E.
    SUBTRACT 1 FROM A GIVING B. DISPLAY B.
    MULTIPLY 2 BY A B. DISPLAY A " " B.
    DIVIDE 7 INTO A GIVING C ROUNDED E. DISPLAY C " " E.
    DIVIDE A BY 7 GIVING B REMAINDER C. DISPLAY B " " C.
```

```{.output}
023 011
034.00  34.00
022
046 044
006.57   6.57
006 004.00
```

What stands before the results is worked out once, also if one of the results is in it:

```{.cobol .run .differs}
01 A PIC 99 VALUE 3.
01 R PIC 99 VALUE 5.
01 S PIC 99 VALUE 3.
PROCEDURE DIVISION.
    MULTIPLY A BY R A S. DISPLAY R " " A " " S.
```

```{.output}
15 09 09
```

## COMPUTE and expressions {#compute}

`COMPUTE` *item* [`ROUNDED`] ... `=` *expression* [`ON SIZE ERROR` ...] [`END-COMPUTE`]
:   Works it out, and stores it in each item. `EQUAL` can stand for `=`.

| Operator | |
|---|---------------|
| `-` `+` | the sign of what follows; first |
| `**` | power |
| `*` `/` | |
| `+` `-` | last |

What is on one line of the table is done from left to right, `**` too. So `- A ** 2` is the square of `-A`. Operators have a blank on both sides; `A-B` is a name. Expressions can stand in conditions, subscripts, parts of items and arguments of functions as well.

```{.cobol .run}
01 X PIC S9(5)V9(4).
01 A PIC 99 VALUE 7.
PROCEDURE DIVISION.
    COMPUTE X = 2 + 3 * 4 ** 2 / 8 - 1. DISPLAY X.
    COMPUTE X = - A ** 2. DISPLAY X.
    COMPUTE X ROUNDED = (A + 1) / 3. DISPLAY X.
    COMPUTE X = 2 ** 0.5. DISPLAY X.
    COMPUTE X = 10 ** -2. DISPLAY X.
```

```{.output}
+00007.0000
+00049.0000
+00002.6667
+00001.4142
+00000.0100
```

## How exact it is {#exact}

Numbers are decimal everywhere, so 0.1 is just that. Sums, differences and products are exact. A quotient is cut off after some more digits than anything here can store, so a result is not better than that:

```{.cobol .run .differs}
01 X PIC 9V9(8).
01 BIG PIC 9(18).
PROCEDURE DIVISION.
    COMPUTE X = 1 / 3 * 3. DISPLAY X.
    COMPUTE X ROUNDED = 1 / 3 * 3. DISPLAY X.
    COMPUTE BIG = 999999999 * 999999999. DISPLAY BIG.
    COMPUTE BIG = 123456789012345678 * 1000 / 1000. DISPLAY BIG.
```

```{.output}
0.99999999
1.00000000
999999998000000001
123456789012345678
```

A power with a whole exponent is a product, exact as long as it has room; with another one it comes from logarithms and has about 15 digits.

## ROUNDED {#rounded}

`ROUNDED`
:   The result is rounded where the item ends: 5 and more away from 0. Without it the rest is cut off.

```{.cobol .run}
01 A PIC S9.
PROCEDURE DIVISION.
    COMPUTE A ROUNDED = 2.5. DISPLAY A.
    COMPUTE A ROUNDED = -2.5. DISPLAY A.
    COMPUTE A = -2.9. DISPLAY A.
```

```{.output}
+3
-3
-2
```

## ON SIZE ERROR {#size-error}

[`ON`] `SIZE ERROR` *statements*, `NOT` [`ON`] `SIZE ERROR` *statements*
:   What is done if a result has no room in its item, or a divisor is 0; or if not.

With `ON SIZE ERROR` an item whose result does not fit stays as it was. Others of the same statement get theirs. Without it the digits on the left are cut off, and a division by 0 changes nothing.

A result below 0 for an item without `S` is no size error: it is stored without its sign.

```{.cobol .run}
01 A PIC 99 VALUE 98.
01 B PIC 999 VALUE 98.
PROCEDURE DIVISION.
    ADD 5 TO A B
        ON SIZE ERROR DISPLAY "too large"
        NOT ON SIZE ERROR DISPLAY "good"
    END-ADD.
    DISPLAY A " " B.
    ADD 5 TO A. DISPLAY A.
    DIVIDE 5 BY 0 GIVING A ON SIZE ERROR DISPLAY "by 0". DISPLAY A.
    DIVIDE 5 BY 0 GIVING A. DISPLAY A.
    SUBTRACT 10 FROM A ON SIZE ERROR DISPLAY "never". DISPLAY A.
```

```{.output}
too large
98 103
03
by 0
03
03
07
```

A `COMP-5` item is too small only if its bytes are; without `ON SIZE ERROR` it goes on from the lowest number then:

```{.cobol .run}
01 A PIC S9(4) COMP-5 VALUE 9999.
PROCEDURE DIVISION.
    ADD 1 TO A. DISPLAY A.
    MOVE 32767 TO A. ADD 1 TO A. DISPLAY A.
```

```{.output}
+10000
-32768
```

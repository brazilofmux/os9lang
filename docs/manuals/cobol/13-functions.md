# Functions {#functions}

## Calling them {#calling}

`FUNCTION` *name* [`(` *argument* ... `)`]
:   A value, which can stand wherever an item can that is only read. An argument can be an expression or another function; a comma between them is not needed.

A function that gives a number does so with all its digits. `DISPLAY` writes it without zeros in front or behind the point, and with a `-` but no `+`. A function that gives a text can have a part taken: `FUNCTION UPPER-CASE(T) (1:3)`.

Where a function takes a list of values, *table*`(ALL)` stands for all elements; there can be 60 arguments.

If an argument is not one that the function can use, the result is 0.

```{.cobol .run .differs}
01 T.
   05 N PIC 99 OCCURS 4.
PROCEDURE DIVISION.
    MOVE "12050907" TO T.
    DISPLAY FUNCTION MAX(3 8 5) " " FUNCTION SUM(N(ALL)) " "
        FUNCTION MEAN(N(ALL)) " " FUNCTION SQRT(2).
    DISPLAY FUNCTION SQRT(FUNCTION MOD(20 16)) " "
        FUNCTION ABS(-0.50) " " FUNCTION INTEGER(-1.5).
    DISPLAY FUNCTION UPPER-CASE("Ada Lovelace")(5:4).
```

```{.output}
8 33 8.25 1.414213562373
2 .5 -2
LOVE
```

## Numbers {#number-functions}

`ABS(` *x* `)`, `SIGN(` *x* `)`
:   Without its sign; -1, 0 or 1.

`INTEGER(` *x* `)`, `INTEGER-PART(` *x* `)`, `FRACTION-PART(` *x* `)`
:   The whole number that is not above *x*; what is before the point; what is behind it.

`MOD(` *a b* `)`, `REM(` *a b* `)`
:   What is left of *a* divided by *b*: `MOD` has the sign of *b*, `REM` that of *a*.

`FACTORIAL(` *n* `)`
:   1 times 2 ... times *n*; *n* up to 30.

`SQRT(` *x* `)`, `EXP(` *x* `)`, `EXP10(` *x* `)`, `LOG(` *x* `)`, `LOG10(` *x* `)`
:   The square root, powers of *e* and of 10, and the logarithms.

`SIN(` *x* `)`, `COS(` *x* `)`, `TAN(` *x* `)`, `ASIN(` *x* `)`, `ACOS(` *x* `)`, `ATAN(` *x* `)`
:   Angles are in radians.

`PI`, `E`
:   The two numbers, with 20 digits.

`RANDOM` [`(` *seed* `)`]
:   A number from 0 on and below 1. With the same seed there come the same ones; without any, too, as the first one is always the same.

`ANNUITY(` *rate n* `)`, `PRESENT-VALUE(` *rate amount* ... `)`
:   What part of a loan is to be paid each time, if it is paid back in *n* times; what *amount*s that come one after another are worth today. *rate* is that of one period, 0.01 for 1 %.

`ABS`, `SIGN`, the parts, `MOD`, `REM` and `FACTORIAL` are exact. The others have about 15 digits.

```{.cobol .run}
01 X PIC -(6)9.9(6).
01 PAYMENT PIC $$,$$9.99.
PROCEDURE DIVISION.
    COMPUTE X = FUNCTION MOD(-7 3). DISPLAY X.
    COMPUTE X = FUNCTION REM(-7 3). DISPLAY X.
    COMPUTE X = FUNCTION INTEGER(-2.5). DISPLAY X.
    COMPUTE X = FUNCTION INTEGER-PART(-2.5). DISPLAY X.
    COMPUTE X ROUNDED = FUNCTION SIN(FUNCTION PI / 6). DISPLAY X.
    COMPUTE X ROUNDED = FUNCTION LOG(10). DISPLAY X.
    COMPUTE X = FUNCTION FACTORIAL(9). DISPLAY X.
    COMPUTE PAYMENT ROUNDED = 1000 * FUNCTION ANNUITY(0.01 12).
    DISPLAY PAYMENT.
```

```{.output}
      2.000000
     -1.000000
     -3.000000
     -2.000000
      0.500000
      2.302585
 362880.000000
   $88.85
```

## Lists of values {#list-functions}

`MAX(` *v* ... `)`, `MIN(` *v* ... `)`
:   The highest or lowest one. The values are all numbers or all texts, and so is the result.

`ORD-MAX(` *v* ... `)`, `ORD-MIN(` *v* ... `)`
:   Which one it is, from 1 on; the first of several that are equal.

`SUM(` *x* ... `)`, `MEAN(` *x* ... `)`, `MEDIAN(` *x* ... `)`, `MIDRANGE(` *x* ... `)`, `RANGE(` *x* ... `)`
:   The sum; the mean; the one in the middle, or the mean of two; the mean of the highest and the lowest; how far apart these are.

`VARIANCE(` *x* ... `)`, `STANDARD-DEVIATION(` *x* ... `)`
:   Of these values themselves, not of a larger number that they are to stand for.

```{.cobol .run}
01 X PIC ZZ9.99.
PROCEDURE DIVISION.
    DISPLAY FUNCTION MAX("pear" "apple" "plum").
    COMPUTE X = FUNCTION ORD-MIN(5 2 8 2). DISPLAY X.
    COMPUTE X = FUNCTION MEDIAN(5 2 8 1). DISPLAY X.
    COMPUTE X = FUNCTION MIDRANGE(5 2 8 1). DISPLAY X.
    COMPUTE X = FUNCTION RANGE(5 2 8 1). DISPLAY X.
    COMPUTE X = FUNCTION VARIANCE(5 2 8 1). DISPLAY X.
    COMPUTE X = FUNCTION STANDARD-DEVIATION(2 4 4 4 5 5 7 9).
    DISPLAY X.
```

```{.output}
plum
  2.00
  3.50
  4.50
  7.00
  7.50
  2.00
```

## Texts and dates {#text-functions}

`LENGTH(` *item* `)`
:   How many characters it has.

`UPPER-CASE(` *text* `)`, `LOWER-CASE(` *text* `)`, `REVERSE(` *text* `)`
:   In capitals; in small letters; from the end to the beginning.

`TRIM(` *text* [`LEADING` / `TRAILING`] `)`
:   Without the blanks at both ends, or at one. If there is nothing else, one blank stays. (It is of the standard of 2014.)

`NUMVAL(` *text* `)`, `NUMVAL-C(` *text* [*currency*] `)`
:   The number that a text shows: blanks, a sign before or behind it, or `CR` and `DB`, a point; with `NUMVAL-C` also a currency sign and commas. What cannot be in a number is not noticed, but passed over: `TEST-NUMVAL` is not there.

`CHAR(` *n* `)`, `ORD(` *text* `)`
:   The character at place *n* of the program's order, and the place of a character; both begin with 1, so `ORD("A")` is 66.

`CURRENT-DATE`
:   21 characters: the year with 4, month, day, hour, minute, second and hundredths with 2, and how far it is from Greenwich, which here is always `00000`.

`WHEN-COMPILED`
:   The same for when the program was compiled.

`INTEGER-OF-DATE(` *yyyymmdd* `)`, `DATE-OF-INTEGER(` *n* `)`
:   The number of a day, and back. Day 1 is the first of January 1601. 0 if there is no such day.

`INTEGER-OF-DAY(` *yyyyddd* `)`, `DAY-OF-INTEGER(` *n* `)`
:   The same with the days of a year.

```{.cobol .run}
01 T PIC X(12) VALUE "  Ada  ".
01 X PIC -(9)9.99.
01 D PIC 9(8).
PROCEDURE DIVISION.
    DISPLAY "[" FUNCTION TRIM(T) "][" FUNCTION TRIM(T TRAILING) "]".
    DISPLAY FUNCTION REVERSE("stressed").
    COMPUTE X = FUNCTION NUMVAL("  12.50- "). DISPLAY X.
    COMPUTE X = FUNCTION NUMVAL-C("$1,234.50 CR"). DISPLAY X.
    COMPUTE X = FUNCTION INTEGER-OF-DATE(20261228)
        - FUNCTION INTEGER-OF-DATE(20260101). DISPLAY X.
    COMPUTE D = FUNCTION DATE-OF-INTEGER(
        FUNCTION INTEGER-OF-DATE(20261228) + 90). DISPLAY D.
    DISPLAY FUNCTION CHAR(66) FUNCTION LOWER-CASE("ABC").
```

```{.output}
[Ada][  Ada]
desserts
       -12.50
     -1234.50
       361.00
20270328
Aabc
```

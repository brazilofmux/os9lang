# Conditions {#conditions}

## IF {#if}

`IF` *condition* [`THEN`] *statements* [`ELSE` *statements*] [`END-IF`]
:   Without `END-IF` it ends with the sentence. An `ELSE` belongs to the last `IF` before it that has none and has not ended.

`NEXT SENTENCE`
:   Instead of statements: go on behind the next period, which can be further away than the `END-IF`.

`CONTINUE`
:   A statement that does nothing.

```{.cobol .run}
01 N PIC 99.
PROCEDURE DIVISION.
    PERFORM TRY VARYING N FROM 1 BY 4 UNTIL N > 12.
    STOP RUN.
TRY.
    IF N < 10
        IF N < 5 DISPLAY N " small"
        ELSE DISPLAY N " middle"
        END-IF
    ELSE
        DISPLAY N " large"
    END-IF.
    IF N = 5 NEXT SENTENCE ELSE DISPLAY "not five".
```

```{.output}
01 small
not five
05 middle
09 middle
not five
```

## Comparing {#comparing}

*a* [`IS`] [`NOT`] *relation* *b*
:   The relations are `=`, `>`, `<`, `>=`, `<=`, or in words `EQUAL` [`TO`], `GREATER` [`THAN`], `LESS` [`THAN`], `GREATER THAN OR EQUAL TO`, `LESS THAN OR EQUAL TO`. Also `EQUALS`, and `<>` for `NOT =`.

- **Two numbers** are compared by their values, whatever their usage and number of digits. Either can be an expression.
- **Everything else** is compared as text, a character at a time; the shorter one counts as if it had blanks at its end. A whole number is compared by its digits, without a sign. One with digits behind the point cannot be compared with a text.

```{.cobol .run}
01 N PIC 9(3) VALUE 5.
01 T PIC X(5) VALUE "AB".
PROCEDURE DIVISION.
    IF N = 5.00 DISPLAY "the same number".
    IF N = "005" DISPLAY "the same text".
    IF N NOT = "5" DISPLAY "not the same text".
    IF T = "AB" DISPLAY "blanks do not count".
    IF "a" > "Z" DISPLAY "small letters are behind the others".
    IF N * 2 + 1 > 10 DISPLAY "more than ten".
```

```{.output}
the same number
the same text
not the same text
blanks do not count
small letters are behind the others
more than ten
```

## Together {#together}

`NOT`, `AND`, `OR`
:   In this order; parentheses change it. What is behind an `AND` or `OR` is looked at only if it can still matter.

If several relations have the same first operand, or also the same relation, these need not be said again. A `NOT` in front of a relation then goes with it.

```{.cobol .run}
01 N PIC 9 VALUE 4.
PROCEDURE DIVISION.
    IF N = 2 OR 4 OR 6 DISPLAY "even".
    IF N > 1 AND < 5 DISPLAY "from 2 to 4".
    IF N NOT = 1 AND 2 AND 3 DISPLAY "none of these".
    IF NOT (N = 1 OR N = 4) DISPLAY "never".
```

```{.output}
even
from 2 to 4
none of these
```

`IF N NOT = 1 OR 2` is true for every number: it means *N is not 1, or it is not 2*.

## Other questions {#class}

*item* [`IS`] [`NOT`] `NUMERIC`
:   Are there only digits in it, and a sign where one belongs?

*item* [`IS`] [`NOT`] `ALPHABETIC` / `ALPHABETIC-UPPER` / `ALPHABETIC-LOWER`
:   Only letters and blanks; only capitals and blanks; only small letters and blanks?

*item* [`IS`] [`NOT`] *class*
:   Only characters of a `CLASS` in `SPECIAL-NAMES`?

*number* [`IS`] [`NOT`] `POSITIVE` / `NEGATIVE` / `ZERO`
:   Above 0, below 0, 0? The number can be an expression.

*condition*
:   A level 88, or the status of a switch.

```{.cobol .run}
01 T PIC X(4) VALUE "12.5".
01 G.
   05 N PIC 9(3).
01 S PIC S99 VALUE -5.
PROCEDURE DIVISION.
    IF T NOT NUMERIC DISPLAY "a point is no digit".
    MOVE SPACES TO G. IF N NOT NUMERIC DISPLAY "blanks are no digits".
    IF "abc" = SPACES OR S IS NEGATIVE DISPLAY "below 0".
    IF S + 5 IS ZERO DISPLAY "together 0".
    MOVE "Ab c" TO T. IF T ALPHABETIC DISPLAY "letters".
    IF T NOT ALPHABETIC-UPPER DISPLAY "not only capitals".
```

```{.output}
a point is no digit
blanks are no digits
below 0
together 0
letters
not only capitals
```

## EVALUATE {#evaluate}

`EVALUATE` *subject* [`ALSO` *subject*] ... `WHEN` *object* [`ALSO` *object*] ... *statements* ... [`WHEN OTHER` *statements*] [`END-EVALUATE`]
:   Does the statements behind the first `WHEN` whose objects all agree with their subjects, and nothing else. Several `WHEN` in a row have the same statements.

A subject is an item, an expression, a condition, `TRUE` or `FALSE`. There can be 10. For each there is an object:

| Object | Agrees if |
|-----------|----------------|
| *value* | it is equal; the value can be an expression |
| *value* `THRU` *value* | the subject is between them |
| `NOT` ... | the above is not so |
| *condition* | it is as true as the subject |
| `TRUE`, `FALSE` | the subject, a condition, is so |
| `ANY` | always |

```{.cobol .run}
01 AGE PIC 999.
01 MEMBER PIC X VALUE "Y".
PROCEDURE DIVISION.
    PERFORM PRICE VARYING AGE FROM 5 BY 25 UNTIL AGE > 80.
    MOVE "N" TO MEMBER. MOVE 40 TO AGE. PERFORM PRICE.
    STOP RUN.
PRICE.
    EVALUATE AGE ALSO MEMBER
        WHEN 0 THRU 12 ALSO ANY DISPLAY AGE " free"
        WHEN 13 THRU 64 ALSO "Y" DISPLAY AGE " 5 dollars"
        WHEN 13 THRU 64 ALSO NOT "Y" DISPLAY AGE " 8 dollars"
        WHEN OTHER DISPLAY AGE " 4 dollars"
    END-EVALUATE.
    EVALUATE TRUE
        WHEN AGE < 10 DISPLAY "   with somebody else"
        WHEN AGE > 70
        WHEN MEMBER = "N" DISPLAY "   by the front door"
    END-EVALUATE.
```

```{.output}
005 free
   with somebody else
030 5 dollars
055 5 dollars
080 4 dollars
   by the front door
040 8 dollars
   by the front door
```

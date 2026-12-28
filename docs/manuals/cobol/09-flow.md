# The order of statements {#flow}

## PERFORM {#perform}

`PERFORM` *paragraph* [`THRU` *paragraph*]
:   Does what is in the paragraph or section, or in all from the first to the last, and comes back.

`PERFORM` [*paragraph* [`THRU` *paragraph*]] *number* `TIMES`
:   So many times; not at all if it is 0 or below. The number is looked at only once.

`PERFORM` [*paragraph* [`THRU` *paragraph*]] [[`WITH`] `TEST BEFORE` / `AFTER`] `UNTIL` *condition*
:   Again and again, until the condition is true. It is looked at before each time, or with `TEST AFTER` behind it, so that it is done at least once.

`PERFORM` ... [`TEST` ...] `VARYING` *item* `FROM` *first* `BY` *step* `UNTIL` *condition* [`AFTER` *item* `FROM` ... `BY` ... `UNTIL` ...] ...
:   The item begins with *first*, and *step* is added to it each time. With `AFTER`, up to 6 of them, there are loops in loops: the last one goes round first.

Without a paragraph the statements stand between, and `END-PERFORM` ends them. `AFTER` can be there, too, which the standard of 1985 does not allow.

```{.cobol .run}
01 I PIC 99.
01 J PIC 99.
PROCEDURE DIVISION.
MAIN-PART.
    PERFORM STARS 3 TIMES. DISPLAY " ".
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
        DISPLAY I " " NO ADVANCING
    END-PERFORM.
    DISPLAY "then " I.
    PERFORM PAIR VARYING I FROM 1 BY 1 UNTIL I > 2
        AFTER J FROM 5 BY -2 UNTIL J < 2.
    DISPLAY " ".
    PERFORM WITH TEST AFTER UNTIL I > 0 DISPLAY "once" END-PERFORM.
    STOP RUN.
STARS.
    DISPLAY "*" NO ADVANCING.
PAIR.
    DISPLAY I "-" J " " NO ADVANCING.
```

```{.output}
***
01 02 03 then 04
01-05 01-03 02-05 02-03
once
```

A paragraph that is performed can perform others, and also itself. A `PERFORM` ends when the end of its last paragraph is reached, by whatever way. `GO TO` can leave the range; if it comes to the end of a `PERFORM` further out, all those within have ended, too.

## EXIT {#exit}

`EXIT`
:   Does nothing. It is for a paragraph at the end of a range, where a `GO TO` can lead.

`EXIT PARAGRAPH`, `EXIT SECTION`
:   Goes to the end of it.

`EXIT PERFORM`
:   Leaves the innermost `PERFORM ... END-PERFORM`.

`EXIT PERFORM CYCLE`
:   Goes on with its next time.

`EXIT PROGRAM`
:   Goes back to the program that called this one (section 14.2). In the first program it does nothing.

All but the first and the last are of later standards.

```{.cobol .run}
01 I PIC 99.
PROCEDURE DIVISION.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 99
        IF I = 2 EXIT PERFORM CYCLE END-IF
        IF I = 5 EXIT PERFORM END-IF
        DISPLAY I
    END-PERFORM.
    PERFORM CHECK. 
    STOP RUN.
CHECK.
    IF I = 5 DISPLAY "five" EXIT PARAGRAPH END-IF.
    DISPLAY "never".
```

```{.output}
01
03
04
five
```

## GO TO {#goto}

`GO` [`TO`] *paragraph*
:   Goes on there, and does not come back.

`GO` [`TO`] *paragraph* ... `DEPENDING` [`ON`] *item*
:   Goes to the first one if the item is 1, to the second if it is 2 and so on, up to 60 of them; and on to the next statement if there is none.

`ALTER`, and the `GO TO` without a name that belongs to it, are not there.

```{.cobol .run}
01 N PIC 9 VALUE 0.
PROCEDURE DIVISION.
AGAIN.
    ADD 1 TO N.
    GO TO ONE-1 TWO-2 DEPENDING ON N.
    DISPLAY "neither". STOP RUN.
ONE-1.
    DISPLAY "one". GO TO AGAIN.
TWO-2.
    DISPLAY "two". GO TO AGAIN.
```

```{.output}
one
two
neither
```

## The end {#stop}

`STOP RUN` [[`RETURNING` / `GIVING`] *number*]
:   Ends the program, also from one that was called. Open files are closed. The number is what the command ends with; without it, it is `RETURN-CODE`.

`GOBACK`
:   In a program that was called it is `EXIT PROGRAM`, in the first one `STOP RUN`.

The end of the text is a `GOBACK`, too. `STOP` with a literal is not there.

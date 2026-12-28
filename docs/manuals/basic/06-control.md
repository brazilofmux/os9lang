# Control {#control}

## Choosing {#choosing}

`IF` *x* `THEN` *statements* [`ELSE` *statements*]
:   In one line. The statements are the rest of the line, colons and all. Instead of statements there may
    be the number of a line to go to. `IF` *x* `GOTO` *label* is possible, too.

`IF` *x* `THEN` ... [`ELSEIF` *x* `THEN` ...] [`ELSE` ...] `END IF`, `ENDIF`
:   With nothing behind `THEN` it is a block, up to `END IF`. In it there may be any number of
    `ELSEIF`, and then one `ELSE`, each in a line of its own. `ENDIF` is taken for `END IF`.

```{.basic .run}
FOR n = 1 TO 3
  IF n = 1 THEN PRINT "one"; : PRINT "!" ELSE PRINT "not one"
  IF n = 1 THEN
    PRINT "first"
  ELSEIF n = 2 THEN
    PRINT "second"
  ELSE
    PRINT "third"
  END IF
NEXT
```

```{.output}
one!
first
not one
second
not one
third
```

`SELECT` `CASE` *x*
:   Compares a number or a string with the values of the `CASE`s that follow, up to `END SELECT`,
    and does the statements after the first that fits, and no others.

`CASE` *value* [, ...], `CASE` *a* `TO` *b*, `CASE` `IS` *comparison*, `CASE` `ELSE`
:   A value is an expression; or *a* `TO` *b*, both included; or `IS` and a comparison, as in `CASE IS > 7`.
    `CASE ELSE` fits always.

```{.basic .run}
FOR n = 1 TO 9 STEP 2
  SELECT CASE n
    CASE 1: PRINT "one"
    CASE 2, 3: PRINT "two or three"
    CASE 4 TO 6: PRINT "four to six"
    CASE IS > 8: PRINT "large"
    CASE ELSE: PRINT "something else"
  END SELECT
NEXT
```

```{.output}
one
two or three
four to six
something else
large
```

## Repeating {#repeating}

`FOR` *variable* = *start* `TO` *end* [`STEP` *step*]
:   Does the statements up to `NEXT` for each value. The step is 1 if none is given. Start, end and step are worked
    out once. If the start is past the end already, nothing is done.

`NEXT` [*variable* [, ...]]
:   The end of the loop. `NEXT j, i` ends two.

After the loop the variable is one step past the end. If that is more than its type can
have, it is error 6.

```{.basic .run}
FOR i = 1 TO 3: PRINT i; : NEXT: PRINT "and then"; i
FOR i = 10 TO 1 STEP -4: PRINT i; : NEXT i: PRINT
FOR i = 5 TO 1: PRINT "never": NEXT
FOR i% = 32766 TO 32767: PRINT i%: NEXT
```

```{.output}
 1  2  3 and then 4
 10  6  2
 32766
 32767
Error in line 4: Overflow
```

A step that is not exact in binary, such as .1, adds up to a little more or less than one
expects. Here the last sum is just above 1, so there are 10 turns and not 11. Count with whole
numbers where it matters:

```{.basic .run}
FOR x = 0 TO 1 STEP .1: n = n + 1: NEXT: PRINT n; x
```

```{.output}
 10  1
```

`DO` [`WHILE` *x* | `UNTIL` *x*]
:   Begins a loop that goes on while *x* is true, or until it is.

`LOOP` [`WHILE` *x* | `UNTIL` *x*]
:   Ends it. The condition stands at one of the two ends: at the start it may prevent even the first
    turn. Without any, only `EXIT DO` ends the loop.

`WHILE` *x*
:   The same as `DO WHILE`, but the loop ends with `WEND`.

`WEND`
:   Goes back to the `WHILE`.

`EXIT` `FOR`, `EXIT` `DO`
:   Leaves the innermost loop of that kind.

```{.basic .run}
n = 100
DO WHILE n > 10: n = n \ 2: PRINT n; : LOOP: PRINT
DO
  n = n + 1
  IF n = 9 THEN EXIT DO
LOOP UNTIL n > 20
PRINT n
WHILE n > 7: n = n - 1: WEND: PRINT n
```

```{.output}
 50  25  12  6
 9
 7
```

`EXIT` `WHILE` is an extension: QBasic does not have it.

```{.basic .run .differs}
WHILE 1
  n = n + 1: IF n = 5 THEN EXIT WHILE
WEND: PRINT n
```

```{.output}
 5
```

## Going elsewhere {#jumps}

`GOTO` *label*, `GO TO` *label*
:   Goes on there. `GO TO` is the same.

`GOSUB` *label*, `GO SUB` *label*
:   Goes there, and comes back with `RETURN`. `GO SUB` is the same.

`RETURN` [*label*]
:   Back behind the last `GOSUB`, or to the label. Without a `GOSUB` it is error 3.

`ON` *n* `GOTO` *label* [, ...], `ON` *n* `GOSUB` *label* [, ...]
:   Goes to the *n*-th label. With 0, or more than there are, it goes on with the next statement. Below 0 or above
    255 is error 5.

```{.basic .run}
FOR n = 1 TO 3
  ON n GOSUB one, two
NEXT
GOTO done
one: PRINT "one": RETURN
two: PRINT "two": RETURN
done: PRINT "done"
```

```{.output}
one
two
done
```

`GOTO` stays inside its `SUB` or `FUNCTION`, or in the main program. It can leave a loop or
enter one.

## The end {#ending}

`END`, `SYSTEM`
:   Ends the program. Its last line does so as well. All files are closed.

`STOP`
:   Under `basic` it stops the program with `Break in line`, and `CONT` goes on. With `brun` it ends the program.

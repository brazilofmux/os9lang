# Control {#control}

The words of this chapter belong into definitions. At the prompt they would
compile branches, but not run them, and Forth does not warn (section 3.6).

## Choosing {#if}

`IF` ( x -- ), `ELSE` ( -- ), `THEN` ( -- )
:   *x* `IF` *yes* `ELSE` *no* `THEN`: does *yes* if x is not 0, and
    otherwise *no*. `ELSE` and *no* may be left out. `THEN` is where both
    ways meet again.

```{.forth .run}
: SIGN? ( n -- ) DUP 0< IF ." negative" DROP
  ELSE IF ." positive" ELSE ." zero" THEN THEN ;
-5 SIGN?
5 SIGN?
0 SIGN?
```

```{.output}
negative
positive
zero
```

`CASE` ( -- ), `OF` ( x1 x2 -- | x1 ), `ENDOF` ( -- ), `ENDCASE` ( x -- )
:   Choose by a value. `OF` compares x2 with the value under it. If they
    are equal both go, what follows is done, and `ENDOF` goes on after
    `ENDCASE`. If not, only x2 goes. `ENDCASE` removes the value if none
    has fitted, so what stands before it must leave the value on top.

```{.forth .run}
: DAY ( n -- ) CASE
    0 OF ." Sunday" ENDOF
    6 OF ." Saturday" ENDOF
    ." working day " DUP .
  ENDCASE ;
0 DAY
3 DAY
```

```{.output}
Sunday
working day 3
```

## Repeating {#loops}

`BEGIN` ( -- )
:   Where a loop starts.

`UNTIL` ( x -- )
:   Goes back to `BEGIN` if x is 0.

`WHILE` ( x -- ), `REPEAT` ( -- )
:   `BEGIN` *test* `WHILE` *body* `REPEAT`: as long as the test leaves
    something other than 0, does the body and goes back to `BEGIN`.

`AGAIN` ( -- )
:   Goes back to `BEGIN` always. Only `EXIT`, `THROW` or the Break key end
    such a loop.

```{.forth .run}
: HALVES ( n -- ) BEGIN DUP . 2/ DUP 0= UNTIL DROP ;
100 HALVES
: GCD ( n1 n2 -- n3 ) BEGIN DUP WHILE TUCK MOD REPEAT DROP ;
1071 462 GCD .
```

```{.output}
100 50 25 12 6 3 1
21
```

## Counting {#do-loops}

`DO` ( n1 n2 -- )
:   Starts a loop that counts from n2 up to, but not including, n1. It runs
    at least once: with n1 equal to n2 it goes round 65536 times.

`?DO` ( n1 n2 -- )
:   The same, but with n1 equal to n2 the loop is passed over. It is the
    one to use when the count may be 0.

`LOOP` ( -- )
:   Counts up by 1, and goes back unless the limit is reached.

`+LOOP` ( n -- )
:   Counts by n, which may be negative. The loop ends when the count passes
    between n1 - 1 and n1, in either direction.

`I` ( -- n ), `J` ( -- n )
:   The count of the innermost loop, and of the one around it.

`LEAVE` ( -- )
:   Ends the innermost loop at once.

`UNLOOP` ( -- )
:   Removes the innermost loop's counters. `EXIT` out of a loop needs one
    `UNLOOP` for each loop around it.

```{.forth .run}
: UP 5 0 DO I . LOOP ; UP
: DOWN 0 5 DO I . -1 +LOOP ; DOWN
: TWOS 9 0 DO I . 2 +LOOP ; TWOS
: PAIRS 3 0 DO 2 0 DO J . I . SPACE LOOP LOOP ; PAIRS
: FIRST-SPACE ( c-addr u -- n ) 0 ?DO DUP I + C@ BL = IF
  DROP I UNLOOP EXIT THEN LOOP DROP -1 ;
S" one two" FIRST-SPACE . S" one" FIRST-SPACE . S" " FIRST-SPACE .
```

```{.output}
0 1 2 3 4
5 4 3 2 1 0
0 2 4 6 8
0 0  0 1  1 0  1 1  2 0  2 1
3 -1 -1
```

Counting down includes the limit, as `DOWN` shows, since the count has to
pass it.

```{.forth .run .hidden}
VARIABLE N
: ALL 0 0 DO 1 N +! LOOP ; ALL N @ .
: NONE 0 0 ?DO 1 . LOOP ; NONE
: L 10 0 DO I 3 = IF LEAVE THEN I . LOOP ; L
: BIG 32770 32766 DO I U. LOOP ; BIG
: M 3 0 DO I DUP 1 AND IF DROP ELSE . THEN LOOP ; M
: R 10 0 DO I >R R@ 5 = IF R> DROP LEAVE ELSE R> . THEN LOOP ; R
```

```{.output}
0
0 1 2
32766 32767 32768 32769
0 2
0 1 2 3 4
```

The limit and the count are on the return stack, so `R@` cannot reach
under a `DO` what was put there before it.

## Calling and leaving {#calling}

`EXIT` ( -- )
:   Goes back to the caller now.

`RECURSE` ( -- )
:   Calls the word that is being defined. Its name cannot be used yet: that
    would find an older word.

`EXECUTE` ( xt -- )
:   Does the word with this execution token.

`'` ( "name" -- xt )
:   The token of the next word in the input. In a definition it looks when
    that runs.

`[']` ( "name" -- )
:   In a definition: looks now, and the word leaves the token later.

```{.forth .run}
: FACTORIAL ( n -- n! ) DUP 1 > IF DUP 1- RECURSE * THEN ;
7 FACTORIAL .
: APPLY ( n1 n2 xt -- n3 ) EXECUTE ;
3 4 ' + APPLY . 3 4 ' * APPLY .
```

```{.output}
5040
7 12
```

A call takes 2 bytes of the return stack, a `DO` loop 4, a call into another
overlay 8. There are 512 bytes, so recursion goes a little over 200 deep.
Nothing but calls of overlays checks that: deeper, it destroys the line
buffers and then the dictionary.

```{.forth .run .hidden}
: DEEP ( n -- ) DUP IF 1- RECURSE ELSE DROP THEN ;
220 DEEP 1 .
```

```{.output}
1
```

## Words that are filled in later {#defer}

`DEFER` ( "name" -- )
:   Makes a word that does another one, which can be changed. Until then it
    does `ABORT`.

`IS` ( xt "name" -- )
:   Says what it does from now on.

`ACTION-OF` ( "name" -- xt )
:   What it does now.

`DEFER!` ( xt1 xt2 -- ), `DEFER@` ( xt1 -- xt2 )
:   The same with the token of the `DEFER` word on the stack.

This is how two words can call each other:

```{.forth .run}
DEFER ODD?
: EVEN? ( n -- flag ) DUP IF 1- ODD? ELSE DROP TRUE THEN ;
:NONAME ( n -- flag ) DUP IF 1- EVEN? ELSE DROP FALSE THEN ; IS ODD?
7 EVEN? . 8 EVEN? .
```

```{.output}
0 -1
```

```{.forth .run .hidden}
DEFER D 1 2 D
.S
' + IS D 1 2 D . ACTION-OF D ' + = .
' D DEFER@ ' + = . ' * ' D DEFER! 3 4 D .
: S ['] - IS D ACTION-OF D ; S ' - = .
```

```{.output}

3 -1
-1 12
-1
```

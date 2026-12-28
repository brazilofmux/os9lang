# Exceptions {#exceptions}

`CATCH` ( ... xt -- ... 0 | ... n )
:   Does the word. If it comes to its end, leaves a 0 on top of what the word
    left. If it, or a word that it calls, does a `THROW`, the word ends there;
    `CATCH` makes both stacks as deep as they were, and leaves the number.

`THROW` ( ... n -- )
:   With 0, does nothing but remove it. Any other number ends all words up to
    the newest `CATCH`. Without a `CATCH`, Forth writes the error and waits for
    the next line (section 3.6).

`ABORT` ( -- )
:   `-1 THROW`. If nothing catches it, nothing is written.

`ABORT"` ( x "text" -- )
:   In a definition: if x is not 0, does `-2 THROW`, and Forth writes the
    text if nothing catches it. If something does, `AMSG 2@` is the text.

`AMSG` ( -- addr )
:   Two cells with the text of the last `ABORT"` that was done.

```{.forth .run}
: CHECK ( n -- n ) DUP 0< ABORT" no negative numbers" ;
: ROOT ( n -- n' ) CHECK 0 BEGIN 2DUP DUP * < 0= WHILE 1+ REPEAT NIP 1- ;
50 ROOT .
-1 ROOT .
: TRY ( n -- ) ['] ROOT CATCH IF DROP ." cannot do that" ELSE . THEN ;
50 TRY
-1 TRY
```

```{.output}
7
no negative numbers
7
cannot do that
```

After a `THROW` the stack has the right depth, but the values that the word
had taken are not defined. So `TRY` drops one: as many as the word was given.

A `CATCH` also restores the place in the input, and which overlay is in which
window. It does not restore `BASE`, variables, or open files.

## Numbers for your own errors {#own-errors}

- -1 to -255 have a meaning in the standard. Section 3.6 lists those that this
  Forth uses.
- -256 to -4095 are for systems. This Forth has none of these.
- 1 to 255 are NitrOS-9's errors.
- Use 256 and more, or -4096 and less, for your own.

```{.forth .run}
1000 CONSTANT E-EMPTY
: TAKE ( n -- n ) DUP 0= IF E-EMPTY THROW THEN 1- ;
3 TAKE .
0 TAKE .
0 ' TAKE CATCH . DROP
```

```{.output}
2
? error 1000
1000
```

## Cleaning up {#clean-up}

To do something in any case, catch, clean up, and throw again. `THROW`
with 0 does nothing:

```{.forth .run}
: IN-HEX ( xt -- ) BASE @ >R HEX CATCH R> BASE ! THROW ;
: SHOW 255 . ;
: BAD 255 . 1 0 / ;
' SHOW IN-HEX 255 .
' BAD IN-HEX
255 .
```

```{.output}
FF 255
FF ? error -10
255
```

The Break key is error -28. A program that catches all errors catches this
one, too: throw it again, or the user cannot stop the program.

```{.forth .run .hidden}
0 THROW 1 . ABORT 2 .
: A ABORT" gone" ; 0 A 1 ' A CATCH . DROP AMSG 2@ TYPE
: N ['] ABORT CATCH . ['] A CATCH . ; 5 N .S
: L S" 1 THROW" EVALUATE ; ' L CATCH . 7 .
: DEEP 3 0 DO I 1 = IF 9 THROW THEN LOOP ; 5 ' DEEP CATCH . .S
```

```{.output}
1
-2 gone
-1 -2 5
1 7
9 5 5
```

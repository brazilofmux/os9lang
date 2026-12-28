# The interpreter {#interpreter}

## Words and numbers {#words-numbers}

Forth takes the next word from the input: all characters up to a blank.
Then it does the first of these that fits:

1. The word is in the dictionary: Forth does it, or, inside a definition,
   puts it into that (chapter 6).
2. It is a number: that goes on the stack, or into the definition.
3. Neither: error -13, and Forth writes the word before it.

The dictionary is searched from the newest word to the oldest, without
regard to case. So a new definition hides an older one with its name,
without a warning, and only for what is defined afterwards:

```{.forth .run}
: PRICE 10 ;
: TOTAL PRICE 3 * ;
: PRICE 20 ;
PRICE . TOTAL .
```

```{.output}
20 30
```

Since the dictionary comes first, even a number can be redefined. That is
seldom a good idea:

```{.forth .run}
: 5 6 ;
5 .
```

```{.output}
6
```

## How numbers are written {#numbers}

A number has the digits of the current base, in either case, after an
optional `-`. These may stand in front of them:

| Written | Is |
|---|---|
| `$1F` | hexadecimal, whatever the base is |
| `#31` | decimal |
| `%101` | binary |
| `'A'` | the character's code: one character between two apostrophes |
| `1000000.` | a double number: a point at the end |

The sign follows the prefix, so `$-10` is a number and `-$10` is not:

```{.forth .run}
$1F . %101 . 'A' . $-10 .
100000. D.
HEX FF #10 . . DECIMAL
-$10 .
```

```{.output}
31 5 65 -16
100000
A FF
-$10 ? error -13
```

- A number that does not fit into its 16 bits (32 for a double number)
  loses its higher bits, without an error. 99999 becomes -31073.
- A point anywhere but at the end makes the word no number. There are no
  fractions; section 4.3 shows how to do without.
- Numbers from 32768 to 65535 are the same cells as -32768 to -1. `.`
  writes them with a sign, `U.` without:

```{.forth .run}
99999 .
40000 . 40000 U.
```

```{.output}
-31073
-25536 40000
```

`BASE` ( -- addr )
:   The variable with the base for reading and writing numbers, 2 to 36.
    Digits after 9 are the letters from A. With a base of 0 or 1 no
    number can be read; `DECIMAL` still works.

`DECIMAL` ( -- )
:   Makes the base 10.

`HEX` ( -- )
:   Makes the base 16.

`BASE @ .` always writes `10`, since that is how any base is written in
itself. To see it, keep it on the stack:

```{.forth .run}
2 BASE ! BASE @ DUP . DECIMAL .
36 BASE ! ZZ DECIMAL .
```

```{.output}
10 2
1295
```

## Comments {#comments}

`(` ( "text)" -- )
:   Passes over all up to the next `)`. In a file a comment may go on over
    several lines. In a line that is typed it ends with the line.

`\` ( "rest of the line" -- )
:   Passes over the rest of the line; in a block, of the 64 characters.

`.(` ( "text)" -- )
:   Writes the text up to the `)`, also inside a definition, while that is
    made. It is for files that report how far they are.

```{.forth .run}
.( one) 2 . ( three ) 4 . \ 5 .
```

```{.output}
one2 4
```

## The input {#input}

Forth's input is a line that is typed, a line of a file, a block, or a
text for `EVALUATE`. These words work on it:

`SOURCE` ( -- c-addr u )
:   The current line, all of it.

`>IN` ( -- addr )
:   A variable: how many characters of it are done. A program may change
    it.

`SOURCE-ID` ( -- n )
:   Where the input is from: 0 for the terminal or a block, -1 for
    `EVALUATE`, and otherwise the file.

`EVALUATE` ( c-addr u -- )
:   Does the text as if it were a line.

`REFILL` ( -- flag )
:   Gets the next line, or the next block. False at the end of the input,
    and always in an `EVALUATE`.

`PARSE-NAME` ( "name" -- c-addr u )
:   The next word of the input. At the end of the line `u` is 0.

`PARSE` ( char "text" -- c-addr u )
:   All up to the character, which is passed over. Without it, all up to
    the end of the line.

`WORD` ( char "text" -- c-addr )
:   Passes over any such characters, then takes all up to the next one. The
    text is a counted one at `HERE`, where the next definition overwrites
    it. New programs use `PARSE-NAME` or `PARSE`.

`CHAR` ( "name" -- char )
:   The first character of the next word. There must be one: at the end of
    the line the result has no meaning.

`SAVE-INPUT` ( -- x1 ... xn n ), `RESTORE-INPUT` ( x1 ... xn n -- flag )
:   Keep the place in the input, just after `SAVE-INPUT`, and go back to it.
    The flag is true if that failed. Without `file.f` they go back within the current line or
    block only.

`QUIT` ( -- )
:   Ends all that is running, and waits for the next line. The data stack
    stays.

```{.forth .run}
S" 6 7 * ." EVALUATE
CHAR A . PARSE-NAME something TYPE
CHAR ! PARSE all up to here! TYPE
: TWICE SOURCE >IN @ /STRING 2DUP EVALUATE EVALUATE SOURCE >IN ! DROP ;
TWICE 5 .
```

```{.output}
42
65 something
all up to here
5 5
```

```{.forth .hidden file="long.f"}
( a comment
that goes on
over three lines ) .( after it)
: L1 1 . ;                                                         L1
```

```{.forth .run .hidden}
INCLUDE long.f
VARIABLE TIMES : ?AGAIN TIMES @ 2 < IF RESTORE-INPUT . THEN ;
SAVE-INPUT 1 TIMES +! TIMES @ . ?AGAIN
1 2 QUIT 3 4
.S
( open 5 .
6 .
BASE @ HEX NOWORD
BASE @ DECIMAL .
: ABCDEFGHIJKLMNOPQRSTUVWXYZABCDE 31 . ; ABCDEFGHIJKLMNOPQRSTUVWXYZABCDE
: ABCDEFGHIJKLMNOPQRSTUVWXYZABCDEF ;
CREATE
S" x" EVALUATE
: SID SOURCE-ID . ; SID S" SID" EVALUATE
```

```{.output}
after it1
1 0 2
1 2
6
NOWORD ? error -13
16
31
? error -19
? error -16
x ? error -13
0 -1
```

`TWICE` does the rest of the line two times, and then sets `>IN` to its
end so that Forth does not do it a third time.

## What Forth answers {#answers}

At the end of each line Forth writes ` ok`. It does not while a
definition is unfinished: a line without it says that a `;` is still
missing. If nothing seems to work any more, type a `;`.

```{.forth .run}
: AREA ( w h -- )
  * ." The area is " . ;
6 7 AREA
```

```{.output}
The area is 42
```

## Errors {#errors}

A word reports an error with `THROW` and a number. If the program does not
catch it (chapter 9), Forth writes `? error` and the number, always in
decimal. It empties both stacks, ends a definition that was being made,
and goes on with the next line that is typed. The base stays.

| Error | Means |
|------|------------------------|
| -1 | `ABORT`; nothing is written |
| -2 | `ABORT"`; its text is written |
| -4 | more was taken from the stack than there was |
| -5 | too many overlay calls inside each other |
| -8 | the dictionary is full |
| -9 | files that `INCLUDE` each other are nested too deep |
| -10 | a division by zero |
| -13 | not a word and not a number |
| -16 | a name is missing after a word like `:` |
| -18 | a text is too long |
| -19 | a name with more than 31 characters |
| -28 | the Break key; Forth writes `Break` |
| -33 | a block could not be read or written |
| -35 | a block number that is not allowed |
| -38 | the file is not there; or a name of a block file is too long |
| -78 | a text for `REPLACES` is too long |
| 1 to 255 | an error of NitrOS-9: 216, for one, says that a file is not there |

**What is not checked.** This Forth is small and fast, and leaves some
mistakes to you:

- The stack is checked after each word that is *typed*, not inside a
  definition.
- What is checked is only that no more was taken than there was, once the
  word is done. A word that takes two values and leaves one, like `+`, finds
  a meaningless second one if there is none, and leaves a meaningless sum.
  `DUP` with an empty stack does so, too.
- `IF` without `THEN`, or `DO` without `LOOP`, is not noticed.
- `>R` and `R>` belong into definitions. Typed at the prompt they take
  away what Forth itself needs, and it may stop answering.
- A word may write anywhere in the process's 64K.

```{.forth .run}
1 DROP DROP
: ONE-TOO-MANY DROP DROP 5 ;
1 ONE-TOO-MANY .
```

```{.output}
? error -4
5 ? error -4
```

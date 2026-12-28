# Introduction {#introduction}

## A first session {#first-session}

With the disk in drive 1:

```
chd /d1
chx /d1/cmds
forth
```

Forth answers each line with ` ok`. A line is a row of words with blanks
between them, and Forth does them from left to right. A number goes on
the stack; other words take their values from there and leave their
results there. `.` takes the top of the stack and writes it:

```{.forth .run}
2 3 4 * + .
```

```{.output}
14
```

`:` makes a new word from others, up to the `;`:

```{.forth .run}
: SQUARED ( n -- n*n ) DUP * ;
12 SQUARED .
3 SQUARED 4 SQUARED + .
```

```{.output}
144
25
```

What is in parentheses is a comment. The blank after `(` is needed,
since `(` is a word, too.

A new word may be used like any other, in definitions as well:

```{.forth .run}
: STARS ( n -- ) 0 ?DO [CHAR] * EMIT LOOP ;
: TRIANGLE ( n -- ) 1+ 1 ?DO CR I STARS LOOP CR ;
4 TRIANGLE
```

```{.output}

*
**
***
****
```

`BYE` leaves Forth.

A word that Forth does not know, and that is not a number, stops the
line. The stack is emptied, but all definitions stay:

```{.forth .run}
1 2 TRIPEL 4 .
3 .
```

```{.output}
TRIPEL ? error -13
3
```

The numbers of errors are in section 3.6.

## What this Forth is {#this-forth}

- A cell has 16 bits, a double number 32. Addresses are cells.
- It is direct threaded: a definition is a list of addresses, and the top
  of the stack is in the register D.
- A definition is made straight into memory, and runs at once. There is
  no separate compiler.
- Names may be written in either case, and are 1 to 31 characters long.
- The high byte of a cell comes first, at the lower address, as is usual
  on a 6809.
- Memory outside the 64K that a program can see is used by *overlays*
  (chapter 14).

Of the standard it has these word sets:

| Word set | |
|--------------|--------------------|
| Core | all |
| Core extensions | all but `[COMPILE]`, which the standard calls obsolescent |
| Exception | all |
| Block | all |
| Double-Number | all; `INCLUDE double.f` first |
| String | all; `INCLUDE string.f` first |
| File-Access | all; `INCLUDE file.f` first |
| Programming-Tools | only `.S`, `STATE`, `AHEAD`, `BYE` and `EDITOR` |
| Facility, Floating-Point, Locals, Memory-Allocation, Search-Order, Extended-Character | none |

## The two programs {#programs}

`forth`
:   Has everything that this manual describes, but for the three word
    sets that must be `INCLUDE`d. It needs its file `forth.ovl` beside it.

`forth63`
:   The kernel only: about 170 words. `INCLUDE core.f` makes a usable
    Forth of it. It is for building a system of your own, with more room
    or with other parts (section 2.4).

Both are on the disk for a 6309 and on the disk for a 6809. The programs
are not the same: the one for a 6309 says `needs a 6309` on a 6809, and
ends. All else is the same on both, but for the speed.

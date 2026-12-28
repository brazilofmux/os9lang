# Introduction {#introduction}

## A first session {#first-session}

With the disk in drive 1, on a screen with 80 columns:

```
chd /d1
chx /d1/cmds
basic
```

`basic` is for typing programs in and trying them. A line with a number
goes into the program. Without a number, it is done at once:

```{.basic .run .prompt}
10 FOR I = 1 TO 3
20 PRINT I; I * I
30 NEXT
RUN
PRINT I
```

```{.output}
OK
 1  1
 2  4
 3  9
OK
 4
```

`basic` says `OK` when it is ready again. Not after a line that went into the
program: that is why there is one before the first number here. The variables
stay when a program has ended. `SYSTEM` leaves `basic`.

A larger program is better written with an editor, into a file whose
name ends in `.bas`. It needs no numbers for its lines:

```{.basic .run}
' the average of some numbers
DO
  READ x
  IF x < 0 THEN EXIT DO
  sum = sum + x: n = n + 1
LOOP
PRINT "The average of"; n; "numbers is"; sum / n
DATA 5, 7.5, 12, -1
```

```{.output}
The average of 3 numbers is 8.166667
```

If that is the file `average.bas`, then

```
bc average
brun average
```

compile it and run it.

## What this BASIC is {#this-basic}

- It is a compiler. A mistake in a line shows before the program runs, and
  names and types cost nothing while it does. `basic` compiles
  each line as it is typed.
- The compiler makes P-code, which `brun` runs. The code is outside the
  64K that a program sees, so a program can be larger than that.
- There are INTEGERs, LONGs, SINGLEs and DOUBLEs with their exact ranges, and
  strings of up to 32,767 characters.
- There are `SUB`, `FUNCTION`, records, `SELECT CASE`, `ON ERROR`, files,
  pictures and sound. Old programs with a number at each line run as well.
- An array may be larger than 64K, up to the machine's memory.

## The programs {#commands}

| In `CMDS` | |
|--------|------------------------|
| `basic` | the prompt: programs are typed and run there. It needs `basic1` |
| `bc` | the compiler. It needs `bc1` and `bcasm` |
| `brun` | runs a program. It needs `brunlib` |
| `crun`, `crunlib` | what `basic1`, `bc1` and `bcasm` themselves run with |

A compiled program needs only `brun` and `brunlib`. They are on the disk for a
6309 and on the disk for a 6809, and are not the same there. A compiled
program is the same on both.

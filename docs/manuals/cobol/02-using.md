# Using it {#using}

## The compiler {#cobol}

```
cobol [options] prog [other ...] [-o name]
```

compiles `prog.cob` into the program `prog`. The ending can be left out if it is `.cob`. The *other*s are programs that this one calls, also in files (section 14.1), or, with the ending `.o`, already compiled.

`-o` *name*
:   The program's name, if it is not to be that of the source.

`-free`, `-fixed`
:   The form of the source: free, or in columns. Without them the first line decides (section 3.1).

`-I`*folder*
:   Where `COPY` looks for files that are not in the data directory (section 3.6).

`-c`
:   Makes only *prog*`.o`, for a program that others call.

`-p` *list*
:   Which paragraphs are to share a page (section 21.2).

`-fd` *table*`.dbf`
:   Compiles nothing, but writes the `FD` and the record for a table that is there (section 16.5).

```{.cobol file="six.cob"}
IDENTIFICATION DIVISION.
PROGRAM-ID. SIX.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 99.
PROCEDURE DIVISION.
    MULTIPLY 6 BY 7 GIVING N
    DISPLAY N.
```

```{.cobol .run .shell}
cobol six
crun six
cobol six.cob -o answer
crun answer
```

```{.output}
42
42
```

## Errors in the source {#errors-source}

An error is named with its file and line. The compiler goes on behind the next period, so one can hide another, or cause it. After twelve it stops. There is no program then.

```{.cobol .run}
01 N PIC 99.
01 T PIC X(5) VALUE "too long".
PROCEDURE DIVISION.
    MOVE 1 TO M.
    DISPLAY N.
    IF N DISPLAY "is".
```

```{.output}
prog.cob:2: this VALUE is longer than its item
prog.cob:4: this name is not known: M
prog.cob:6: this is no condition: DISPLAY
3 errors
```

A line of a file that `COPY` names is called by that file's name. Chapter 23 has all messages. There are no warnings: what is not wrong is not mentioned.

## Running a program {#crun}

```
crun prog [+n ...]
crun #40k prog
```

*prog* is looked for in the data directory. `crun` does not know where commands are; a program that is to be a command can be called with its full name, `crun /dd/progs/six`.

`+3` turns on the switch `SWITCH-3` (section 4.5). The other parameters are for the program (section 10.4).

`#40k` gives the program more memory for its variables, if it says `out of memory` (section 21.3).

What is typed and written can be sent elsewhere by the shell, with `<` and `>`; `>>` is for errors. The Break key ends a program that is not waiting in a form.

The command ends with the status that the program gives: `STOP RUN 3`, or what is in `RETURN-CODE`. 0 is good. The shell shows another one as an error, and a procedure file stops there, unless it has `-x`:

```{.cobol file="three.cob"}
IDENTIFICATION DIVISION.
PROGRAM-ID. THREE.
PROCEDURE DIVISION.
    DISPLAY "I end with 3".
    STOP RUN 3.
```

```{.cobol .run .shell}
cobol three
crun three
```

```{.output}
I end with 3
```

## Errors while it runs {#errors-run}

Most of what can go wrong is left to the program: `ON SIZE ERROR`, `INVALID KEY`, `FILE STATUS`. What it does not look at is an error only for files. Then the program ends, and says so on the path for errors:

```{.cobol .run .differs}
FILE-CONTROL.
    SELECT IN-FILE ASSIGN TO "nothing.dat".
FILE SECTION.
FD IN-FILE.
01 IN-REC PIC X(10).
PROCEDURE DIVISION.
    DISPLAY "Opening".
    OPEN INPUT IN-FILE.
    DISPLAY "Never here".
```

```{.output}
Opening
file status 35: nothing.dat
```

A subscript that is outside of its table also ends it, and so does a part of a field that is not there:

```{.cobol .run .differs}
01 T.
   05 E PIC 9 OCCURS 5.
01 N PIC 99.
PROCEDURE DIVISION.
    INITIALIZE T.
    PERFORM VARYING N FROM 1 BY 1 UNTIL N > 9
       DISPLAY N " " E(N)
    END-PERFORM.
```

```{.output}
01 0
02 0
03 0
04 0
05 0
06
crun: program line 8: index out of range
```

# Using it {#using}

## The compiler {#compiler}

```
bc prog
brun prog [text]
```

`bc prog` compiles the file `prog.bas` of the data directory into `prog`, a file
for `brun`. If there are mistakes it lists them, each with its line, and makes no
program:

```{.basic .run}
PRINT "one"
PRNT "two"
x = (3 + 4
```

```{.output}
bc: line 2: "=" expected
bc: line 3: ")" expected
bc: 2 error(s)
```

(QBasic names only one mistake at a time, in other words.) The rest of a
line with a mistake is not looked at. Chapter 17 lists what the compiler can say.

Compiling a small program takes a quarter of a minute, and one of 200 long lines
not quite three minutes, or more than four on a 6809. The files `prog.p` and `prog.q`, which
`bc` makes on its way, are deleted at the end.

`brun` runs the program, with the input and the output that it is given. Both may
be files, as for any command of NitrOS-9. A line that `INPUT` takes from a file is
shown in the output, so that it looks as if it had been typed.

An error that the program does not handle ends it:

```{.basic .run}
PRINT "before"
x = 5 / y
PRINT "after"
```

```{.output}
before
Error in line 2: Division by zero
```

The line is that of the file, counted from 1, not a number that the line itself begins
with. The Break key ends the program in the same way, with `Break in line 2`.

## The prompt {#prompt}

```
basic [name]
```

starts `basic`, and loads a program if one is named. What is typed is one of three
things:

- **A line with a number** goes into the program, at its place, or
  replaces the one that has this number. Numbers are 0 to 65529. If nothing follows the
  number, the line goes. A mistake in the line is told at once; the line stays,
  and can be typed again.
- **A command** of those below.
- **Anything else** is a statement, and is done at once. It can use the
  variables, `SUB`s and lines of the program.

The commands, in capitals or not:

`RUN` ["*file*"]
:   Runs the program, with new variables. With a name, loads that program first.

`LIST` [*lines*]
:   Shows the program, or some lines: `LIST 20`, `LIST 20-50`, `LIST 20-` or
    `LIST -50`.

`DELETE` *lines*
:   Takes lines out, which are written as for `LIST`.

`NEW`
:   Takes the program and all variables out.

`LOAD` *file*, `SAVE` [*file*]
:   Read a program from a file, and write it into one. Without a `.` in the name,
    `.bas` is added. `SAVE` alone writes into the file that the program came from. If there is
    another file with the name, it asks first.

`CLEAR`
:   Empties all variables, and closes all files.

`CONT`
:   Goes on after `STOP`, after Break, or with the statement in which an error was.

`SYSTEM`
:   Leaves `basic`.

`NEW`, `LOAD`, `RUN` with a name and `SYSTEM` ask before a program goes that
has not been saved.

```{.basic .run .prompt}
10 PRINT "the start"
20 X = 6
30 STOP
40 PRINT X * 7
RUN
PRINT X
X = 5
CONT
LIST 20-30
20
LIST
```

```{.output}
OK
the start
Break in line 30
OK
 6
OK
OK
 35
OK
20 X = 6
30 STOP
OK
10 PRINT "the start"
30 STOP
40 PRINT X * 7
```

`CONT` is not possible once a line has been changed. The variables stay when lines
are changed, until the next `RUN`.

**Programs from files.** `LOAD` compiles as it goes, 5 lines or so in a second. If no line of
the file has a number they get 10, 20, 30 and so on, and else a line without one gets the number
after that of the line before it. `RUN` then only joins the lines, which takes a few
seconds at most.

**What a statement without a number cannot be:** `SUB`, `FUNCTION`, `TYPE`, `DATA`,
`DEF FN`, `ON ERROR` and `RESUME` need a line with a number. All of a loop must be in the
one line:

```{.basic .run .prompt}
FOR I = 1 TO 3: PRINT I; : NEXT: PRINT
FOR I = 1 TO 3
DATA 5
PRINT 1 / 0
```

```{.output}
OK
 1  2  3
OK
FOR without NEXT
OK
only in a line with a number
OK
Error: Division by zero
```

**What fits.** A program has at most 450 lines and 300 names here; `bc` takes more. On a machine
with 512K a program of 50K still runs, if nothing else needs memory.

## Break {#break}

The Break key stops a program. Under `basic` its variables stay, and `CONT` goes on. It also ends
`LIST` and `LOAD`. A program cannot trap it with `ON ERROR`.

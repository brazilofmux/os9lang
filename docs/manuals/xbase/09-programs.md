# Programs {#programs}

A program is a file of commands, *name*`.prg`. All commands of the prompt may be in it, and the statements of this chapter, which only make sense there.

## Running one {#do}

`DO` *name* [ `WITH` *expression*, ... ]
:   runs the procedure of that name, or, if there is none, the file *name*`.prg` in the current folder. The values become its parameters. Afterwards the caller goes on behind the `DO`.

`RETURN` [ *expression* ]
:   ends the program or procedure; so does its last line. For a function the expression is the result.

`RETURN TO MASTER`
:   ends all up to the program that was started first; that one goes on.

`CANCEL`
:   ends all programs. The tables stay open. A program that was started from the shell ends with an error.

`QUIT` ends xBase as well.

A file is read once and kept in memory, until all programs are done. It is looked through then: `IF`, loops and their ends must match, or the program does not begin. A mistake in a command is only found when
the program comes there. `DO`s can be 24 deep, functions and what they call counted.

## IF, DO CASE {#if}

`IF` *condition* ... [ `ELSEIF` *condition* ... ] [ `ELSE` ... ] `ENDIF`
:   does the commands behind the first condition that is true, or those behind `ELSE`. There may be several `ELSEIF`.

`DO CASE` ... `CASE` *condition* ... [ `OTHERWISE` ... ] `ENDCASE`
:   the same, written otherwise. Of several conditions that are true only the first one counts.

```{.xbase .run as="clipper"}
n = 15
if n > 20
  ? "much"
else
  if n > 10
    ? "some"
  endif
endif
do case
case n % 15 = 0
  ? "FizzBuzz"
case n % 5 = 0
  ? "Buzz"
otherwise
  ? n
endcase
```

```{.output}
some
FizzBuzz
```

## Loops {#loops}

`DO WHILE` *condition* ... `ENDDO`
:   as long as the condition is true. `WHILE` without `DO` is right, too.

`FOR` *name* `=` *from* `TO` *limit* [ `STEP` *number* ] ... `NEXT`
:   counts. With a step below 0 it counts down. The limit and the step are worked out anew for each turn. Behind the loop the variable has the first value that was too much.

`LOOP`
:   goes on with the next turn.

`EXIT`
:   leaves the loop.

```{.xbase .run as="clipper"}
for i = 10 to 1 step -3
  ?? i
next
? i
for i = 1 to 100
  if i % 2 = 0
    loop
  endif
  if i > 7
    exit
  endif
  ?? i
next
```

```{.output}
        10         7         4         1
        -2         1         3         5         7
```

`END` ends any of these blocks. They can be 15 deep in one another in each program.

## Procedures {#procedures}

`PROCEDURE` *name* [ `(` *name*, ... `)` ]
:   begins a procedure. It ends at the next `PROCEDURE` or `FUNCTION`, or at the end of the file.

`PARAMETERS` *name* [, ... ]
:   gives names to the values that `DO ... WITH` passes. Those of the first line, in brackets, are the same but `LOCAL`.

`SET PROCEDURE TO` *file*
:   makes the procedures of another file known. There is one such file at a time; without a name it is closed.

Procedures stand behind the program in the same file, and all of the files that were read are known as long as a program runs. (dBASE III PLUS finds them only in the file of `SET PROCEDURE`.)
A file that has nothing in front of its first `PROCEDURE` begins with that one.

**A variable that is passed is the variable itself:** if the procedure changes its parameter, the caller's variable changes. Any other expression, `(x)` or `x + 0`, is only a value.

```{.xbase .run}
a = 1
b = 1
do double with a, (b)
? a, b

procedure double
parameters x, y
x = x * 2
y = y * 2
```

```{.output}
         2          1
```

`PCOUNT()`
:   how many values were passed. A parameter that got none has no value.

```{.xbase .run as="clipper"}
do hello with "Ada"
do hello

procedure hello
parameters who
if pcount() = 0
  who = "world"
endif
? "Hello " + who, type("nobody")
```

```{.output}
Hello Ada U
Hello world U
```

A procedure may call itself, if its variables are `PRIVATE` or `LOCAL`.

## Functions of one's own {#functions}

`FUNCTION` *name* [ `(` *name*, ... `)` ]
:   begins a function. It is called in an expression, *name*`(`*value*, ... `)`, and gives the value of its `RETURN`, or `.F.` if that has none.

Functions get values, not the variables themselves. `@`*name* passes the variable. A call can also be a command of its own, `beep(3)`; then the result is not used. A procedure may be called like a function, and a function by `DO`.

```{.xbase .run as="clipper"}
? fact(5), max3(1, 7, 4)
n = 1
inc(@n)
inc(n)
? n

function fact(n)
return iif(n < 2, 1, n * fact(n - 1))

function max3(a, b, c)
return max(a, max(b, c))

procedure inc(x)
x = x + 1
```

```{.output}
       120          7
         2
```

A function that has the name of one of xBase's own is taken instead of it, if the whole name is the same. It may work with the tables, also in `LIST` or `REPLACE`, but it cannot close a table
that the command needs.

## Text {#text}

`TEXT` ... `ENDTEXT`
:   writes the lines between them as they are. Macros work in them.

```{.xbase .run as="clipper"}
who = "Ada"
text
Dear &who.,

   "quotes" && this too
endtext
```

```{.output}
Dear Ada,

   "quotes" && this too
```

## Leaving from deep inside {#sequence}

`BEGIN SEQUENCE` ... [ `RECOVER` [ `USING` *name* ] ... ] `END`
:   does the commands. A `BREAK` in them, or in what they call, goes to `RECOVER`, or behind `END`.

`BREAK` [ *expression* ]
:   does that. The variable of `USING` gets the value.

```{.xbase .run as="clipper"}
begin sequence
  ? "one"
  do deep
  ? "never"
recover using why
  ? "stopped:", why
end
? "behind it"

procedure deep
do deeper

procedure deeper
break "no paper"
```

```{.output}
one
stopped: no paper
behind it
```

12 of them can be inside of each other. An error of a command does not get there by itself: that is what `ON ERROR` is for. `EXIT` and `LOOP` may lead out of a sequence, `RETURN` as well.

## Errors {#errors}

If a command in a program has an error and nothing else was said, the message is shown, the line, and who called whom. Then the user is asked:

`Cancel, Ignore, or Suspend? (C, I, or S)`

`C` ends all programs, `I` goes on with the next command, `S` gives the prompt while the program waits. If the input or the output is not the terminal nobody is asked, and the program ends.

```{.xbase .run .noqb}
do one with 5

procedure one
parameters n
? n + "x"
```

```{.output}
Data type mismatch.
? n + "x"
In ONE, line 5
Called from PROG, line 1
```

`ON ERROR` *command*
:   from now on this command is done instead, usually `DO` *procedure*. Behind it the program goes on with the command after the one that had the error. `ON ERROR` alone ends it. While it is at work a second error is shown as usual.

`RETRY`
:   in what `ON ERROR` called: goes back and does the command again that had the error.

`ERROR()`, `MESSAGE()`
:   the number and the text of the last error (chapter 21).

```{.xbase .run as="none"}
on error do trouble with error(), message()
file = "nosuch"
use &file
? alias(), reccount()
x = 1 / 0
? "goes on"
on error

procedure trouble
parameters n, text
? n, text
if n = 1
  file = "members"
  use members
endif
```

```{.output}
         1 File does not exist.
MEMBERS          5
       201 Division by zero.
goes on
```

`ON ESCAPE` *command*
:   is done when `BREAK` is pressed, instead of asking. `SET ESCAPE OFF` makes `BREAK` do nothing.

`ON KEY` *command*
:   is done between two commands when a key was pressed that nobody has read. It must read it, with `INKEY()`, or it is called again and again. It is not called while it is at work already.

`SUSPEND`
:   gives the prompt in the middle of a program. Its variables can be looked at and changed.

`RESUME`
:   goes on behind the `SUSPEND`. `CANCEL` ends the program instead.

`PROCNAME()`, `PROGRAM()`
:   the name of the procedure that runs.

`LINENO()`, `PROCLINE()`
:   the number of the line in its file.

To look for a mistake: `SUSPEND` where it may be, then `DISPLAY MEMORY`, `DISPLAY STATUS`, `? lineno()`. `SET ECHO` and `SET STEP` are taken, but do nothing.

# Introduction {#introduction}

xBase works on tables. A **table** is a file with records that all have the same fields: a name, a date, an amount. Commands go
through a table, find records in it, change them, show them or make sums of them. They are typed at a prompt, or stand in a program.

## Starting it {#starting}

`xbase`
:   starts xBase with its prompt, a point. It needs `crun` and `crunlib`, which are on the same disk in `CMDS`. A window of 80 columns is what all screens
    are made for.

`xbase` *program* [ *argument* ... ]
:   runs the program *program*`.prg` and ends with it. The arguments become the values of its `PARAMETERS` (section 9.4), as text.

`QUIT`
:   ends xBase, in a program, too. All files are closed.

The first line here is what starts it; the others are the file `age.prg`:

```{.xbase .run cmd="xbase age" args="Ada 36" as="clipper"}
parameters who, age
? who, "is", val(age) + 1, "next year"
quit
? "never"
```

```{.output}
Ada is         37 next year
```

## A first session {#session}

This makes a table, puts two records into it and looks at them. The prompt's points and what xBase answers are not shown here
with the commands, but below them.

```{.xbase .run .prompt}
create books (title C 20, author C 12, year N 4, price N 6 2)
append blank
replace title with "Starting FORTH", author with "Brodie"
replace year with 1981, price with 16.95
append blank
replace title with "Pascal", author with "Jensen, Wirth"
replace year with 1974, price with 9.9
list
list title, price * 2 for year > 1980
sum price
use
```

```{.output}
      1 record replaced
      1 record replaced
      1 record replaced
      1 record replaced
Record#  TITLE                AUTHOR       YEAR  PRICE
      1  Starting FORTH       Brodie       1981  16.95
      2  Pascal               Jensen, Wirt 1974   9.90
Record#  title                    price * 2
      1  Starting FORTH               33.90
      2 records summed
         price
         26.85
```

`Jensen, Wirth` has 13 characters, the field 12: a text that is too long for its field is cut. `USE` without a name closes the table.

Usually one does not type fields with `REPLACE`: `APPEND` shows a form for new records, `EDIT` one for those that are there, and
`BROWSE` shows many records at once (chapter 12).

## The prompt {#prompt}

A line is one command. After `Enter` it is done, and the next point appears. At the prompt, and only there, commands say what they did:
`3 records replaced`. `SET TALK OFF` keeps them quiet (section 16.2).

After a mistake the message has three lines: what is wrong, a `?` at the place, and the line.

```{.xbase .run .prompt}
? 5 * (2 + 1
lisst
? nosuch + 1
```

```{.output}
Unbalanced parenthesis.
            ?
? 5 * (2 + 1
Unrecognized command verb.
?
lisst
Variable not found.
            ?
? nosuch + 1
```

The `?` stands where the mistake was noticed; that may be a little behind it. All messages are in chapter 21.

`BREAK` stops a command that takes too long. What it has changed until then stays changed.

`RUN` *command* / `!` *command*
:   starts another program, or the shell, and comes back when that is done. The tables that are open can be read by the other program meanwhile.
    If it ends with an error, `Error #` and its number are shown.

## Programs {#programs-intro}

A program is a text file with commands, one in a line, whose name ends in `.prg`. `MODIFY COMMAND` *name* is an editor for it (section 12.6), but
any other does as well. `DO` *name* runs it from the prompt.

A program that is started from the shell with `xbase` *name* has nothing on the screen but what it writes itself.
Chapter 9 is about programs.

## Files {#files}

| File | has |
|-------|-------------------------------|
| `.dbf` | a table |
| `.dbt` | the memos of a table with the same name (chapter 13) |
| `.ndx` | an index: the order of a table by some expression (section 8.1) |
| `.prg` | a program |
| `.fmt` | a form for `EDIT` and `APPEND`, a program with `@` commands (section 11.6) |
| `.frm`, `.lbl` | how a report or labels look (chapter 15) |
| `.mem` | variables that were saved (section 4.6) |
| `.txt` | text |
| `.prn` | what would have gone to the printer (section 14.1) |
| `.lck` | the locks of a table that several use (chapter 17) |

The first seven have the form that dBASE III PLUS gives them, so tables can go to other computers and come back.

A command that needs a file adds the usual ending if the name has no point: `USE members` opens `members.dbf`. `ERASE`, `RENAME`, `COPY FILE` and
`FILE()` need the whole name. A name may be a path, `/d0/data/members`; if there is a blank or a comma in it, it is in quotation marks.
Behind `(` stands an expression that says the name:

```{.xbase .run as="none"}
which = "mem" + "bers"
use (which)
? dbf(), reccount(), file("members.dbf"), file("members")
```

```{.output}
members.dbf          5 .T. .F.
```

`SET DEFAULT TO` *folder*
:   changes to another folder; all names of files that do not begin with `/` are from there on. `File does not exist.` says that there is no such folder.

`ERASE` *file* / `DELETE FILE` *file*
:   erases a file. That of a table takes its memos and its locks along; the indexes stay.

`RENAME` *file* `TO` *new*
:   gives a file another name; with a table its memos get theirs, too. `File cannot be created.` says that the new name is taken.

A table that is open cannot be erased or renamed: `File is already open.`

```{.xbase .run .prompt}
rename members.dbf to people.dbf
use people
? dbf(), file("members.dbf")
erase people.dbf
use
erase people.dbf
? file("people.dbf")
```

```{.output}
people.dbf .F.
File is already open.
                ?
erase people.dbf
.F.
```

If `SAFETY` is on, as it is at the start, a command at the prompt asks before it writes over a file that is there:
`already exists, overwrite it? (Y/N)`. A program is not asked, and with input that does not come from the keyboard nobody is.

## What it needs {#needs}

xBase runs in 512K, two of them at once need more. It is made of pages that `crun` changes as they are needed, and it takes
all memory that is free, up to 256K, to keep parts of tables in. Tables and programs are read and written on every disk that NitrOS-9 has. There is a version for the 6309 and one for
the 6809 (chapter 19); they do the same.

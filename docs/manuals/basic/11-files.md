# Files {#files}

A program can have files open under the numbers 1 to 255, 13 at once.
Their names are NitrOS-9's: `notes`, `/d1/texts/notes`; a name without a `/` in front is in the data directory. `\` is taken for `/`.

## Opening and closing {#open}

`OPEN` *name* `FOR` *mode* `AS` [`#`]*n* [`LEN` `=` *length*]
:   Opens a file under the number *n*. The mode is one of these:

| Mode | |
|----|----------------------------|
| `INPUT` | to be read from its start. It must be there |
| `OUTPUT` | a new file. One with this name is emptied |
| `APPEND` | to write on at its end; made if it is not there |
| `RANDOM` | records of *length* bytes, or 128, to be read and written in any order. This is the mode if none is given |
| `BINARY` | bytes, in any order |

`OPEN` *letter*, [`#`]*n*, *name* [, *length*]
:   The same in the old form. The letter is a string: `"I"`, `"O"`, `"A"`, `"R"` or `"B"`.

`CLOSE` [[`#`]*n* [, ...]]
:   Closes the files, or all if none is named. The program's end closes all, too.

`RESET`
:   Closes all files.

`FREEFILE`
:   The lowest number that is not in use.

`FILEATTR`(*n*, *x*)
:   For *x* = 1 the file's mode: 1 for `INPUT`, 2 `OUTPUT`, 4 `RANDOM`, 8 `APPEND`, 32 `BINARY`. For *x* = 2 NitrOS-9's number of its path.

Instead of a file, the name can be `SCRN:` or `CONS:` for the terminal, `KYBD:` for the keyboard, `LPT1:` for the printer, `NUL` for nothing, or
that of any device of NitrOS-9.

## Text {#text-files}

`PRINT` `#`*n*, ..., `WRITE` `#`*n*, ...
:   Write to the file what they would write to the screen. `PRINT #n, USING` as well.

`INPUT` `#`*n*, *variable* [, ...]
:   Reads the next values. They end at a comma or at the line's end, numbers also at a blank.

`LINE` `INPUT` `#`*n*, *variable*
:   Reads the next line.

`INPUT$`(*count*, [`#`]*n*)
:   The next *count* characters, whatever they are.

`EOF`(*n*)
:   -1 if all has been read, and 0 if not. To read more is error 62.

`WIDTH` `#`*n*, *columns*
:   Lines get no longer than this: what does not fit starts a new one.

```{.basic .run}
OPEN "ages" FOR OUTPUT AS #1
WRITE #1, "Lovelace, Ada", 36
PRINT #1, "Hopper"; ","; 85
CLOSE #1
OPEN "ages" FOR INPUT AS #1
DO UNTIL EOF(1)
  INPUT #1, n$, a: PRINT a; n$
LOOP
CLOSE #1
OPEN "ages" FOR APPEND AS #1: PRINT #1, "the end": CLOSE
OPEN "ages" FOR INPUT AS #1
WHILE NOT EOF(1): LINE INPUT #1, l$: PRINT l$: WEND
```

```{.output}
 36 Lovelace, Ada
 85 Hopper
"Lovelace, Ada",36
Hopper, 85
the end
```

A line ends in the character 13, as everywhere in NitrOS-9. When reading, 13, 10 and both together are the end of a
line, so a text from a PC can be read.

If a line of a file with a `WIDTH` begins with a string that is longer than that, it is cut into lines, where QBasic writes it
whole:

```{.basic .run .differs}
OPEN "narrow" FOR OUTPUT AS #1: WIDTH #1, 10
PRINT #1, "abcdefghijklmn": PRINT #1, "one two"; " three"
CLOSE : OPEN "narrow" FOR INPUT AS #1
WHILE NOT EOF(1): LINE INPUT #1, l$: PRINT l$: WEND
```

```{.output}
abcdefghij
klmn
one two
 three
```

## Records {#record-files}

`PUT` [`#`]*n*, [*record*] [, *variable*]
:   Writes the variable as this record of a `RANDOM` file, the first being 1, or from this byte on in a `BINARY` one. Without a number, it is the next one.
    A string in a `RANDOM` file has its length before it, in 2 bytes, unless it is a `STRING *` *n*.

`GET` [`#`]*n*, [*record*] [, *variable*]
:   Reads it. What is past the end of the file is 0, and `EOF` is true then. In a `BINARY` file a string takes as many bytes as it is long.

`SEEK` [`#`]*n*, *record*
:   This record, or byte, is the next.

`SEEK`(*n*), `LOC`(*n*)
:   The next record or byte, and the last one. In a text file `LOC` is the number of the last block of 128 bytes.

`LOF`(*n*)
:   The length of the file in bytes.

```{.basic .run}
TYPE person
  who AS STRING * 8
  born AS INTEGER
END TYPE
DIM p AS person
OPEN "people" FOR RANDOM AS #1 LEN = LEN(p)
p.who = "Ada": p.born = 1815: PUT #1, 1, p
p.who = "Grace": p.born = 1906: PUT #1, 2, p
GET #1, 1, p: PRINT p.who; p.born; LOC(1); SEEK(1); LOF(1)
GET #1, 7, p: PRINT EOF(1); p.born
```

```{.output}
Ada      1815  1  2  20
-1  0
```

INTEGERs and LONGs in a file have their high byte first, and SINGLEs and DOUBLEs too. So a file with records from a PC must be
converted.

`LOCK` [`#`]*n* ..., `UNLOCK` [`#`]*n* ...
:   Only look whether the file is open. NitrOS-9 locks what a program has read for changing by itself.

## FIELD {#field}

`FIELD` [`#`]*n*, *length* `AS` *variable* [, ...]
:   The old way: the string variables become parts of the file's record. `GET` and `PUT` without a variable
    read and write it, and `LSET` and `RSET` fill the parts. Numbers go through `MKI$` and its like (section 8.4).

```{.basic .run}
OPEN "R", #1, "old", 10
FIELD #1, 8 AS n$, 2 AS y$
LSET n$ = "Ada": LSET y$ = MKI$(1815): PUT #1, 1
LSET n$ = "?": GET #1, 1: PRINT n$; CVI(y$)
```

```{.output}
Ada      1815
```

A usual assignment, `n$ = "Ada"`, takes the variable out of the record.

## Files as a whole {#disk}

`KILL` *name*
:   Deletes a file. `*` and `?` in the name stand for any characters and any one.

`NAME` *old* `AS` *new*
:   Gives a file another name. It can go into another directory of the same disk.

`FILES` [*name*]
:   Lists the files of the data directory, or those that fit the name, or that directory.

`MKDIR` *name*, `RMDIR` *name*, `CHDIR` *name*
:   Make a directory, delete an empty one, and make one the data directory for the rest of the program.

```{.basic .run .noqb}
MKDIR "box": OPEN "box/one" FOR OUTPUT AS #1: CLOSE
NAME "box/one" AS "box/two"
ON ERROR GOTO no
OPEN "box/one" FOR INPUT AS #1
PRINT "still there"
no: PRINT ERR: KILL "box/*"
```

```{.output}
 53
```

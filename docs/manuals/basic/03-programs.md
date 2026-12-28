# The text of a program {#programs}

## Lines and statements {#lines}

A line has any number of statements, with a colon between two of them. It has up to
255 characters. Capitals and small letters are the same, but in strings.

```{.basic .run}
A = 5: PRINT a: PRINT A + 1
print "Capitals"; : Print " or not"
```

```{.output}
 5
 6
Capitals or not
```

A line that ends in `_` goes on in the next one. The `_` may not touch a name or a number, and does
nothing in a string, a remark or `DATA`. All the lines together may have
255 characters.

```{.basic .run}
PRINT "This is "; _
  "one line."
```

```{.output}
This is one line.
```

## Remarks {#remarks}

`REM` *remark*, `'` *remark*
:   The rest of the line is for people. `REM` is a statement, so it needs a colon before
    it; `'` does not.

```{.basic .run}
REM It says hello
PRINT "hello"  ' to everybody
PRINT "it's not one in a string"
```

```{.output}
hello
it's not one in a string
```

## Labels and numbers of lines {#labels}

A line may begin with a number, or with a name and a colon, or both. That is where
`GOTO`, `GOSUB`, `RESTORE`, `RESUME` and `ON` can go to. No others are needed: numbers need not
be in order, and mean nothing to the order of lines, but in `basic`, which sorts by them.

```{.basic .run}
GOTO second
10 PRINT "ten": END
second: PRINT "second"
GOTO 10
```

```{.output}
second
ten
```

Labels belong to the main program, or to the `SUB` or `FUNCTION` in which they are. No two in
a program may be the same.

## Names {#names}

A name has up to 40 letters, digits and points, and begins with a letter. It may have a character at the
end which says what type it is:

| Ends in | Type | |
|---|------|--------------------------|
| `%` | INTEGER | whole numbers of 16 bits |
| `&` | LONG | whole numbers of 32 bits |
| `!` or nothing | SINGLE | about 7 digits |
| `#` | DOUBLE | about 16 digits |
| `$` | STRING | text |

Names with different types are different variables, and so are a variable and an array:

```{.basic .run}
A = 1: A% = 2: A$ = "three"
DIM A(5): A(1) = 4
PRINT A; A!; A%; A$; A(1)
```

```{.output}
 1  1  2 three 4
```

A name that begins with `FN` is a function of `DEF FN` (section 7.5). `FN A` is the same as `FNA`.

`DEFINT` *letters*, `DEFLNG` *letters*, `DEFSNG` *letters*, `DEFDBL` *letters*, `DEFSTR` *letters*
:   Names that begin with one of the letters, and have no character at the end, are of this type from
    here on in the text: `DEFINT A-Z`, or `DEFSTR S, X-Z`.

```{.basic .run}
DEFINT A-C
DEFSTR S
A = 2.6: S = "text": D = 2.6
PRINT A; S; D
```

```{.output}
 3 text 2.6
```

With `DEFINT A-Z` a program is smaller and faster.

## Words that cannot be names {#reserved}

The words of all statements and functions in this manual are reserved. So are those that
QBasic has and this BASIC has not:

`ACCESS`, `ALIAS`, `ANY`, `APPEND`, `BASE`,
`BINARY`, `BLOAD`, `BSAVE`, `BYVAL`, `CALLS`, `CDECL`, `CHAIN`, `CLEAR`, `COM`, `COMMAND$`, `COMMON`,
`CSRLIN`, `CVDMBF`, `CVSMBF`, `ENVIRON`, `ENVIRON$`, `ERDEV`, `ERDEV$`, `FRE`, `INP`, `IOCTL`,
`IOCTL$`, `KEY`, `LIST`, `LOCAL`, `LPOS`, `MKDMBF$`, `MKSMBF$`, `OFF`, `OUT`, `OUTPUT`, `PCOPY`,
`PEEK`, `PEN`, `POKE`, `POS`, `RANDOM`, `RUN`, `SADD`, `SEG`, `SETMEM`, `SHELL`, `SIGNAL`, `STICK`,
`STRIG`, `TROFF`, `TRON`, `UEVENT`, `VARPTR`, `VARPTR$`, `VARSEG`, `WAIT`.

(`CLEAR`, `LIST` and `RUN` are commands of `basic`, but no statements.)

```{.basic .run .differs}
PRINT PEEK(100)
```

```{.output}
bc: line 1: reserved word, or not supported yet
bc: 1 error(s)
```

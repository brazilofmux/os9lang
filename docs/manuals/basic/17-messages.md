# The compiler's messages {#messages}

Each comes with the number of the line in the file, or the line's own number in `basic`.

| Message | Means |
|-----------|----------------------|
| line longer than 255 characters | with the lines that `_` adds |
| name too long | more than 40 characters |
| number too large | |
| not supported yet | part of a statement that QBasic has, and this BASIC has not |
| reserved word, or not supported yet | the name of something that is not here, such as `PEEK` (section 3.5) |
| syntax error | nothing that fits here |
| ... expected | this must stand here |
| "=" expected | often a misspelt statement: it looks like a variable |
| type mismatch | a string where a number belongs, or the other way round |
| too many names | more than 700 in the program |
| statements nested too deeply | more than 24 |
| duplicate label, label not defined | a label in another procedure is not seen |
| duplicate definition | a name is used twice, also for a variable and a `SUB` |
| ... without ... | the other end of the statement is missing |
| END IF, ELSE or ELSEIF without IF | |
| END or EXIT without SUB, FUNCTION or DEF | |
| EXIT not within a loop of that kind | |
| a constant cannot be given a value | |
| overflow | in a calculation with constants |
| wrong number of indexes | also for more than 8 |
| array too large | more than its indexes or the memory can reach |
| function not defined, array not defined | a `DEF FN` or `DIM` must stand further up |
| parameter type mismatch | a variable as an argument must have the parameter's type |
| wrong number of arguments | |
| SUB not defined, type not defined, element not defined | |
| SUB, FUNCTION or DEF within another, or within a statement | |
| RESUME is for the main program | |

`basic` has three of its own:

| Message | Means |
|-----------|----------------------|
| only in a line with a number | section 2.2 |
| line too complex | write it in two lines |
| out of memory | |

If the compiler finds no mistake, the assembler `bcasm` can still say:

| Message | Means |
|-----------|----------------------|
| number too large | a constant that its type cannot hold, such as `1E39` |
| the main program, or a routine, is too large | cut it into `SUB`s |
| too many lines in a routine, too many lines and jumps in a routine | the same |
| the variables need too much memory | |
| too much DATA, too many pages | |
| another version of bc wrote this | `bc1` and `bcasm` are not from the same disk |

```{.basic .run .hidden .differs}
PRINT 1E39
```

```{.output .hidden}
pasm: line 5: number too large: 1E39
```

```{.basic .run .hidden}
DIM a(1, 1, 1, 1, 1, 1, 1, 1): a(1, 1, 1, 1, 1, 1, 1, 1) = 5
PRINT a(1, 1, 1, 1, 1, 1, 1, 1)
```

```{.output .hidden}
 5
```

```{.basic .run .hidden .differs}
DIM a(1, 1, 1, 1, 1, 1, 1, 1, 1)
```

```{.output .hidden}
bc: line 1: wrong number of indexes
bc: 1 error(s)
```

```{.basic .run .hidden}
aNameWithFortyCharactersInItAndNotMoreXY = 5
PRINT aNameWithFortyCharactersInItAndNotMoreXY
```

```{.output .hidden}
 5
```

```{.basic .run .hidden}
aNameWithFortyCharactersInItAndNotMoreXYZ = 5
```

```{.output .hidden}
bc: line 1: name too long
bc: 1 error(s)
```

```{.basic .run .hidden .noqb}
PRINT f%(130)
PRINT f%(1000)
FUNCTION f% (k%)
  IF k% > 1 THEN f% = f%(k% - 1) + 1 ELSE f% = 1
END FUNCTION
```

```{.output .hidden}
 130
Error in line 3: Out of stack space
```

```{.basic .run .hidden}
x$ = STRING$(22000, "a"): PRINT LEN(x$)
PRINT STRING$(32768, "a")
```

```{.output .hidden}
 22000
Error in line 2: Overflow
```

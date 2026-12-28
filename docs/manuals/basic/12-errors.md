# Errors {#errors}

An error that nothing handles ends the program with a message and the line.

`ON` `ERROR` `GOTO` *label*
:   From now on an error goes to this line of the main program: the handler. `ON ERROR GOTO 0` ends that; in the handler it is as if there were none, so
    the program ends with the error's message.

`RESUME` [`0`], `RESUME` `NEXT`, `RESUME` *label*
:   Ends the handler. The program goes on with the statement that failed, with the one after it, or at the label. Until
    then another error ends the program.

`ERR`
:   The number of the error.

`ERL`
:   The number at the start of the line that failed, or of the last line before it that has one; 0 if there is none.

`ERROR` *n*
:   Makes this error happen, from 1 to 255.

```{.basic .run}
ON ERROR GOTO handler
10 x = 5 / y
20 PRINT x
ERROR 200
PRINT "the end": END
handler:
  PRINT "error"; ERR; "at"; ERL
  IF ERR = 11 THEN y = 2: RESUME
  RESUME NEXT
```

```{.output}
error 11 at 10
 2.5
error 200 at 20
the end
```

`RESUME` without an error is error 20.

If the error was in a `SUB` or `FUNCTION`, `RESUME` and `RESUME NEXT` go back into it; `RESUME` *label* leaves it. `RESUME`
must be in the main program, not in a procedure.

## All errors {#error-list}

| No. | Message | For example |
|---|--------------|--------------------|
| 2 | Syntax error | `READ` found no number |
| 3 | RETURN without GOSUB | |
| 4 | Out of DATA | |
| 5 | Illegal function call | `SQR(-1)`, `MID$(a$, 0)`, `LOCATE 30` |
| 6 | Overflow | `32767 + 1` |
| 7 | Out of memory | arrays; `PAINT` |
| 9 | Subscript out of range | |
| 10 | Duplicate definition | `DIM` of an array that is there |
| 11 | Division by zero | also `MOD` and `\` |
| 14 | Out of string space | |
| 16 | String formula too complex | more than 24 parts of strings wait in one expression |
| 19 | No RESUME | the program's end in the handler, only in QBasic |
| 20 | RESUME without error | |
| 24, 25 | Device timeout, Device fault | |
| 28 | Out of stack space | too deep in calls |
| 50 | FIELD overflow | |
| 52 | Bad file name or number | the file is not open |
| 53 | File not found | |
| 54 | Bad file mode | reading from an `OUTPUT` file |
| 55 | File already open | the number is in use |
| 56 | FIELD statement active | |
| 57 | Device I/O error | |
| 58 | File already exists | `NAME`, `MKDIR` |
| 59 | Bad record length | |
| 61 | Disk full | |
| 62 | Input past end of file | |
| 63 | Bad record number | |
| 64 | Bad file name | |
| 67 | Too many files | |
| 68 | Device unavailable | |
| 70 | Permission denied | |
| 71 | Disk not ready | |
| 74 | Rename across disks | |
| 75, 76 | Path/File access error, Path not found | |

Any other number, as from `ERROR 200`, is `Unprintable error`. Error 28 can be handled here, but not in QBasic.

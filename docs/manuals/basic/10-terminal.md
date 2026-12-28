# The terminal {#terminal}

## PRINT {#print}

`PRINT` [*item* [`;` | `,`] ...], `?` ...
:   Writes strings and numbers. A number has a blank, or `-`, before it and a blank behind it. After `;` the next item follows
    directly, after `,` in the next column of 14. The line ends, unless the last thing is a `;` or
    `,`.

`TAB`(*n*), `SPC`(*n*)
:   Only in `PRINT`: go to column *n*, in the next line if that is passed already; and write *n* blanks.

```{.basic .run}
PRINT "a", "b"; "c"; 1; -2
PRINT "x"; TAB(10); "ten"; SPC(3); "y"
PRINT "one ";
PRINT "line"
PRINT 1.5; .5; 1E+10; 123456789; 1 / 3; 1D+20; 1E-10
```

```{.output}
a             bc 1 -2
x        ten   y
one line
 1.5  .5  1E+10  123456789  .3333333  1D+20  1E-10
```

A SINGLE is written with up to 7 digits, a DOUBLE with up to 16. An exponent comes if the digits would not
do. An item that does not fit in the 80 columns starts in the next line.

`LPRINT` ...
:   The same to the printer, `/p`.

`WRITE` [*item* , ...]
:   Writes the items with commas between them, strings in quotation marks and numbers without
    blanks, as `INPUT #` can read them.

`CLS` [*n*]
:   Clears the screen, and the cursor goes to its first place. *n*, from 0 to 2, matters for pictures
    (section 13.1).

```{.basic .run}
WRITE 5, "a b", -2.5
```

```{.output}
5,"a b",-2.5
```

## PRINT USING {#using-format}

`PRINT` `USING` *format*; *item* [; ...]
:   Writes the items as the format says. If there are more items than fields the format is used again.

| In the format | |
|-----|------------------------------------|
| `#` | a digit. Blanks at the left; if there are no digits behind the point left, the number is rounded |
| `.` | the decimal point |
| `,` | before the point: a comma after each three digits |
| `+` | the sign, `+` or `-`, at the front or the end |
| `-` | at the end: a `-` there if it is negative |
| `**` | stars for the blanks at the left. Two places more |
| `$$` | a `$` right before the number |
| `**$` | both |
| `^^^^` | an exponent, `E+00`; `^^^^^` for `E+000` |
| `!` | a string's first character |
| `\  \` | as many characters of a string as this is wide |
| `&` | all of the string |
| `_` | the next character is written as it is |

Any other character is written as it stands. A number that is too large for its field has a `%` before it.

```{.basic .run}
PRINT USING "###.## "; 3.14159; 2; -5.555
PRINT USING "$$#,###.##"; 1234.5
PRINT USING "**##.## +## ##-"; 5; 6; -7
PRINT USING "#.##^^^^ ##"; 1234; 1234
PRINT USING "! & \  \| No_. _#"; "abc"; "def"; "ghijkl"
```

```{.output}
  3.14   2.00  -5.55
 $1,234.50
***5.00  +6  7-
0.12E+04 %1234
a def ghij| No. #
```

A format without a field is error 5.

## INPUT {#input}

`INPUT` [`;`] ["*question*" `;` | `,`] *variable* [, ...]
:   Asks for values, with commas between them. After a question with `;`, or without one, it writes `? `; after a question with `,` it does
    not. A string that has a comma in it needs quotation marks. If the answer has too few or too many values, or no number where one
    belongs, it says `Redo from start` and asks again.

`LINE` `INPUT` [`;`] ["*question*" `;`] *variable*
:   Reads a whole line into a string, commas and all.

```{.basic .run input="Ada, 36;x;7;to be, or not"}
INPUT "Name, age"; n$, a
PRINT n$; a
INPUT "A number: ", b
PRINT b
LINE INPUT "Line: "; l$: PRINT l$
```

```{.output}
Name, age? Ada, 36
Ada 36
A number: x

Redo from start
A number: 7
 7
Line: to be, or not
to be, or not
```

A number that is too large for its variable is error 6 here, where QBasic asks again. If the input is a file and has no
more lines, that is error 62. `;` after `INPUT` should keep the cursor in the line; NitrOS-9 has gone to the next one by then.

`INKEY$`
:   The key that was hit, or an empty string if none was. It does not wait, and does not show the key.

`INPUT$`(*n*)
:   Waits for *n* keys, and shows none.

| Key | Code |
|---|---|
| Enter | 13 |
| left arrow | 8 |
| right arrow | 9 |
| down arrow | 10 |
| up arrow | 12 |

On a PC the arrows and the function keys are two characters, of which the first has the code 0.

```{.basic}
PRINT "Hit a key"
DO: k$ = INKEY$: LOOP WHILE k$ = ""
PRINT "Its code is"; ASC(k$)
```

## The place on the screen {#locate}

`LOCATE` [*row*] [, *column*]
:   The next `PRINT` writes there. Rows are 1 to 25, columns 1 to 80; others are error 5. Without a row it stays in this one, and
    without a column it goes to the first.

`COLOR` [*text*] [, *ground*]
:   The colours of what is written from now on, in the text's window. The numbers are QBasic's 0 to 15; it takes the nearest of
    NitrOS-9's eight. For pictures see section 13.2.

`WIDTH` is only for files here (section 11.2): the window's size is NitrOS-9's.

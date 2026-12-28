# Screens {#screens}

A program can put text at any place of the window, and let the user fill in fields. Rows and columns are counted from 0: with 24 lines of 80 characters the last place is 23, 79.
If the output is not a window, `GET`, `READ` and menus do nothing.

## Showing something at a place {#say}

`@` *row*`,` *column* `SAY` *expression* [ `PICTURE` *text* ] [ `FUNCTION` *text* ]
:   shows the value there. Pictures are in section 11.3.

`@` *row*`,` *column*
:   makes the rest of the line empty, from there on.

`@` *row*`,` *column* `CLEAR` [ `TO` *row*`,` *column* ]
:   makes a rectangle empty, down to the last line and column if `TO` is not there.

`@` *row*`,` *column* `TO` *row*`,` *column* [ `DOUBLE` ] / `@` *row*`,` *column*`,` *row*`,` *column* `BOX` *text*
:   draws a frame of `-` and `|`, with `DOUBLE` of `=` and `|`; or a line if both rows or both columns are the same. The second form is Clipper's; its text only says whether the frame is a double one.

`CLEAR` [ `SCREEN` ]
:   makes the window empty, and forgets the fields that wait for `READ`.

```{.xbase .run .screen}
clear
@ 1, 4 to 5, 30 double
@ 2, 6 say "Members of the club"
use members
@ 4, 6 say name
@ 4, 20 say dues picture "$$9.99"
@ 7, 0
```

```{.output}

    +=========================+
    | Members of the club     |
    |                         |
    | Ada           $25.00    |
    +=========================+
```

After `SET DEVICE TO PRINT`, `@ ... SAY` writes on paper (section 14.1).

## Fields to fill in {#get}

`@` *row*`,` *column* [ `SAY` ... ] `GET` *name* [ *clauses* ]
:   shows a variable, an element of an array, or a field of a table, as a field. With `SAY` it is one place behind that. The variable must be there: its length is that of the field.

`READ` [ `SAVE` ]
:   lets the user fill in all fields that were shown since the last `READ`. With `SAVE` they wait again for the next one.

`CLEAR GETS`
:   forgets them.

`PICTURE` *text* / `FUNCTION` *text*
:   what may be typed, and how it looks (section 11.3).

`RANGE` *low*`,` *high*
:   for numbers and dates; one of them may be left out.

`VALID` *condition*
:   the field is only left when it is true.

`WHEN` *condition*
:   if it is false, the field is passed over.

`MESSAGE` *text* / `ERROR` *text*
:   what is shown if `VALID` was false.

If a field has the same name as a variable, the field is meant; `M->`*name* is the variable.

```{.xbase .run .screen keys="ada<enter>7<enter> 42"}
who = space(10)
number = 0
clear
@ 2, 2 say "Name  " get who picture "@!"
@ 4, 2 say "Number" get number picture "99" range 10, 50
read
@ 8, 2 say trim(who) + str(number, 3)
```

```{.output}


  Name   ADA

  Number 42



  ADA 42
```

The condition of `VALID` often looks into a table, and may be a function of the program:

```{.xbase .run .screen keys="Bob<enter> Hedy<enter>"}
use members index members
clear
who = space(8)
@ 2, 2 say "Member" get who valid known() error "No such member"
read
@ 4, 2 say "Lives in " + city

function known
seek who
return found()
```

```{.output}


  Member Hedy

  Lives in Vienna
```

It is asked when something was typed. A message stays until the space bar is pressed.

## Pictures {#pictures}

A picture says how a value looks. It has **functions**, a `@` and letters, or a **template** with a sign for each place, or both with a blank between them: `"@Z 999.99"`. `FUNCTION "Z"` is the same as `"@Z"`.

| Template | place for |
|---|------------------------------------|
| `9` | a digit; in a number also a sign |
| `#` | a digit, a blank or a sign |
| `!` | any character; letters become capitals |
| `A` | a letter |
| `N` | a letter or a digit |
| `X` | any character |
| `L` | `T` or `F`, also `Y` or `N` when it is typed |
| `Y` | `Y` or `N` |
| `$` `*` | a digit; in front of the number the sign itself is shown |
| `.` | the point |
| `,` | is shown if there is a digit in front of it |

All other signs are shown as they are.

| Function | |
|---|------------------------------------|
| `!` | capitals |
| `A` | only letters may be typed |
| `B` | a number at the left |
| `C`, `X` | ` CR` behind a number above 0, ` DB` behind one below it |
| `(` `)` | a number below 0 in brackets; with `)` right at its digits |
| `D` | a date as `SET DATE` says; nothing else |
| `E` | a number with `,` and `.` exchanged; a date with the day first |
| `K` | the first letter that is typed makes the field empty |
| `R` | the other signs of the template do not belong to the text |
| `S`*n* | only *n* places are shown; the text moves in them |
| `Z` | 0 is blanks |

```{.xbase .run as="clipper"}
n = 1234.5
? transform(n, "99,999.99"), transform(n, "9,999"), transform(n, "999")
? transform(n, "$$$,$$9.99"), transform(n, "***,**9.99")
? transform(-n, "@( 99,999.99"), transform(-n, "@) 99,999.99")
? transform(n, "@CX 9,999"), transform(-n, "@CX 9,999")
? transform("5551234", "@R 999-9999"), transform("ada", "!XX")
? transform(.t., "Y"), transform(n, "@B") + "/"
```

```{.output}
 1,234.50 1,235 ***
$$1,234.50 **1,234.50
(1,234.50) (1,234.50)
1,235 CR 1,235 DB
555-1234 Ada
Y 1234.5      /
```

If a number does not fit it is stars. The places are for the sign, too, but not with `X`. dBASE III PLUS cuts decimals off where `9` has no place for them; here, as in Clipper, the number is rounded. In a `SAY` a picture works the same as in `TRANSFORM()`.

## Keys in a field {#field-keys}

What is typed goes over what is there. The keys of the CoCo:

| Key | in a field |
|-----------|--------------------------------|
| arrows left, right | a letter back, on; at the ends into the next field |
| `CTRL` and arrows left, right | a word back, on |
| arrows up, down | the field before, the next one |
| `ENTER` | the next field; in a number what is behind the cursor goes away |
| `SHIFT` and left arrow | takes away the letter before |
| `CTRL-G` | takes away the letter at the cursor |
| `CTRL-T` | takes away the word |
| `SHIFT` and right arrow | takes away the rest of the field |
| `CTRL-V` | letters are put in between, or no longer |
| `SHIFT` and arrows up, down; `CTRL-W` | end `READ`; all is kept |
| `BREAK` | ends `READ`; the field that it is in stays as it was |

When a field is full, the next one follows at once; `SET CONFIRM ON` waits for `ENTER`. In a number the point goes to its decimals. The last field ends `READ`.

## Menus {#menus}

`@` *row*`,` *column* `PROMPT` *text* [ `MESSAGE` *text* ]
:   puts one choice of a menu on the window.

`MENU TO` *name*
:   lets the user choose. The variable gets the number of the choice, or 0 after `BREAK`. If it has a number before, the menu begins with that one.

`SET MESSAGE TO` *row*
:   the line for the message of the choice where the cursor is. 0, as at the start: none is shown.

`SET WRAP ON`
:   goes from the last one to the first one, and back.

The arrows move, `ENTER` chooses; a letter chooses the first one that begins with it.

```{.xbase .run .screen keys="<down><down><enter>"}
clear
set message to 10
@ 2, 5 prompt "New member" message "Makes a record"
@ 3, 5 prompt "List      " message "Shows all"
@ 4, 5 prompt "Quit      " message "Ends the program"
menu to choice
@ 6, 5 say "You took" + str(choice, 2)
```

```{.output}


     New member
     List
     Quit

     You took 3



Ends the program
```

## Forms in a file {#format}

`SET FORMAT TO` *file*
:   takes a file `.fmt` with `@` commands. It is what `READ`, `APPEND`, `EDIT` and `INSERT` show from now on, in place of their own. `READ` between the commands begins another page. Without a name, or with `CLOSE FORMAT`, it ends.

The file runs like a program, each time that the form is shown.

```{.xbase file="member.fmt"}
@ 2, 5 say "Name" get name
@ 3, 5 say "City" get city picture "@!"
@ 5, 5 say "Dues" get dues picture "999.99" range 0, 100
```

```{.xbase .run .screen also="member.fmt" keys="<down>paris   <pgdn><break>"}
use members
set format to member
edit 3
set format to
clear
go 3
@ 2, 0 say trim(name) + " lives in " + city
```

```{.output}


Konrad lives in PARIS
```

## The look {#colour}

`SET COLOR TO` / `SET COLOUR TO` [ *letters* `/` *background* [ `,` *letters* `/` *background* ] ]
:   the colours, first of all text, then of fields.  Without colours the window has its own again, and fields are shown the other way round.
    `W` is white, `B` blue, `N` black, `G` green, `R` red, `GR` yellow, `RB` magenta, `BG` cyan; `+` and `*` behind them, which a PC has, are passed over. The real colours are those of the window's palette.

`SET INTENSITY OFF`
:   fields look like other text.

`SET DELIMITERS ON` / `SET DELIMITERS TO` *text*
:   fields have `:` on both sides, or these two characters.

`SET CONFIRM ON`
:   a full field waits for `ENTER`.

`SET BELL OFF`
:   no beep.

`SET SCOREBOARD OFF`
:   no messages in the first line. Then a wrong value only beeps.

`SET STATUS ON`
:   a line at the bottom of `EDIT` and `APPEND` with the table and the record.

`SET CURSOR OFF`
:   the cursor is not shown.

## Functions for the screen {#screen-functions}

`ROW()`, `COL()`
:   where the cursor is.

`MAXROW()`, `MAXCOL()`
:   the last row and column of the window: 23 and 79.

`INKEY(` [ *seconds* ] `)`
:   the number of the next key; 0 if none was pressed. It waits so many seconds, or, with 0, as long as it takes. Without a number it does not wait.

`LASTKEY()`
:   the number of the key that was read last.

`NEXTKEY()`
:   the next one of those of `KEYBOARD`, that stays there; 0 if there is none.

`READKEY()`
:   how `READ`, `EDIT` or `BROWSE` ended: a number, and 256 more if something was changed.

`UPDATED()`
:   was something changed by it?

`READVAR()`
:   the name of the field that is being edited, for `VALID` and `WHEN`.

`ISCOLOR()`
:   is always true.

`KEYBOARD` *text*
:   up to 64 characters that are taken as if they were typed. What was there before is forgotten.

`CLEAR TYPEAHEAD`
:   forgets what `KEYBOARD` has given.

| Key | `INKEY()` | `READKEY()` |
|---------------|------:|------:|
| letters | their code | |
| left arrow | 19 | 0 |
| right arrow | 4 | 1 |
| `CTRL` and left arrow | 1 | 2 |
| `CTRL` and right arrow | 6 | 3 |
| up arrow | 5 | 4 |
| down arrow | 24 | 5 |
| `SHIFT` and up arrow | 18 | 6 |
| `SHIFT` and down arrow | 3 | 7 |
| `BREAK` | 27 | 12 |
| `CTRL-W` | 23 | 270 |
| `ENTER`, a full field | 13 | 15 |
| `CTRL-O` | 29 | 33 |
| `F1` | 28 | 36 |
| `SHIFT` and left arrow | 8 | |
| `SHIFT` and right arrow | 25 | |

`CTRL-W` always counts as a change.

```{.xbase .run .screen keys="x<up><enter>"}
clear
? inkey(0), inkey(0), lastkey()
who = "Ada  "
keyboard "Bob"
@ 5, 0 get who
read
? who, readkey(), updated(), row(), maxrow(), maxcol()
```

```{.output}
       120          5          5



Bob

















Bob   271 .T.         22         23         79
```

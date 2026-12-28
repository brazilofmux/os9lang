# Screens {#screens}

The standard of 1985 has nothing about screens. What is here is what Microsoft's and Micro Focus's compilers had, and largely the standard since 2002.

## SCREEN SECTION {#screen-section}

The section comes last in the `DATA DIVISION`. Each `01` is a screen: a form with texts, and with fields that show items or let one change them.

*level* [*name*] [*clauses*] `.`
:   A text, a field, or a group of what follows with higher levels. What a group says of colours and so on counts for all in it.

What there is, and where it comes from or goes:

`VALUE` [`IS`] *literal*
:   This text.

`PIC` *picture* `FROM` *item or literal*
:   Shows the item.

`PIC` *picture* `TO` *item*
:   A field to fill in, empty at first. It goes to the item.

`PIC` *picture* `USING` *item*
:   Both: shows the item, and changes it.

`PIC` *picture* `FROM` *item* `TO` *item*
:   Shows one and changes the other.

Where it is:

`LINE` [`NUMBER`] [`IS`] [`PLUS`] *n*
:   The line, from 1 to 24. With `PLUS` or `+` so many below the one before.

`COLUMN` / `COL` [`NUMBER`] [`IS`] [`PLUS`] *n*
:   The column, from 1 on. With `PLUS` so many behind the end of the one before. Without `COLUMN` in a new line it is 1, and in the same line the one right behind the last. `POSITION` is the same word.

*n* can also be an item.

```{.cobol .run .screen keys="Ada<down>36<enter>" .noqb}
01 NAME PIC X(10).
01 AGE PIC 99.
SCREEN SECTION.
01 FORM.
   05 BLANK SCREEN.
   05 LINE 2 COLUMN 5 VALUE "Name:".
   05 COLUMN 12 PIC X(10) USING NAME.
   05 LINE 3 COLUMN 5 VALUE "Age:".
   05 COLUMN 12 PIC Z9 USING AGE.
PROCEDURE DIVISION.
    DISPLAY FORM.
    ACCEPT FORM.
    DISPLAY NAME " is " AGE " years old." LINE 5 COLUMN 5.
```

```{.output}

    Name:  Ada
    Age:   36

    Ada        is 36 years old.
```

## How it looks {#attributes}

`BLANK SCREEN`, `BLANK LINE`
:   Clears the whole window first, or the line.

`ERASE` `EOL` / `EOS`
:   Clears from there to the end of the line, or of the screen. Also `ERASE END OF LINE`, `ERASE TO END OF SCREEN`.

`HIGHLIGHT` / `HIGH`
:   Brighter: a window has nothing like that, so it is yellow, or blue if the back is a light colour.

`REVERSE-VIDEO` / `REVERSE`, `UNDERLINE`, `BLINK`
:   Dark on light, underlined, blinking.

`FOREGROUND-COLOR` / `FOREGROUND-COLOUR` [`IS`] *n*, `BACKGROUND-COLOR` / `BACKGROUND-COLOUR` [`IS`] *n*
:   The colour of the letters and behind them: 0 black, 1 blue, 2 green, 3 cyan, 4 red, 5 magenta, 6 brown or yellow, 7 white.

`BELL` / `BEEP`
:   Makes a sound.

`BLANK` [`WHEN`] `ZERO`, `JUSTIFIED` [`RIGHT`], `SIGN` ..., `OCCURS` *n* [`TIMES`]
:   As in section 5.8 and chapter 12. With `OCCURS` there are *n* fields, for the elements of a table that is named without a subscript.

`LOWLIGHT` / `LOW`, `PROMPT`
:   Are allowed, and do nothing.

```{.cobol .run .screen .look .noqb}
SCREEN SECTION.
01 SIGNS.
   05 BLANK SCREEN.
   05 LINE 1 COLUMN 1 VALUE "Plain".
   05 LINE 2 COLUMN 1 VALUE "Under" UNDERLINE.
   05 LINE 3 COLUMN 1 VALUE "Turned" REVERSE-VIDEO.
   05 LINE 4 COLUMN 1 VALUE "Red" FOREGROUND-COLOR 4.
PROCEDURE DIVISION.
    DISPLAY SIGNS.
```

```{.output}
Plain
Under
Turned
Red
  -- line 2, 1 to 5: under
  -- line 3, 1 to 6: reverse
  -- line 4, 1 to 3: front4
cursor 24 1, bell 0
```

## How it is filled in {#filling}

`AUTO` / `AUTO-SKIP`
:   When the field is full, goes on to the next one.

`SECURE` / `NO-ECHO`
:   What is typed is not shown.

`REQUIRED` / `EMPTY-CHECK`
:   The field must not be left empty.

`FULL` / `LENGTH-CHECK`
:   It must be left empty or full.

The keys:

| Key | |
|------------|---------------------------|
| down, up | the next field, the one before |
| left, right | in the field, and at its end on to the other |
| Enter | done, from any field |
| F1, F2, ALT with a digit | done; the program can see which key |
| shift-up, shift-down | done, too |
| BREAK | done, and all items stay as they were |
| shift-left | takes the last character back |
| shift-right | clears the rest of the field |
| CTRL-left, CTRL-right | the first field; the end of what is in this one, then the last field |

A number is typed as one writes it: `5` in `ZZ9.99` is 5.00. A field can be 80 characters wide.

## The statements {#screen-statements}

`DISPLAY` *screen* [`AT` *place*]
:   Shows it, or a group or field of it that has a name. With a place, line 1 and column 1 of the screen are there.

`ACCEPT` *screen* [`AT` *place*] [[`ON`] `EXCEPTION` / `ESCAPE` *statements*] [`NOT` [`ON`] `EXCEPTION` *statements*] [`END-ACCEPT`]
:   Lets one fill in its fields, and moves them to their items at the end. If it was never shown, all of it is shown first; else only the fields.

`DISPLAY` *item or literal* ... *place* [`WITH`] [*how*] ...
:   Shows it at a place, without a screen. `DISPLAY SPACE` *place* clears from there to the end of the screen.

`ACCEPT` *item* *place* [`WITH`] [*how*] [`ON EXCEPTION` ...] [`END-ACCEPT`]
:   One field there.

A place is `LINE` *n* [`COLUMN` *n*], or `AT` with a number of four digits, line and column: `AT 0510`; or of six, `AT 005010`. *how* is any of the words of the two sections before.

```{.cobol .run .screen keys="42<enter>" .noqb}
01 N PIC 99.
PROCEDURE DIVISION.
    DISPLAY SPACE. DISPLAY SPACES LINE 1 COLUMN 1.
    DISPLAY "How many?" AT 0203.
    ACCEPT N AT 0213 WITH REVERSE-VIDEO AUTO.
    ADD 1 TO N. DISPLAY "One more: " N LINE 4 COLUMN 3.
```

```{.output}

  How many? 42

  One more: 43
```

## Where they are not {#screen-limits}

`SCREEN SECTION` cannot be used together with `DECIMAL-POINT IS COMMA`. A field can have 12 groups around it. The window must have 80 columns, or 40; what is outside is not shown. A program that uses the screen should clear it first; when it ends, the cursor is on the last line.

## CRT STATUS and CURSOR {#crt-status}

These are in `SPECIAL-NAMES`:

`CRT STATUS` [`IS`] *item*
:   Four digits, `PIC 9(4)` or `X(4)`, that say how the last `ACCEPT` ended:

| | |
|-----------|---------------------|
| `0000` | with Enter, or `AUTO` in the last field |
| `1001`, `1002` | with F1, F2 |
| `1001` to `1010` | with ALT-1 to ALT-9, ALT-0 |
| `2001`, `2002` | with shift-up, shift-down |
| `2005` | with BREAK |
| `8000` | there was no field |

`CURSOR` [`IS`] *item*
:   Six digits, line and column: where the cursor is to be when an `ACCEPT` begins, and where it was at the end. 0 is the first field.

All but `0000` are an `EXCEPTION`.

```{.cobol .run .screen keys="x<f2>" .noqb}
SPECIAL-NAMES.
    CRT STATUS IS HOW.
WORKING-STORAGE SECTION.
01 HOW PIC 9(4).
01 A PIC X(3).
SCREEN SECTION.
01 S.
   05 BLANK SCREEN.
   05 LINE 1 COLUMN 1 PIC X(3) USING A.
PROCEDURE DIVISION.
    DISPLAY S.
    ACCEPT S
        ON EXCEPTION DISPLAY "a key: " HOW LINE 3 COLUMN 1
        NOT ON EXCEPTION DISPLAY "Enter" LINE 3 COLUMN 1
    END-ACCEPT.
```

```{.output}
x

a key: 1002
```

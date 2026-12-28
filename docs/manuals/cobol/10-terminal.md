# The terminal, line by line {#terminal}

This is for lines, one below the other, and for what the shell sends to a file or takes from one. Forms and places on the screen are in chapter 18.

## DISPLAY {#display}

`DISPLAY` *item or literal* ... [`UPON` *name*] [[`WITH`] `NO ADVANCING`] [`END-DISPLAY`]
:   Writes them one behind the other, and then goes to a new line, or not. *name* can be `CONSOLE`, `SYSOUT`, `SYSERR` or one from `SPECIAL-NAMES`; all are the standard output.

A number is written with all its digits, with a point if it has one, and if its picture has an `S` with `+` or `-` in front. The standard leaves that open; other compilers can write it differently. A literal is written as it stands.

```{.cobol .run}
01 N PIC S9(4)V99 VALUE -12.5.
01 M PIC 9(4) COMP VALUE 7.
PROCEDURE DIVISION.
    DISPLAY "N is " N ", M is " M ", and " 3.10.
    DISPLAY "one line, " WITH NO ADVANCING.
    DISPLAY "in two parts" UPON CONSOLE.
```

```{.output}
N is -0012.50, M is 0007, and 3.10
one line, in two parts
```

## ACCEPT {#accept}

`ACCEPT` *item* [`FROM` *name*] [`END-ACCEPT`]
:   Reads a line, and moves it to the item as `MOVE` moves a text. *name* can be `CONSOLE`, `SYSIN` or one from `SPECIAL-NAMES`.

What is longer than 255 characters is lost. If a whole number has more digits than the item, it is the first ones that count, not the last. If there is no more line, as at the end of a file that the shell reads, the item stays as it was.

```{.cobol .run input="Grace Hopper; -12.5; 123456" .differs}
01 T PIC X(5).
01 N PIC S9(3)V99.
01 M PIC 9(3).
PROCEDURE DIVISION.
    ACCEPT T ACCEPT N ACCEPT M.
    DISPLAY "[" T "] " N " " M.
    ACCEPT M. DISPLAY M.
```

```{.output}
[Grace] -012.50 123
123
```

## The date and the time {#date}

`ACCEPT` *item* `FROM DATE` [`YYYYMMDD`]
:   The date: `YYMMDD`, 6 digits, or 8 of them.

`ACCEPT` *item* `FROM DAY` [`YYYYDDD`]
:   The year and which day of it it is: `YYDDD`, or 7 digits.

`ACCEPT` *item* `FROM DAY-OF-WEEK`
:   1 for a Monday to 7 for a Sunday.

`ACCEPT` *item* `FROM TIME`
:   The time: `HHMMSShh`, 8 digits. The hundredths are always 00.

They are what NitrOS-9 has, which asks for them at the start if the computer has no clock.

```{.cobol .run}
01 TODAY.
   05 YY PIC 9(4).
   05 MM PIC 99.
   05 DD PIC 99.
01 D PIC 9.
PROCEDURE DIVISION.
    ACCEPT TODAY FROM DATE YYYYMMDD.
    ACCEPT D FROM DAY-OF-WEEK.
    IF YY > 1985 AND MM > 0 AND < 13 AND D > 0 DISPLAY "a date".
```

```{.output}
a date
```

The function `CURRENT-DATE` has both in one (section 13.4).

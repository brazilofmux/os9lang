# Paper and text files {#paper}

## The printer {#printer}

`SET PRINT ON`
:   what is written goes to the printer, too, until `SET PRINT OFF`. `@ ... SAY` does not.

... `TO PRINT`
:   behind `LIST`, `DISPLAY`, `TYPE`, `REPORT` or `LABEL`: only what this command writes.

`SET DEVICE TO PRINT` / `SET DEVICE TO SCREEN`
:   `@` *row*`,` *column* `SAY` goes to the printer instead of the window. Rows and columns are those of the page, and there may be more of them. A row above the last one begins a new page.

`EJECT`
:   begins a new page.

`SET MARGIN TO` *number*
:   so many blanks before each line on paper, 0 to 254.

`SET PRINTER TO` *name*
:   writes into this file from now on, with the ending `.prn`, or to another device, `/p1`. Without a name it is the printer again. Text is only sure to be in the file when it is closed so.

`PROW()`, `PCOL()`
:   the row and the column on paper.

The printer is `/p`. If NitrOS-9 has no such device, `Printer is not ready.` is the answer.

```{.xbase .run as="none"}
use members
set printer to bill
set device to print
@ 1, 0 say "Bill for " + trim(name)
@ 3, 4 say "Dues"
@ 3, 20 say dues picture "999.99"
? prow(), pcol()
set device to screen
set margin to 5
set print on
? "below"
set print off
set printer to
set console on
type bill.prn
```

```{.output}
    3    26
below

Bill for Ada

    Dues             25.00
     below
```

## What is written, into a file {#alternate}

`SET ALTERNATE TO` *file* [ `ADDITIVE` ]
:   opens a file `.txt`, for `SET ALTERNATE ON`. Without a name it is closed.

`SET ALTERNATE ON` / `OFF`
:   what is written, and at the prompt also what is typed, goes into that file, too, or no longer.

... `TO FILE` *file*
:   behind `LIST`, `DISPLAY`, `TYPE`, `REPORT` or `LABEL`: what this command writes. dBASE III PLUS has it only for some of them.

`SET CONSOLE OFF`
:   nothing is written on the window, only on paper and into files. `@ ... SAY` and messages of errors still are.

```{.xbase .run as="none"}
use members
set console off
list off name to file names
set alternate to more
set alternate on
? "one"
set alternate off
? "two"
close alternate
set console on
type names
type more
```

```{.output}

 name
 Ada
 Grace
 Konrad
 Charles
 Hedy


one
```

## Looking at a file {#type}

`TYPE` *file* [ `TO PRINT` ] [ `TO FILE` *file* ]
:   writes a text file on the window. Lines may end as on NitrOS-9, on a PC or on Unix. `.txt` is added if the name has no ending.

## Other programs {#run}

`RUN` *command* / `!` *command*
:   gives a line to NitrOS-9's shell: `RUN dir`. The rest of the line is not looked at, apart from `&`. Another program can read the open tables meanwhile, but not change them.
    It needs memory for itself: a second xBase has room only in a computer with more than 512K.

## Tables as text {#sdf}

`COPY TO` *file* [ `TYPE` ] `SDF` / `DELIMITED` [ `WITH` *character* / `WITH BLANK` ] ...
:   writes the records as text, one in a line, into *file*`.txt`. Scopes, `FIELDS`, `FOR` and `WHILE` are as for tables.

`APPEND FROM` *file* [ `TYPE` ] `SDF` / `DELIMITED` ... [ `FOR` ... ]
:   adds records from such a file.

`SDF`
:   each field has its width, without anything between them. A line is as long as a record.

`DELIMITED`
:   there are commas between the fields, texts are in `"` or another character, and blanks at the end are left out.

`DELIMITED WITH BLANK`
:   there is a blank between the fields and nothing around them.

A date is `19861226`, a logical value `T` or `F`. Memos are left out. What the file has no text for stays blank; a number that does not fit is stars.

```{.xbase .run as="none"}
use members
copy to plain sdf for paid
copy to comma delimited fields name, dues, since
go 3
copy to other next 1 delimited with '
type plain
type comma
type other
copy structure to newmem
use newmem
append from plain sdf for dues < 25
append from other delimited with '
list off
```

```{.output}
Ada     London  19851210 25.00T
Konrad  Berlin  19830622 12.50T

"Ada",25.00,19851210
"Grace",25.00,19841209
"Konrad",12.50,19830622
"Charles",40.00,19821226
"Hedy",12.50,19861109

'Konrad','Berlin',19830622,12.50,T

 NAME     CITY     SINCE      DUES PAID
 Konrad   Berlin   06/22/83  12.50 .T.
 Konrad   Berlin   06/22/83  12.50 .T.
```

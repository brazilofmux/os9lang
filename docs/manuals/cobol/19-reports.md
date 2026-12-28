# Reports {#reports}

`REPORT SECTION` describes what a list looks like: its headings, its lines, and the totals when something changes. The program then only says `GENERATE` for each line; pages, totals and headings come by themselves.

## A first one {#first-report}

```{.cobol .run .noqb}
FILE-CONTROL.
    SELECT LISTING ASSIGN TO DISPLAY LINE SEQUENTIAL.
FILE SECTION.
FD  LISTING REPORT IS SALES.
WORKING-STORAGE SECTION.
01 DATA-LINES.
   05 FILLER PIC X(12) VALUE "NorthAda 012".
   05 FILLER PIC X(12) VALUE "NorthAlan005".
   05 FILLER PIC X(12) VALUE "SouthAnna030".
01 LINES-OF REDEFINES DATA-LINES.
   05 ONE OCCURS 3.
      10 REGION PIC X(5).
      10 SELLER PIC X(4).
      10 PIECES PIC 9(3).
01 I PIC 9.
01 NOW-REGION PIC X(5).
REPORT SECTION.
RD  SALES CONTROLS ARE FINAL NOW-REGION.
01  TYPE IS REPORT HEADING.
    05  LINE PLUS 1 COLUMN 1 VALUE "Region  Seller  Pieces".
01  SALE TYPE IS DETAIL LINE PLUS 1.
    05  COLUMN 1  PIC X(5) SOURCE NOW-REGION GROUP INDICATE.
    05  COLUMN 9  PIC X(4) SOURCE SELLER(I).
    05  COLUMN 20 PIC ZZ9 SOURCE PIECES(I).
01  TYPE IS CONTROL FOOTING NOW-REGION LINE PLUS 1.
    05  COLUMN 9  VALUE "together".
    05  OF-REGION COLUMN 19 PIC ZZZ9 SUM PIECES(I).
01  TYPE IS CONTROL FOOTING FINAL LINE PLUS 1.
    05  COLUMN 1  VALUE "All".
    05  COLUMN 19 PIC ZZZ9 SUM OF-REGION.
PROCEDURE DIVISION.
    OPEN OUTPUT LISTING. INITIATE SALES.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
        MOVE REGION(I) TO NOW-REGION
        GENERATE SALE
    END-PERFORM.
    TERMINATE SALES. CLOSE LISTING.
```

```{.output}
Region  Seller  Pieces
North   Ada         12
        Alan         5
        together    17
South   Anna        30
        together    30
All                 47
```

## RD {#rd}

In the `FD` of the file, which has no records then, `REPORT` [`IS`] *report* ... names its reports.

`RD` *report* [*clauses*] `.`
:   Each report has one, in the `REPORT SECTION`.

`CONTROL` / `CONTROLS` [`IS` / `ARE`] [`FINAL`] *item* ...
:   When one of these items changes, there is a break: its totals are printed. The first is the most major one, and `FINAL` is above all. A break is also one for all behind it.

`PAGE` [`LIMIT`] [`IS`] *n* [`LINES`]
:   How many lines a page has. Without it there are no pages. `LIMITS` is allowed, too.

`HEADING` *n*, `FIRST DETAIL` *n*, `LAST DETAIL` *n*, `FOOTING` *n*
:   With `PAGE`: the lines where the headings begin, the first and the last one for details, and the last one for control footings. In this order they cannot get smaller.

`CODE` [`IS`] *literal*
:   Comes in front of each line, so that a file with several reports can be taken apart.

## Groups {#groups}

`01` [*name*] `TYPE` [`IS`] *type* [*clauses*] `.`
:   What is printed together. It is never on two pages.

| Type | When |
|-----------------|----------------------|
| `REPORT HEADING`, `RH` | at the beginning |
| `PAGE HEADING`, `PH` | at the top of each page |
| `CONTROL HEADING` *item*, `CH` | when a new value of the control begins |
| `DETAIL`, `DE` | with `GENERATE` |
| `CONTROL FOOTING` *item*, `CF` | behind the last line with the old value |
| `PAGE FOOTING`, `PF` | at the bottom of each page |
| `REPORT FOOTING`, `RF` | at the end |

A `CONTROL FOOTING` sees the old values of the controls.

`LINE` [`NUMBER`] [`IS`] *n* / `PLUS` *n* / `NEXT PAGE`
:   At this line of the page; so many below the last one; or the first one of a new page.

`NEXT GROUP` [`IS`] *n* / `PLUS` *n* / `NEXT PAGE`
:   At level 01: where the next group begins.

## Fields {#report-fields}

`COLUMN` / `COL` [`NUMBER`] [`IS`] [`PLUS`] *n*
:   Where the field begins; so many places behind the end of the last one. A field without it is not printed, but it can be a sum for others. The standard's other forms `COLUMNS`, `COLS` and `NUMBERS` are allowed, with one number.

`VALUE` [`IS`] *literal*
:   A text. It needs no picture.

`PIC` *picture* `SOURCE` [`IS`] *item*
:   What the item has at this moment.

`PIC` *picture* `SUM` *item* ... [`UPON` *detail* ...] [`RESET` [`ON`] *control*]
:   In a `CONTROL FOOTING`: the sum. An item that is not of the report is added at each `GENERATE`, or with `UPON` only at those of these details; a sum of a lower footing when that is printed. It begins again with 0 when it was printed, or with `RESET` only at a break of that higher control. There can be several `SUM` in a field.

`GROUP INDICATE`
:   In a `DETAIL`: only the first time after a break or on a new page.

`BLANK` [`WHEN`] `ZERO`, `JUSTIFIED`, `SIGN` ... `SEPARATE`
:   As in section 5.8. A line can have 256 characters.

## The statements {#report-statements}

`INITIATE` *report* ...
:   Begins it: sums and `LINE-COUNTER` are 0, `PAGE-COUNTER` 1. The file must be open.

`GENERATE` *detail*
:   Looks whether a control has changed, and prints what belongs to that; then this line.

`GENERATE` *report*
:   The same without the line: only the totals are printed.

`TERMINATE` *report* ...
:   Prints the last totals and the footings. It does not close the file.

`SUPPRESS` [`PRINTING`]
:   In a section with `USE BEFORE REPORTING` *group* `.` in the `DECLARATIVES`, which is done before the group is printed: do not print it this time.

```{.cobol .run .noqb}
FILE-CONTROL.
    SELECT LISTING ASSIGN TO DISPLAY LINE SEQUENTIAL.
FILE SECTION.
FD  LISTING REPORT IS R.
WORKING-STORAGE SECTION.
01 N PIC 99.
REPORT SECTION.
RD  R PAGE LIMIT IS 6 LINES HEADING 1 FIRST DETAIL 3
    LAST DETAIL 5 FOOTING 5.
01  TYPE IS PAGE HEADING LINE 1.
    05  COLUMN 1 VALUE "Page".
    05  COLUMN PLUS 2 PIC 9 SOURCE PAGE-COUNTER.
01  D TYPE IS DETAIL LINE PLUS 1.
    05  COLUMN 3 PIC 99 SOURCE N.
01  TYPE IS PAGE FOOTING LINE 6.
    05  COLUMN 1 VALUE "------".
PROCEDURE DIVISION.
DECLARATIVES.
BEFORE-D SECTION.
    USE BEFORE REPORTING D.
LOOK.
    IF N = 2 SUPPRESS PRINTING.
END DECLARATIVES.
MAIN SECTION.
BEGIN.
    OPEN OUTPUT LISTING. INITIATE R.
    PERFORM VARYING N FROM 1 BY 1 UNTIL N > 5
        GENERATE D
    END-PERFORM.
    TERMINATE R. CLOSE LISTING.
    STOP RUN.
```

```{.output}
Page 1

  01
  03
  04
------
Page 2

  05


------
```

## The counters {#counters}

`LINE-COUNTER` is the line that was printed last, `PAGE-COUNTER` the page. The program can read both, and set `PAGE-COUNTER`. If there are several reports, `PAGE-COUNTER OF` *report*.

A page is as many lines as `PAGE LIMIT` says; there is no form feed.

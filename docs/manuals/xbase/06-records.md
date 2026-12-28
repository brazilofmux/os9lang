# Finding records {#records}

An open table has a **current record**. Its fields are what the fields' names in expressions mean. Behind the last record there is one more place, the **end of the file**: there all fields are blank.

## Moving {#moving}

`GO` *number* / `GOTO` *number* / *number*
:   goes to the record with this number. At the prompt and in a program the number alone is enough. `Record is out of range.` says that there is no such record.

`GO TOP`, `GO BOTTOM`
:   go to the first and to the last record, in the order of the index if there is one.

`SKIP` [ *number* ]
:   goes so many records on, or back if the number is below 0; 1 if there is no number.

`RECNO()`
:   the number of the current record; at the end of the file one more than there are.

`EOF()`
:   is it at the end of the file?

`BOF()`
:   did the last command want to go before the first record?

```{.xbase .run}
use members
go bottom
? recno(), name, eof()
skip
? recno(), "/" + name + "/", eof()
skip -2
? recno(), name
go top
skip -1
? recno(), name, bof()
```

```{.output}
         5 Hedy     .F.
         6 /        / .T.
         4 Charles
         1 Ada      .T.
```

`SKIP` from the end of the file stays there, and `SKIP -1` from the first record, too. In dBASE III PLUS each of them is an error. A loop through a table is:

```{.xbase .run}
use members
do while .not. eof()
  if .not. paid
    ? name, dues
  endif
  skip
enddo
```

```{.output}
Grace     25.00
Charles   40.00
Hedy      12.50
```

In an empty table, or if a filter hides all records, `EOF()` and `BOF()` are both true.

## Which records {#scopes}

Commands for many records take a **scope** and conditions. They may stand in any order.

`ALL`
:   all records.

`NEXT` *n*
:   *n* records, the current one and those behind it.

`RECORD` *n*
:   only this one.

`REST`
:   the current one and all behind it.

`FOR` *condition*
:   only those for which the condition is true. Without a scope it begins at the first record.

`WHILE` *condition*
:   stops at the first one for which it is not true. Without a scope it begins at the current record.

Without all of these `LIST`, `COUNT`, `SUM`, `AVERAGE`, `COPY`, `SORT`, `TOTAL`, `LOCATE`, `REPORT` and `LABEL` take all records; `DISPLAY`, `REPLACE`, `DELETE`, `RECALL` only the current one.

```{.xbase .run as="dbase"}
use members
set heading off
go 2
list next 2 name
list rest name while dues < 100 for paid
? recno(), eof()
list name for city = "London" .and. .not. paid
display record 5 name
```

```{.output}
      2  Grace
      3  Konrad

      3  Konrad

         6 .T.
      4  Charles

      5  Hedy
```

After `NEXT` the current record is the last one that it had, after `ALL` and `REST` it is the end of the file, after `WHILE` the record at which it stopped.

## Showing records {#list}

`LIST` [ *scope* ] [ *expression*, ... ] [ `FOR` ... ] [ `WHILE` ... ] [ `OFF` ] [ `TO PRINT` ] [ `TO FILE` *file* ]
:   shows records, one in a line: the number, then all fields, or these expressions. `OFF` leaves the number out. A deleted record has a `*` in front.

`DISPLAY` ...
:   the same for the current record. With a scope or a condition it stops when the screen is full, and goes on after a key.

The first record says how wide the columns are. The heading of a column is the expression as it was typed; `SET HEADING OFF` leaves all of them out. Of a memo `Memo` is shown, or, if it is
named, its text in lines of 50 characters (chapter 13).

```{.xbase .run as="dbase"}
use members
delete record 2
list name, dues * 1.1, upper(city) for dues < 30
go 4
display off
```

```{.output}
Record#  name         dues * 1.1 upper(city)
      1  Ada              27.500 LONDON
      2 *Grace            27.500 NEW YORK
      3  Konrad           13.750 BERLIN
      5  Hedy             13.750 VIENNA

 NAME     CITY     SINCE      DUES PAID
 Charles  London   12/26/82  40.00 .F.
```

Clipper shows no headings, and wants the fields to be named.

## Looking for one {#locate}

`LOCATE` [ *scope* ] `FOR` *condition* [ `WHILE` ... ]
:   goes to the first record for which the condition is true. `FOUND()` says whether there was one; if not, it is at the end of the file, or of the scope.

`CONTINUE`
:   goes on to the next one with the same condition, whatever was the scope.

```{.xbase .run}
use members
locate for city = "London"
do while found()
  ? recno(), name
  continue
enddo
? eof()
```

```{.output}
         1 Ada
         4 Charles
.T.
```

`LOCATE` looks at one record after another. In a long table `SEEK` with an index is much faster (section 8.2).

## Counting and adding {#sums}

`COUNT` [ *scope* ] [ `FOR` ... ] [ `WHILE` ... ] [ `TO` *name* ]
:   counts records.

`SUM` [ *scope* ] [ *expression*, ... ] [ `FOR` ... ] [ `WHILE` ... ] [ `TO` *name*, ... ]
:   adds up the expressions, or all number fields.

`AVERAGE` ...
:   the same, divided by the number of records. If there was none it is 0.

At the prompt they show what they found. In a program they are silent, and `TO` is needed: up to 32 variables.

```{.xbase .run}
use members
count for paid to n
sum dues, dues * 2 to a, b
average dues to c for city = "London"
? n, a, b, c
```

```{.output}
         2        115.00        230.00         32.50
```

```{.xbase .run .prompt}
use members
sum for .not. paid
count
```

```{.output}
      3 records summed
          DUES
         77.50
      5 records
```

## Hiding records {#filter}

`SET FILTER TO` *condition*
:   from now on this table has only the records for which the condition is true, for all commands but `GO` *number*. `SET FILTER TO` without a condition ends it.
    A function of a program is not allowed in it.

`SET DELETED ON`
:   hides the records that are marked as deleted, in all tables.

The current record stays where it is, also if it does not suit the filter: `GO TOP` should follow.

```{.xbase .run}
use members
set filter to dues < 30
go top
do while .not. eof()
  ?? name
  skip
enddo
count to n
? n, reccount()
go 4
? name
set filter to
```

```{.output}
Ada     Grace   Konrad  Hedy
         4          5
Charles
```

`DBFILTER()`
:   the text of the filter, `""` without one.

`RECCOUNT()` counts all records, also those that are hidden.

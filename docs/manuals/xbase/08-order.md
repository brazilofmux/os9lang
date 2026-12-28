# Order {#order}

The records of a table stand in the order in which they came. An **index** is a file that has them in another one, by a key: a field, or any expression.
With it one also finds a record by its key at once.

## Indexes {#indexes}

`INDEX ON` *expression* `TO` *file* [ `UNIQUE` ]
:   makes an index of the table and uses it; indexes that were open are closed. With `UNIQUE`, or if `SET UNIQUE` is `ON`, only the first record with each key is in it.

`USE` *table* `INDEX` *file* [, ... ] / `SET INDEX TO` *file* [, ... ]
:   opens indexes that were made before, up to 7. The first one is the **master**: it says the order. All of them are kept up when records change.
    `SET INDEX TO` alone, or `CLOSE INDEXES`, closes them.

`SET ORDER TO` *number*
:   makes another of the open ones the master; 0 is the order of the records themselves. The current record stays.

`REINDEX`
:   makes the open indexes anew.

```{.xbase .run}
use members
index on city + name to towns
do while .not. eof()
  ? recno(), city, name
  skip
enddo
set index to members, towns
go top
?? "First by name:", name
set order to 2
go top
? "First by city:", name
```

```{.output}
         3 Berlin   Konrad
         1 London   Ada
         4 London   Charles
         2 New York Grace
         5 Vienna   Hedy    First by name: Ada
First by city: Konrad
```

The key is a text, a number, a date or a logical value, and a text of at most 100 characters. Several fields together are one text: `CITY + STR(DUES, 6, 2)`, `CITY + DTOS(SINCE)`. `UPPER(NAME)` makes capitals and small letters the same.
There is no order from high to low; `-DUES` has it for numbers, and for dates `CTOD("12/31/2999") - SINCE`. A function of a program is not allowed.

All keys of an index have the length that the longest one had when it was made. So one with `TRIM()` may cut keys that come later; it is better to leave it out.

An index only knows of changes while it is open. If a table was changed without it, `REINDEX` puts it right; until then records are missing, or stand in the wrong place. An index whose
expression does not suit the table is refused: `Index file does not match database.`

`INDEXORD()`
:   the number of the master, 0 without one.

`INDEXKEY(`*n*`)`
:   the expression of the *n*th open index; `INDEXKEY(0)` is that of the master.

`NDX(`*n*`)`
:   the name of its file.

## Finding a key {#seek}

`SEEK` *expression*
:   goes to the first record with this key in the master index. If there is none, it is at the end of the file, and at the prompt `No find.` is shown.

`FIND` *text*
:   the same with a text that is not in quotation marks. For a number or a date it is read as one. A variable needs `&`.

`FOUND()`
:   did the last `SEEK`, `FIND`, `LOCATE` or `CONTINUE` find one? Each table has its own.

A text need only be the beginning of the key: `SEEK "K"` finds Konrad, with `SET EXACT ON`, too. Of a text that is longer than the key only the first part counts. Both are so in Clipper; in dBASE III PLUS `SET EXACT ON` wants all of the key, and a longer text is never found.

```{.xbase .run as="clipper"}
use members
index on left(name, 3) to short
set exact on
seek "Ko"
? found()
seek "Konrad"
? found()
```

```{.output}
.T.
.T.
```

```{.xbase .run}
use members index members
seek "Hedy"
? found(), city
seek "K"
? found(), name
seek "Karl"
? found(), eof()
find Grace
? recno()
set order to 1
set index to cities
seek "London"
do while city = "London" .and. .not. eof()
  ? name
  skip
enddo
```

```{.output}
.T. Vienna
.T. Konrad
.F. .T.
         2
Ada
Charles
```

`SET SOFTSEEK ON`
:   if there is no such key, the record with the next higher one becomes the current one. `FOUND()` is still `.F.`

```{.xbase .run as="clipper"}
use members index members
set softseek on
seek "D"
? found(), eof(), name
```

```{.output}
.F. .F. Grace
```

## One table for each record of another {#relation}

`SET RELATION TO` *expression* `INTO` *alias* [, *expression* `INTO` *alias* ... ] [ `ADDITIVE` ]
:   whenever this table moves, the other one goes to the record that has the value of the expression as its key. If the other table has no index in use, the expression is the number of a record.
    Without `ADDITIVE` relations that were there before end. `SET RELATION TO` alone ends all.

If there is no such record, the other table is at its end, where its fields are blank.

```{.xbase .run}
select 2
use members index members
select 1
use payments
set relation to name into members
do while .not. eof()
  ? name, amount, members->city, amount = members->dues
  skip
enddo
```

```{.output}
Ada       25.00 London   .T.
Konrad    10.00 Berlin   .F.
Ada       25.00 London   .T.
Konrad     2.50 Berlin   .F.
Hedy       5.00 Vienna   .F.
```

Relations may go on from the second table to a third one, but not back to the first: `Cyclic relation.`

`DBRELATION(`*n*`)`, `DBRSELECT(`*n*`)`
:   the expression of the *n*th relation of this table, and the area of the other table.

dBASE III PLUS has one relation for each table; several, and `ADDITIVE`, are Clipper's.

## Sorting {#sort}

`SORT TO` *table* `ON` *field* [ `/A` ] [ `/D` ] [ `/C` ] [, ... ] [ `ASCENDING` / `DESCENDING` ] [ *scope* ] [ `FOR` ... ] [ `WHILE` ... ]
:   makes a new table with the records in this order, by up to 10 fields. `/D` is from high to low, `/A` from low to high, `/C` takes capitals and small letters as the same; they can be
    together, `/DC`. `DESCENDING` behind all of it turns all around; `ASCENDING` is what it does anyhow. Records that are the same in all of them stay in their order.

```{.xbase .run as="dbase"}
use members
sort to sorted on city, dues /d
use sorted
list off city, dues, name
```

```{.output}
 city       dues name
 Berlin    12.50 Konrad
 London    40.00 Charles
 London    25.00 Ada
 New York  25.00 Grace
 Vienna    12.50 Hedy
```

A table that is always wanted in one order can be sorted now and then, and needs no index for lists. In the new table no record is marked as deleted.

## Sums for groups {#total}

`TOTAL ON` *expression* `TO` *table* [ *scope* ] [ `FIELDS` *field*, ... ] [ `FOR` ... ] [ `WHILE` ... ]
:   makes a table with one record for each group of records, one after another, that have the same key. Its number fields are the sums, those of `FIELDS` or all; the rest is that of the first record of the group.

The table must be in the order of the key, by an index or sorted. A sum that does not fit into its field is an error. Without `FIELDS` Clipper adds up nothing.

```{.xbase .run as="dbase"}
use payments
index on name to byname
total on name to sums
use sums
do while .not. eof()
  ? name, amount
  skip
enddo
```

```{.output}
Ada       50.00
Hedy       5.00
Konrad    12.50
```

## Changing one table by another {#update}

`UPDATE ON` *key* `FROM` *alias* `REPLACE` *field* `WITH` *expression* [, ... ] [ `RANDOM` ]
:   for each record of the other table: goes to the record of this one with the same key, and changes the fields. Both must be in the order of the key. With `RANDOM` the other table may have any order, and this one must have its index in use.

```{.xbase .run as="dbase"}
select 2
use payments
select 1
use members index members
update on name from payments replace dues with dues - b->amount random
list off name, dues
```

```{.output}
 name       dues
 Ada      -25.00
 Charles   40.00
 Grace     25.00
 Hedy       7.50
 Konrad     0.00
```

## Two tables become one {#join}

`JOIN WITH` *alias* `TO` *table* `FOR` *condition* [ `FIELDS` *field*, ... ]
:   makes a table with a record for each pair of records of both tables for which the condition is true. It has all fields of the first one and those of the second that the first has not, but no memos, or the fields of `FIELDS`. As all pairs are looked at, this is slow.

```{.xbase .run as="dbase"}
select 2
use payments
select 1
use members
join with payments to both for name = b->name ;
  fields name, city, payments->day
use both
list off
```

```{.output}
 NAME     CITY     DAY
 Ada      London   01/05/86
 Ada      London   01/07/87
 Konrad   Berlin   01/20/86
 Konrad   Berlin   02/01/87
 Hedy     Vienna   03/15/87
```

# Tables {#tables}

## Fields {#fields}

A table has 1 to 128 fields, and a record up to 4,000 characters, one of them for the mark of deleted ones. Each field has a type, a width, and a number its decimals:

| Type | holds | width |
|----|-----------------------------------|--------------|
| `C` | a text | 1 to 254 |
| `N` | a number | 1 to 19, with the point and the sign |
| `D` | a date | always 8 |
| `L` | true or false | always 1 |
| `M` | a memo, text of any length in a file beside the table | always 10 |

`N 6 2` is six wide, three of them in front of the point: up to 999.99. There can be 15 decimals at most, and not more than the width less 2. A text field is always
full: what is shorter gets blanks behind it. How records are deleted is in section 7.4.

A new record's fields are **blank**: a text of blanks, an empty date, `.F.`, 0. A blank number is shown as nothing in lists.

## Making a table {#create}

`CREATE` [ `TABLE` ] *table* `(` *field* *type* [ *width* [ *decimals* ] ] [, ... ] `)`
:   makes the file and opens it in the selected area. Texts and numbers need a width. `name C(12)` and `price N(7, 2)` are right, too. It is an extension; in dBASE III PLUS and Clipper this is not there.

`CREATE` *table*
:   shows a form for the fields (section 12.5).

`CREATE` *table* `FROM` *other*
:   takes the fields from the records of another table, that has fields for the name, the type, the width and the decimals, in this order. `COPY STRUCTURE EXTENDED` makes one like that.

`COPY STRUCTURE TO` *table* [ `FIELDS` *field*, ... ]
:   makes an empty table with the same fields, or only these. It is not opened.

`COPY STRUCTURE EXTENDED TO` *table* / `COPY TO` *table* `STRUCTURE EXTENDED`
:   makes a table that has a record for each field of this one: `FIELD_NAME`, `FIELD_TYPE`, `FIELD_LEN`, `FIELD_DEC`.

`LIST STRUCTURE` / `DISPLAY STRUCTURE`
:   shows the fields. The total is one more than the sum of the widths, for the mark. [ `TO PRINT` ] [ `TO FILE` *file* ]

```{.xbase .run .prompt}
use members
copy structure extended to layout
use layout
list
replace field_name with "NICKNAME" for field_name = "NAME"
delete for field_name = "PAID"
pack
create friends from layout
? dbf(), fcount(), field(1), reccount()
```

```{.output}
Record#  FIELD_NAME FIELD_TYPE FIELD_LEN FIELD_DEC
      1  NAME       C                  8         0
      2  CITY       C                  8         0
      3  SINCE      D                  8         0
      4  DUES       N                  6         2
      5  PAID       L                  1         0
      1 record replaced
      1 record deleted
      4 records copied
friends.dbf          4 NICKNAME          0
```

There is no `MODIFY STRUCTURE`. To change the fields of a table one makes a new one and copies the records:

```{.xbase .run as="clipper"}
use members
copy structure extended to layout
use layout
append blank
replace field_name with "PHONE", field_type with "C", field_len with 12
create newmem from layout
append from members
? fcount(), reccount(), name, "/" + phone + "/"
```

```{.output}
         6          5 Hedy     /            /
```

## Opening and closing {#use}

`USE` *table* [ `ALIAS` *name* ] [ `INDEX` *index*, ... ] [ `EXCLUSIVE` / `SHARED` ]
:   opens a table in the selected area, and closes the one that was there. With indexes the first of them says the order (chapter 8). The current record is the first one.
    `EXCLUSIVE` and `SHARED` are explained in chapter 17.

`USE`
:   closes the table of the selected area.

`CLOSE ALL` / `CLOSE DATABASES` / `CLOSE`
:   closes all tables and their indexes, and selects area 1. `CLOSE ALL` also ends `SET FORMAT`, `SET PROCEDURE` and `SET ALTERNATE`.

`CLOSE INDEXES` / `CLOSE FORMAT` / `CLOSE PROCEDURE` / `CLOSE ALTERNATE`
:   close only these; the indexes are those of the selected table.

The **alias** is the name of the table in expressions: what `ALIAS` says, or else the name of the file without its folder, up to the first sign that no name may have, and at most ten characters.

## Areas {#areas}

Ten tables can be open at once, each in an **area**, 1 to 10. One of them is selected, at first 1. Commands work on the table that is selected.

`SELECT` *number* / `SELECT` *letter* / `SELECT` *alias*
:   selects an area: 1 to 10, `A` to `J`, or the one that has that table. `SELECT 0` takes the first one that is free. A number may be an expression in brackets.

*alias*`->`*field*
:   is a field of a table that is not selected, of the record where that table is. `B->`*field* is one of area 2.

```{.xbase .run as="clipper"}
use members
select 2
use payments alias paid
select members
go 3
? name, dues, paid->name, b->amount
select paid
skip
? name, members->name, select()
```

```{.output}
Konrad    12.50 Ada       25.00
Konrad   Konrad            2
```

A letter means the area only if no table has that alias. Opening the same table twice is an error, `File is already open.`; so is an alias that is taken, `ALIAS name already in use.`

## What a table says about itself {#table-functions}

They are about the selected table; without one they give `""`, 0 or an empty date.

`DBF()`
:   the file's name, as `USE` had it.

`ALIAS(` [ *n* ] `)`
:   the alias, of area *n* or of the selected one.

`SELECT(` [ *alias* ] `)`
:   the number of the selected area, or of that table's; 0 if there is none.

`RECCOUNT()`, `LASTREC()`
:   how many records it has, deleted ones, too.

`RECSIZE()`
:   how long a record is, with the mark.

`LUPDATE()`
:   the day of the last change.

`FCOUNT()`
:   how many fields it has.

`FIELD(`*n*`)`
:   the name of the *n*th field, in capitals; `""` if there is none.

`DBF()` has a drive before the name in dBASE III PLUS, and is the alias in Clipper. `AFIELDS()` puts all fields into arrays (section 10.7).

```{.xbase .run as="clipper"}
? select(), "/" + alias() + "/", reccount()
use members
select 4
use payments
? alias(1), alias(), select("members"), select("nosuch")
? reccount(), recsize(), fcount(), field(2)
```

```{.output}
         1 //          0
MEMBERS PAYMENTS          1          0
         5         23          3 DAY
```

`LIST STATUS` / `DISPLAY STATUS`
:   shows all open tables with their indexes, filters, relations and locks.

```{.xbase .run .prompt}
use members index members, cities
set filter to dues > 20
select 2
use payments
list status
```

```{.output}
Select area:  1, Database in Use: members.dbf   Alias: MEMBERS
Master Index file: members.ndx  Key: name
       Index file: cities.ndx  Key: city
Filter: dues > 20

Currently Selected Database:
Select area:  2, Database in Use: payments.dbf   Alias: PAYMENTS
```

## What is on the disk {#dbf}

A `.dbf` file is that of dBASE III PLUS: a header of 32 bytes, 32 for each field and one more, then the records one after another. Everything in it is text;
numbers stand at the right of their fields. Two things are added, that dBASE does not mind: a table that was shared has a number in the bytes 16 to 19 of its header
that counts changes, and one that is open for one program alone may have a mark at 28.

What a program changes is kept in memory first. It is written when the memory is needed for something else, when the table is closed, and **each time before a key is waited for**. So at the prompt
everything is on the disk, and the computer can be turned off.

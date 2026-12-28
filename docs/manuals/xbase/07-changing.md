# Changing records {#changing}

This chapter has the commands. How to change records on the screen is in chapter 12.

## REPLACE {#replace}

`REPLACE` [ *scope* ] *field* `WITH` *expression* [, ... ] [ `FOR` ... ] [ `WHILE` ... ]
:   gives fields of the current record, or of these records, new values. A field of another table is *alias*`->`*field*. At the end of the file nothing happens.

They are changed one after another: the second expression sees what the first one did.

```{.xbase .run}
use members
replace dues with dues * 2, city with str(dues, 6, 2) for name = "K"
go 3
? name, dues, city
replace all dues with 10 for paid
sum dues to s
? s
```

```{.output}
Konrad    25.00  25.00
        97.50
```

A text that is too long is cut. A number is rounded to the decimals of its field, a half away from zero. If it is too large it is an error, and the field stays as it was:

```{.xbase .run .prompt}
use members
replace dues with 1234.5
replace dues with 12.345
? dues
replace dues with -999.99
```

```{.output}
Numeric overflow (data was lost).
                        ?
replace dues with 1234.5
      1 record replaced
 12.35
Numeric overflow (data was lost).
                         ?
replace dues with -999.99
```

If a number lacks one place only because of the 0 before its point, that is left out: -0.3 in a field `N 3 1` is `-.3`.

**With an index in use** a record goes to its new place when its key changes. `REPLACE ALL` on the key then goes on from that place, and may miss records or meet them twice: `SET ORDER TO 0` first.
The indexes are kept up all the same.

## New records {#append}

`APPEND BLANK`
:   puts a blank record at the end, which becomes the current one.

`APPEND`
:   the same with a form on the screen (section 12.2).

`APPEND FROM` *table* [ `FOR` ... ] [ `WHILE` ... ]
:   adds the records of another table. Fields that have the same name in both are taken; if the types differ, the field stays blank. The conditions look at the
    records of the other table, as in Clipper; dBASE III PLUS only knows fields there that both tables have.

`INSERT BLANK` [ `BEFORE` ]
:   makes a blank record behind the current one, or before it, and moves all others up. That takes long in a long table. If an index is open, the new one goes to the end.

```{.xbase .run as="clipper"}
use members
append blank
? recno(), "/" + name + "/", dues, since, paid
? empty(dues), empty(name)
```

```{.output}
         6 /        /   0.00   /  /   .F.
.T. .T.
```

```{.xbase .run as="dbase"}
use members
go 2
insert blank before
? recno(), "/" + name + "/", reccount()
skip
? name
```

```{.output}
         2 /        /          6
Grace
```

## Copying {#copy}

`COPY TO` *table* [ *scope* ] [ `FIELDS` *field*, ... ] [ `FOR` ... ] [ `WHILE` ... ]
:   makes a new table with these records and these fields. It has a file of memos if one of the fields is a memo.

`COPY FILE` *file* `TO` *file*
:   copies any file, as it is. Both names are whole ones; a table's memos are a file of their own.

Records that are marked as deleted are copied with their mark, unless they are hidden by `SET DELETED ON`. The same is so with `APPEND FROM`.

```{.xbase .run as="none"}
use members
copy to london fields name, dues for city = "London"
use london
append from members for city = "Berlin"
list name, dues
```

```{.output}
Record#  name       dues
      1  Ada       25.00
      2  Charles   40.00
      3  Konrad    12.50
```

`FIELDS` stands behind the name of the file; the other parts may be anywhere behind `COPY`. Files of text, for other programs, are in section 14.5.

## Deleting {#delete}

A record is deleted in two steps. First it is only marked, and can be had back; `PACK` takes all that are marked out of the file.

`DELETE` [ *scope* ] [ `FOR` ... ] [ `WHILE` ... ]
:   marks the current record, or these.

`RECALL` ...
:   takes the marks away.

`PACK`
:   removes the marked records. Those behind them get lower numbers. Open indexes are made anew. What memos had in the `.dbt` file stays there.

`ZAP`
:   removes all records. At the prompt it asks first if `SAFETY` is on.

`DELETED()`
:   is the current record marked?

```{.xbase .run as="dbase"}
use members
delete for .not. paid
go 2
? name, deleted()
recall
delete record 1
set deleted on
count to n
? n, reccount()
pack
? reccount()
list off name
```

```{.output}
Grace    .T.
         2          5
         2
 name
 Grace
 Konrad
```

After `PACK` and `ZAP` the memory on the disk is free. `PACK`, `ZAP`, `INSERT` and `REINDEX` need the table alone (chapter 17).

# Tables on the screen {#editing}

These commands show a table and let the user change it, also from a program. They need a window of 80 columns. A box at the top says which keys there are;
`SET MENU OFF` leaves it out and makes room for more lines. The keys in a field are those of section 11.4.

## One record at a time: EDIT {#edit}

`EDIT` [ [ `RECORD` ] *number* ] / `CHANGE`
:   shows the current record, or the one with this number, a field in each line. From the last field one goes to the next record.

| Key | |
|---------------|-----------------------------|
| `SHIFT` and arrows up, down | the record before, the next one; of a long record its next page first |
| `CTRL-U` | marks the record as deleted, or takes the mark away |
| `CTRL-O` in a memo field | opens the memo (chapter 13) |
| `CTRL-W` | the end; all is kept |
| `BREAK` | the end; the record on the screen gets back what it had |

```{.xbase .run .screen keys="<down><down><down>30<enter>"}
use members
set menu off
edit 2
```

```{.output .wide}
Record No.      2
NAME        Grace
CITY        New York
SINCE       12/09/84
DUES         30.00
PAID        F
```

## New records: APPEND {#append-screen}

`APPEND`
:   adds a blank record and shows it like `EDIT`. After its last field comes another one.

It ends if a new record is left without anything typed into it, by `ENTER` in its first field, or with `BREAK`; that record is taken back.

```{.xbase .run .screen keys="Alan<enter>Paris<enter>1226867<enter>T<enter>"}
use members
append
? reccount()
list for recno() > 4
```

```{.output .wide}

         6
Record#  NAME     CITY     SINCE      DUES PAID
      5  Hedy     Vienna   11/09/86  12.50 .F.
      6  Alan     Paris    12/26/86   7.00 .T.
```

`INSERT` [ `BEFORE` ]
:   the same for one record behind the current one, or before it (section 7.2).

## Many records: BROWSE {#browse}

`BROWSE` [ `FIELDS` *field*, ... ] [ `NOAPPEND` ] [ `NOFOLLOW` ] [ `NOMENU` ]
:   shows a record in each line, all fields or only these, in this order. Behind the last record it asks `Add new records? (Y/N)`, but not with `NOAPPEND`.

`NOFOLLOW` and `NOMENU` are taken and do nothing.

| Key | |
|---------------|-----------------------------|
| arrows up, down | the record before, the next one |
| `CTRL` and arrows left, right | the field before, the next one |
| `SHIFT` and arrows up, down | a page |
| `CTRL-B`, `CTRL-N` | the columns move by one field to the left, to the right |
| `CTRL-U`, `CTRL-O`, `CTRL-W`, `BREAK` | as in `EDIT` |

```{.xbase .run .screen keys="<down><down>Karl  "}
use members
set menu off
browse fields name, city, dues
```

```{.output .wide}

NAME---- CITY---- DUES--
Ada      London    25.00
Grace    New York  25.00
Karl     Berlin    12.50
Charles  London    40.00
Hedy     Vienna    12.50














BROWSE          |    |MEMBERS                |Rec: 3/5           |      |

                             View and edit fields.
```

If the key of the index changes, the lines stay where they are until the page changes.

## Which one was chosen {#after-edit}

After `EDIT` and `BROWSE` the record where the user left is the current one. `READKEY()` says with which key, and `UPDATED()` whether something was changed (section 11.8).

## A form for the fields: CREATE {#create-screen}

`CREATE` *table*
:   asks for the name, the type, the width and the decimals of each field. The type is one of the letters `C`, `N`, `D`, `L`, `M`. `ENTER` in an empty name ends it, `CTRL-U` takes a field out.

```{.xbase .run .screen keys="title<enter>c30<enter>price<enter>n6<enter>2<enter><enter>"}
create books
? fcount(), field(1), recsize()
```

```{.output}

         2 TITLE         37
```

## Texts: MODIFY COMMAND {#modify}

`MODIFY COMMAND` *file*
:   an editor for programs, `.prg`, up to 5,000 characters, or less if there is little memory.

`MODIFY FILE` *file*
:   the same for other texts, `.txt`.

It is the editor of memo fields, too. Letters are put in between at first. Lines longer than the window go on in the next one, broken between words; in the file they stay one line.

| Key | |
|---------------|-----------------------------|
| arrows | a letter, a line |
| `CTRL` and arrows left, right | a word back, on |
| `SHIFT` and arrows up, down | a page |
| `CTRL-N`, `CTRL-B` | the beginning, the end of the line |
| `SHIFT` and left arrow, `CTRL-G`, `CTRL-T` | take away the letter before, the letter at the cursor, the word |
| `SHIFT` and right arrow | takes away the line |
| `CTRL-V` | put letters in between, or over what is there |
| `CTRL-W` | the end; the text is written |
| `BREAK` | the end; the file stays as it was |

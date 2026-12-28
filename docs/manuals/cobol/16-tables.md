# Tables with keys {#indexed}

An indexed or relative file is a table of xBase: a `.dbf`, with an `.ndx` for each key. `xbase` can list, change and report what a COBOL program wrote, and the other way round. dBASE III PLUS reads them as well.

## Indexed files {#indexed-files}

These are more clauses of `SELECT`:

[`ORGANIZATION` [`IS`]] `INDEXED`
:   The records are found by their keys.

`ACCESS` [`MODE`] [`IS`] `SEQUENTIAL` / `RANDOM` / `DYNAMIC`
:   How the program goes through it: in the order of a key, which is what counts if nothing is said; by the keys; or both.

`RECORD` [`KEY`] [`IS`] *item*
:   An item of the record, which must be different in each one.

`ALTERNATE` [`RECORD`] [`KEY`] [`IS`] *item* [[`WITH`] `DUPLICATES`]
:   Another key. Without `DUPLICATES` this one must be different, too. There can be 6 of them, and 40 keys in all files of a program.

`ASSIGN TO "club"` is the file `club.dbf`. The `RECORD KEY` is in `club.ndx`, the alternate keys in `club1.ndx`, `club2.ndx` and so on, in the order of `SELECT`.

## The statements {#key-statements}

`READ` *file* [`RECORD`] [`INTO` *item*] [`KEY` [`IS`] *key*] [[`NOT`] `INVALID` [`KEY`] ...] [`END-READ`]
:   With `RANDOM` or `DYNAMIC`: the record with the key that was moved to *key* before. Without `KEY` that is the `RECORD KEY`.

`READ` *file* `NEXT` [`RECORD`] [`INTO` *item*] [[`NOT`] [`AT`] `END` ...] [`END-READ`]
:   The next one in the order of the key that was used last. With `ACCESS SEQUENTIAL` `NEXT` can be left out.

`START` *file* [`KEY` [`IS`] *relation* *key*] [[`NOT`] `INVALID` [`KEY`] ...] [`END-START`]
:   Where `READ NEXT` begins. The relation is `=`, `>`, `>=`, `NOT <`, and also `<` and `<=`. *key* can be only the beginning of a key, an item that starts where it does.

`WRITE` *record* [`FROM` *item*] [[`NOT`] `INVALID` [`KEY`] ...] [`END-WRITE`]
:   A new record. With `ACCESS SEQUENTIAL` the keys must come in order.

`REWRITE` *record* [`FROM` *item*] [[`NOT`] `INVALID` [`KEY`] ...] [`END-REWRITE`]
:   Changes the record with this `RECORD KEY`; with `ACCESS SEQUENTIAL` that must be the one that was read last.

`DELETE` *file* [`RECORD`] [[`NOT`] `INVALID` [`KEY`] ...] [`END-DELETE`]
:   Takes it away, in the same way.

```{.cobol .run}
FILE-CONTROL.
    SELECT CLUB ASSIGN TO "club" ORGANIZATION IS INDEXED
        ACCESS MODE IS DYNAMIC RECORD KEY IS NO-OF
        ALTERNATE RECORD KEY IS TOWN WITH DUPLICATES
        FILE STATUS IS ST.
FILE SECTION.
FD  CLUB.
01  MEMBER.
    05  NO-OF PIC 9(3).
    05  WHO   PIC X(6).
    05  TOWN  PIC X(6).
WORKING-STORAGE SECTION.
01 ST PIC XX.
PROCEDURE DIVISION.
    OPEN OUTPUT CLUB.
    WRITE MEMBER FROM "020Ada   London".
    WRITE MEMBER FROM "010Grace New Yo".
    WRITE MEMBER FROM "030Alan  London".
    WRITE MEMBER FROM "010Nobody" INVALID KEY DISPLAY "no: " ST.
    CLOSE CLUB. OPEN I-O CLUB.
    MOVE 20 TO NO-OF. READ CLUB INVALID KEY DISPLAY "none".
    MOVE "Paris" TO TOWN. REWRITE MEMBER.
    MOVE 99 TO NO-OF. READ CLUB INVALID KEY DISPLAY "none, " ST.
    MOVE LOW-VALUES TO TOWN. START CLUB KEY IS > TOWN.
    PERFORM UNTIL ST = "10"
        READ CLUB NEXT AT END CONTINUE
            NOT AT END DISPLAY NO-OF " " WHO TOWN
        END-READ
    END-PERFORM.
    MOVE 30 TO NO-OF. DELETE CLUB. DISPLAY "deleted, " ST.
    CLOSE CLUB.
```

```{.output}
no: 22
none, 23
030 Alan  London
010 Grace New Yo
020 Ada   Paris
deleted, 00
```

## Relative files {#relative}

[`ORGANIZATION` [`IS`]] `RELATIVE` [[`RELATIVE`] `KEY` [`IS`] *item*]
:   A record is found by its number, from 1 on. *item* has the number; it is not in the record. It must be there with `RANDOM`, `DYNAMIC` and `START`.

This is a table without an index, and the number is that of the record. The statements are those of indexed files. A `WRITE` can leave numbers out: these are records that are marked as deleted.

```{.cobol .run}
FILE-CONTROL.
    SELECT PLACES ASSIGN TO "places" ORGANIZATION IS RELATIVE
        ACCESS MODE IS DYNAMIC RELATIVE KEY IS N FILE STATUS IS ST.
FILE SECTION.
FD  PLACES.
01  WHO PIC X(8).
WORKING-STORAGE SECTION.
01 ST PIC XX.
01 N PIC 9(3).
PROCEDURE DIVISION.
    OPEN OUTPUT PLACES.
    MOVE 5 TO N. WRITE WHO FROM "five".
    MOVE 2 TO N. WRITE WHO FROM "two".
    CLOSE PLACES. OPEN INPUT PLACES.
    READ PLACES NEXT. DISPLAY N " " WHO.
    READ PLACES NEXT. DISPLAY N " " WHO.
    MOVE 3 TO N. READ PLACES INVALID KEY DISPLAY "no 3, " ST.
    CLOSE PLACES.
```

```{.output}
002 two
005 five
no 3, 23
```

## What is in the table {#fields}

The items of the longest record are the fields:

| Item | Field |
|----------------|-----------------------|
| `PIC X(20)` | `C`, 20 wide |
| `PIC S9(5)V99`, with any usage | `N`, 9 wide with 2 decimals |
| a group | its items |
| with `OCCURS 12` | 12 fields: `SALES1` to `SALES12` |
| that redefines something | none |

A field has the name of the item with `_` for `-`, and 10 characters at most; if two would be the same, there is a number at the end. A number whose place has another description, too, is a field of type `C`. A `D` field in a table that is there already is an item with `PIC 9(8)`.

A table has at most 128 fields and 4,000 characters in a record, and a key 100. A number can have 19 characters in the table, with its sign and point. A file can have 7 keys. The compiler refuses what is more. In a key of several items numbers cannot have a sign. All records of a table have one length.

A record that is deleted is marked, as xBase does it, and COBOL does not see it any more. The next `WRITE` with the same `RECORD KEY` takes its place; `PACK` in xBase takes the others away.

An index that is not there is made by `OPEN`. If xBase changes the table without having the index open, that is wrong afterwards: delete the `.ndx`, or use `REINDEX`.

What was changed is on the disk after `CLOSE`, and whenever the program waits for an `ACCEPT`.

## The way from xBase {#fromxbase}

`cobol -fd` *table* [`>`*file*]
:   Writes the `FD` and the record for a table that is there, for `COPY`.

`xbase` can open the table with `USE club INDEX club, club1`. It must have all its indexes open if it changes something.

## Several programs at once {#sharing}

A table that is open to be changed belongs to this program alone, and others get status `61`, unless `SELECT` says something else:

`SHARING` [`WITH`] `ALL` [`OTHER`] / `NO` [`OTHER`]
:   All others may open it, too, if they say the same; or nobody. `ALL OTHER` is also allowed with a file that is no table, where it changes nothing: NitrOS-9 lets others open these.

`LOCK` [`MODE`] [`IS`] `MANUAL` / `AUTOMATIC` / `EXCLUSIVE` [[`WITH`] `LOCK` [`ON`] [`MULTIPLE`] `RECORDS`]
:   `MANUAL`: only what says `WITH LOCK` locks a record. `AUTOMATIC`: each `READ` of a file that is open with `I-O` does. `EXCLUSIVE` is `SHARING WITH NO OTHER`. If nothing is said of `SHARING`, the other two mean `ALL OTHER`.

A lock ends with the next statement for the file, or with `MULTIPLE` only with `UNLOCK` or `CLOSE`. There can be 8 in a file.

These go with the statements:

| Phrase | |
|----------------|------------------------|
| `OPEN` ... `SHARING WITH` ... *file* | counts more than `SELECT` |
| `WITH LOCK`, `WITH NO LOCK` | with `MANUAL`: lock it, or not |
| `IGNORING LOCK` | `READ`: also what others have locked |
| `ADVANCING` [`ON`] `LOCK` | `READ NEXT`: pass over what others have locked |
| `RETRY` *n* `TIMES`, `RETRY` [`FOR`] *n* `SECONDS`, `RETRY FOREVER` | try again before it is an error |

`UNLOCK` *file* [`RECORD` / `RECORDS`]
:   Ends all locks that this program has in the file.

A record that somebody else has locked gives status `51`. xBase knows the same locks, so it can work with the table at the same time; with `SET EXCLUSIVE OFF`.

```{.cobol .run .noqb}
FILE-CONTROL.
    SELECT ONE-OF ASSIGN TO "shared" ORGANIZATION IS INDEXED
        ACCESS MODE IS DYNAMIC RECORD KEY IS K1
        SHARING WITH ALL OTHER LOCK MODE IS MANUAL
        FILE STATUS IS ST1.
    SELECT TWO-OF ASSIGN TO "shared" ORGANIZATION IS INDEXED
        ACCESS MODE IS DYNAMIC RECORD KEY IS K2
        SHARING WITH ALL OTHER LOCK MODE IS MANUAL
        FILE STATUS IS ST2.
FILE SECTION.
FD  ONE-OF.
01  R1.
    05  K1 PIC 99.
    05  T1 PIC X(5).
FD  TWO-OF.
01  R2.
    05  K2 PIC 99.
    05  T2 PIC X(5).
WORKING-STORAGE SECTION.
01 ST1 PIC XX.
01 ST2 PIC XX.
PROCEDURE DIVISION.
    OPEN OUTPUT ONE-OF. WRITE R1 FROM "01first". CLOSE ONE-OF.
    OPEN I-O ONE-OF TWO-OF. DISPLAY ST1 " " ST2.
    MOVE 1 TO K1 K2. READ ONE-OF WITH LOCK. DISPLAY ST1.
    READ TWO-OF WITH LOCK. DISPLAY ST2.
    READ TWO-OF IGNORING LOCK. DISPLAY ST2 " " T2.
    UNLOCK ONE-OF. READ TWO-OF WITH LOCK. DISPLAY ST2.
    CLOSE ONE-OF TWO-OF.
```

```{.output}
00 00
00
51
00 first
00
```

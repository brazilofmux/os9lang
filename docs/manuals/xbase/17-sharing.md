# Several users {#sharing}

Several xBases can have the same table open at once: in several windows, or at terminals. Two of them need more than 512K.

## Alone or shared {#shared}

`SET EXCLUSIVE OFF`
:   from now on `USE` opens tables to share them. At the start a table is one's own.

`USE` *table* `SHARED` / `USE` *table* `EXCLUSIVE`
:   says it for this one.

Somebody who has the table alone keeps all others out, and is refused if another one has it open: `File is in use by another.` `NETERR()` is true then. A program goes on after such a `USE`, or an `APPEND BLANK`, so it can ask and try again.

`NETERR()`
:   was the last `USE` or `APPEND BLANK` refused because of another user?

```{.xbase .run as="clipper"}
set exclusive off
use members
? neterr(), rlock()
replace dues with dues + 5
unlock
use members exclusive
? neterr(), dues
```

```{.output}
.F. .T.
.F.  30.00
```

What another one changed is seen by the next command; a command never sees half of another one. `PACK`, `ZAP`, `REINDEX` and `INSERT` need the table alone:
`The table must be yours alone: USE it EXCLUSIVE.`

## What is locked by itself {#auto-lock}

- `APPEND BLANK` locks the new record.
- `REPLACE`, `DELETE` and `RECALL` with a scope or a condition, `APPEND FROM` and `UPDATE` lock the whole table while they run.
- `EDIT` and `BROWSE` lock a record when it is changed for the first time. If somebody else changed it since it was shown, they say so and show the new values.

## Locks {#locks}

A record of a shared table can only be changed by who has locked it, or all of the table. Otherwise it is `Record is not locked.` Others can still read it.

`RLOCK()`, `LOCK()`
:   locks the current record; true if it worked. A lock that one had in this table before ends.

`FLOCK()`
:   locks all of the table.

`UNLOCK`
:   ends the lock in the selected table; `UNLOCK ALL` in all of them.

```{.xbase .run .prompt}
use members shared
replace dues with 30
? rlock()
replace dues with 30
skip
replace dues with 30
? flock()
replace all dues with 30
unlock
pack
```

```{.output}
Record is not locked.
                    ?
replace dues with 30
.T.
      1 record replaced
Record No.       2
Record is not locked.
                    ?
replace dues with 30
.T.
      5 records replaced
The table must be yours alone: USE it EXCLUSIVE.
    ?
pack
```

Locks are in a file beside the table, `.lck`, that stays there. They end when the table is closed, and also if the program ends in any other way.
A program that wants a lock should not wait for a key while it has one, as the others wait for it.

```{.xbase}
do while .not. rlock()          && until it is free
  if inkey(1) = 27              && a second, or BREAK
    return
  endif
enddo
replace dues with dues + 5
unlock
```

For tables without anybody else in them `RLOCK()` and `FLOCK()` are always true, so a program can be the same for both. All who share a table need xBase 0.3 or later. Programs in COBOL from the same disks can share it, too.

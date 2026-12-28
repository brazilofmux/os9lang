# Differences {#differences}

Here is what is not as in dBASE III PLUS 1.1 or in Clipper Summer '87. What Clipper does was tried with Harbour, a free one.

## What is not there {#missing}

- The assistant and its menus (`ASSIST`), `HELP`, `SET VIEW`, `SET CATALOG`, `MODIFY STRUCTURE`, `CREATE QUERY`, `CREATE VIEW`, `CREATE SCREEN`, `SET FIELDS`, `SET HISTORY`, `SET FUNCTION`, `EXPORT` and `IMPORT`.
- `CALL` and `LOAD` of machine code. `RUN` starts any program.
- Clipper 5's objects, code blocks and preprocessor. `LOCAL` and `STATIC` are there.
- Clipper's `.ntx` files. Indexes are dBASE's `.ndx`.

## Other than in dBASE III PLUS {#dbase-differences}

- The widths of numbers are Clipper's (section 3.8).
- Sums, differences and products have all their decimals. dBASE rounds what is binary: `-3.25` with one decimal is -3.2 there and -3.3 here.
- An error with a number that is too large for its field leaves the field as it was; dBASE fills it with stars.
- `EOF()` and `BOF()` are both true if there is no record to be seen. dBASE says that `BOF()` is false after `GO TOP`.
- `SKIP` at an end of the table is no error.
- `REINDEX` and `PACK` go to the first record; dBASE stays at the end.
- `SEEK` does not mind `SET EXACT`, and a text longer than the key finds it (section 8.2).
- After `SET ORDER` the next `SKIP` goes on from the current record; dBASE loses its place.
- Indexes are kept up with `SET ORDER TO 0`, too.
- Records with the same key stand in the order of their numbers. In dBASE one whose key was changed goes behind the others.
- `APPEND FROM ... FOR` looks at the records of the other table, and at text files, too.
- Procedures may stand in the program's own file, and need no `SET PROCEDURE`.
- `CREATE` *table* `(` ... `)`.
- Names may be longer than ten characters, but only ten count.
- `BREAK` takes a message that waits for the space bar away, too.
- `ON KEY` does not get `BREAK`.
- `SUBSTR()` with 0 or less, and `TRANSFORM()` with decimals that a picture has no place for, go by Clipper.
- The CTRL-Z at the end of a text file is understood, but not written.
- `CTOD()` of a day that is not in the calendar is an empty date.

## Other than in Clipper {#clipper-differences}

- `0.1 + 0.2 = 0.3` is true, as numbers have decimals and are not binary.
- Half a cent is rounded up when a number is stored.
- An empty date plus a number of days is an empty date.
- A macro sees `LOCAL` variables, and a function without a result gives `.F.`
- `TOTAL` without `FIELDS` adds up all number fields.
- `ALL WHILE` begins at the first record.
- `STATIC` variables get their values when the statement is reached for the first time, and these may be any expressions.
- `LIST` and `DISPLAY` have headings.
- A text is at most 254 characters long. For more there are memos.
- `MEMOLINE()` leaves a word that ends exactly at the width in its line.
- Commands for many records of a shared table lock it by themselves.
- A program is not compiled; mistakes in a line are found when the program comes there.

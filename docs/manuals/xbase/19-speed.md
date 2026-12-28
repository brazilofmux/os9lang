# Speed and memory {#speed}

## How long it takes {#times}

Milliseconds for one line, without the loop around it, on a CoCo 3 at 1.79 MHz. They were measured in an emulator.

| Line | 6309 | 6809 |
|--------------------------------|-----|-----|
| `FOR` and `NEXT`, one turn | 5 | 11 |
| `x = x + 1` | 3 | 6 |
| `x = i * 1.5` | 4 | 6 |
| `x = i / 3` | 16 | 31 |
| `IF i > 5` and `ENDIF` | 3 | 4 |
| `s = SUBSTR(t, 3, 4)` | 11 | 17 |
| `s = STR(dues * 2, 8, 2)` | 16 | 27 |
| `a[3] = i` | 4 | 6 |
| `x = f(i)`, a function of the program | 16 | 28 |
| `DO p`, an empty procedure | 10 | 20 |
| `x = &m` | 18 | 23 |
| `REPLACE dues WITH 5` | 9 | 14 |
| `SEEK` in a small index | 31 | 39 |

Seconds for a table of 1,000 records of 35 characters:

| Command | 6309 | 6809 |
|--------------------------------|-----|-----|
| `COUNT FOR amount > 1000` | 4 | 6 |
| `COUNT FOR name = "x"`, in the order of an index | 9 | 14 |
| `SUM amount` | 8 | 11 |
| `REPLACE ALL amount WITH amount + 1` | 20 | 39 |
| `INDEX ON name` | 18 | 27 |
| `SORT ON name` | 31 | 48 |
| a loop with `IF`, a sum and `SKIP` | 17 | 28 |

So:

- **`SEEK` instead of `LOCATE`** in a table that is not small.
- **A comparison of a field with a constant** is the fastest condition: `amount > 1000`, `city = "London"`.
- **One command for many records** instead of a loop with `SKIP`.
- **Macros** are read anew each time. `use (file)` does the same as `use &file`, and more quickly.
- **Few indexes** for a table to which much is added. Often it is better to make one when it is needed.

## Memory {#memory}

Three things need memory:

- **The program** xBase itself, some 250K, and 40K at most for variables, records and what screens need.
- **Programs that run**, as codes, in blocks of their own.
- **Pieces of tables and indexes**: all that is left, up to 256K. A table that fits in there is read from the disk only once.

In the 40K, the texts of all variables together have some 9K. `Insufficient memory.` says that something has no room: then shorter variables, fewer tables, or a smaller array may help. `LIST MEMORY` shows what the variables take.
A program of NitrOS-9 that runs at the same time takes from the same memory.

## The two processors {#processors}

There are disks for the 6309 and for the 6809. xBase does the same on both, and its programs and tables are the same; the 6309 is faster, as the tables above show. The version for the 6309 does not run on a 6809.

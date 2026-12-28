# The standard {#standard}

The standard is ISO 1989:1985, the same as ANSI X3.23-1985, with its amendment of 1989, which brought the functions.

## What is not there {#missing}

- `ALTER`, and a `GO TO` without a name; `STOP` with a literal; `ENTER`.
- Segments with numbers of sections; the communication module; `USE FOR DEBUGGING`. Lines with a `D` in column 7 are there (section 3.1).
- `OPEN INPUT ... REVERSED`, `RERUN`, `MULTIPLE FILE TAPE` and `CODE-SET`. `RERUN` and `MULTIPLE FILE` are passed over in `I-O-CONTROL`.
- Files, screens and reports that are `GLOBAL` or `EXTERNAL`.
- `LOCAL-STORAGE SECTION`.
- Records of different lengths in indexed and relative files.
- `OCCURS ... DEPENDING` in a table that is `GLOBAL`.

What the compiler does not know it refuses. It never leaves something out silently, but for the clauses of which this manual says that they do nothing.

## What is otherwise {#otherwise}

- A subscript, or a part of an item, that is outside ends the program (section 2.4).
- A program that is in another one can be called from anywhere (section 14.4).
- `MERGE` sorts (section 17.1).
- `SYNC` leaves no room (section 5.8).

## What comes from elsewhere {#extensions}

From the standards since 2002: free form and `*>`; `SCREEN SECTION`; `GOBACK`, `EXIT PERFORM`, `EXIT PARAGRAPH`, `EXIT SECTION`; `RETURNING`; `OMITTED`; `SORT` of a table; `AFTER` in a `PERFORM` with statements; `YYYYMMDD` and `YYYYDDD`; `SHARING`, `LOCK MODE`, `RETRY`, `UNLOCK`; the functions `ABS`, `E`, `EXP`, `EXP10`, `FRACTION-PART`, `PI`, `SIGN`, `TRIM`.

From other compilers: `LINE SEQUENTIAL` files; `COMP-3`, `COMP-5`; `LENGTH OF`; `RETURN-CODE`; `AT 0510`; `X"41"`; items with `VALUE` that need no picture in a screen or report; `<>`.

## What the standard leaves to the compiler {#implementation}

- **Characters** are bytes; their order is that of their numbers. `HIGH-VALUE` is `X"FF"`, `LOW-VALUE` `X"00"`.
- **Items without `VALUE`** begin with blanks or 0, those that are `EXTERNAL` with zero bytes.
- **The sign** of a `DISPLAY` number is in its last digit: `p` to `y` for 0 to 9 below 0. `COMP` is binary, with the highest byte first.
- **What does not fit** into a number loses its digits on the left, also in `COMP`, but not in `COMP-5`.
- **Between the steps** of an expression nothing is lost that an item could show, but for quotients (section 7.3).
- **A text moved to a number** is read as a person would read it (section 6.1).
- **`DISPLAY`** writes numbers with point and sign (section 10.1).
- **`ACCEPT`** reads a line (section 10.2).
- **`PERFORM` ranges** that overlap end where the innermost `PERFORM` says.
- **`REMAINDER`** and all results are stored from left to right.
- **`SORT`** leaves records with the same keys in their order.
- **`CALL`** finds only programs that were compiled together (section 14.1). A program cannot call itself.
- **Records** of one length are in the file without anything between them (section 15.2).
- **A page** without `LINAGE` ends with a form feed, one with `LINAGE`, or of a report, with empty lines.

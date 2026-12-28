# Sorting files {#sort}

## SORT and MERGE {#sort-file}

`SD` *file* [*clauses*] `.`
:   In the `FILE SECTION`, for a file that is only there to sort. Its records come behind it. It has a `SELECT` with `ASSIGN`, but the name there is not used, and it is never opened or closed.

`SORT` *file* [`ON`] `ASCENDING` / `DESCENDING` [`KEY`] *item* ... ... *phrases* *from* *to*
:   Sorts the records by these items, the first one first.

`MERGE` *file* [`ON`] `ASCENDING` / `DESCENDING` [`KEY`] *item* ... ... *phrases* `USING` *file file* ... *to*
:   Puts files together that are in order already. Here it sorts them, so that it does not matter if one is not.

*from* and *to* are:

`USING` *file* ..., `INPUT PROCEDURE` [`IS`] *paragraph* [`THRU` *paragraph*]
:   Files that `SORT` opens, reads and closes itself; or paragraphs that give it records with `RELEASE`.

`GIVING` *file* ..., `OUTPUT PROCEDURE` [`IS`] *paragraph* [`THRU` *paragraph*]
:   Files that `SORT` writes; or paragraphs that fetch the records with `RETURN`.

`RELEASE` *record* [`FROM` *item*]
:   One more record to sort.

`RETURN` *file* [`RECORD`] [`INTO` *item*] [`AT`] `END` *statements* [`NOT` [`AT`] `END` *statements*] [`END-RETURN`]
:   The next one in order.

The phrases:

[`WITH`] `DUPLICATES` [`IN ORDER`]
:   Records with the same keys come out in the order in which they came in. Here they always do.

[`COLLATING`] `SEQUENCE` [`IS`] *alphabet*
:   Another order for texts, from `SPECIAL-NAMES`.

Numbers are sorted as numbers. There can be 30 keys, 700 characters together. The work files are in the current folder, and mostly in the memory that no program uses. They need about as much room as the records and three times the keys, and each can have 15 megabytes. 57,000 records of 125 characters were sorted by all of these.

```{.cobol .run}
FILE-CONTROL.
    SELECT WORK ASSIGN TO "work".
    SELECT RESULT ASSIGN TO "result.txt"
        ORGANIZATION IS LINE SEQUENTIAL.
FILE SECTION.
SD  WORK.
01  W-REC.
    05  W-TOWN PIC X(6).
    05  W-SUM  PIC S9(3).
FD  RESULT.
01  R-REC PIC X(9).
WORKING-STORAGE SECTION.
01 AT-END PIC X VALUE "N".
01 SHOWN PIC ---9.
PROCEDURE DIVISION.
MAIN SECTION.
BEGIN.
    SORT WORK ON ASCENDING KEY W-TOWN DESCENDING KEY W-SUM
        INPUT PROCEDURE IS PUT-IN OUTPUT PROCEDURE IS TAKE-OUT.
    STOP RUN.
PUT-IN SECTION.
IN-1.
    MOVE "Rome" TO W-TOWN. MOVE 5 TO W-SUM. RELEASE W-REC.
    MOVE "Oslo" TO W-TOWN. MOVE -2 TO W-SUM. RELEASE W-REC.
    MOVE "Rome" TO W-TOWN. MOVE 70 TO W-SUM. RELEASE W-REC.
TAKE-OUT SECTION.
OUT-1.
    PERFORM UNTIL AT-END = "Y"
        RETURN WORK AT END MOVE "Y" TO AT-END
            NOT AT END MOVE W-SUM TO SHOWN DISPLAY W-TOWN SHOWN
        END-RETURN
    END-PERFORM.
```

```{.output}
Oslo    -2
Rome    70
Rome     5
```

With files on both sides one statement is all:

```{.cobol file="towns.txt"}
Rome
Oslo
Lima
```

```{.cobol .run}
FILE-CONTROL.
    SELECT WORK ASSIGN TO "work".
    SELECT TOWNS ASSIGN TO "towns.txt" LINE SEQUENTIAL.
    SELECT RESULT ASSIGN TO DISPLAY LINE SEQUENTIAL.
FILE SECTION.
SD  WORK.
01  W-REC PIC X(8).
FD  TOWNS.
01  T-REC PIC X(8).
FD  RESULT.
01  R-REC PIC X(8).
PROCEDURE DIVISION.
    SORT WORK ASCENDING KEY W-REC USING TOWNS GIVING RESULT.
```

```{.output}
Lima
Oslo
Rome
```

If a file of `USING` or `GIVING` has an error that nothing in the program is there for, or the disk is full, the program ends with a message, as with other files.

## dsort {#dsort}

`dsort` on the same disk sorts files without a program, and can also select, sum up, join and split them:

```
dsort towns.txt sorted.txt "SORT FIELDS=(1,8,CH,A)"
```

Its statements are those of DFSORT on IBM's mainframes; `sort/README.md` of os9lang tells about them.

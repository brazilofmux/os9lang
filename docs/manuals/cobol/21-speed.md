# Speed and memory {#speed}

## How long it takes {#times}

Milliseconds for one statement, without the loop around it, on a CoCo 3 at 1.79 MHz. They were measured in an emulator.

| Statement | 6309 | 6809 |
|--------------------------------|-----|-----|
| `ADD A TO B`, 9 digits | 0.9 | 1.3 |
| the same with `COMP-3` | 1.1 | 1.3 |
| `ADD 1 TO D`, `D PIC 9(4)` | 0.8 | 1.0 |
| `ADD 1 TO C`, `C PIC S9(4) COMP` | 0.05 | 0.55 |
| `MOVE` of a text of 20 characters | 0.05 | 0.3 |
| `MOVE A TO E`, `E` edited | 1.0 | 1.2 |
| `IF A > B`, 9 digits | 0.7 | 0.9 |
| `IF C > 9`, `C PIC S9(4) COMP` | below 0.05 | 0.05 |
| `MULTIPLY A BY K GIVING B` | 2.5 | 4.6 |
| `DIVIDE A BY K GIVING B` | 2.7 | 7.4 |
| `COMPUTE B ROUNDED = A * K / 3` | 4.0 | 9.6 |
| `MOVE T TO V(N)`, `N PIC 9(4)` | 2.0 | 4.0 |
| `MOVE T TO V(N)`, `N PIC 9(4) COMP`, or an index | 0.1 | 0.35 |
| `PERFORM` of an empty paragraph | 0.7 | 0.95 |
| `CALL` with two arguments | 1.8 | 2.3 |

So:

- **Counters and subscripts** should be `PIC S9(4) COMP`, or indexes. That is the one thing that makes a program several times faster.
- **`ADD` and `SUBTRACT`** instead of `COMPUTE`, where either will do.
- **Statements between `PERFORM` and `END-PERFORM`** instead of a paragraph, in a loop that goes round thousands of times.
- Sums need not be `COMP-3`: that saves room, not time.

## Pages {#pages}

The program's code is in pages of 7,680 bytes, and a few of them are in reach at a time. If two paragraphs that call each other all the time are in different pages, that costs time. `cobol -p` *list* puts paragraphs together: each line of *list* begins with `page` and has names of paragraphs. All others go where there is room.

```{.cobol file="list"}
page COUNT-UP ONE-MORE
```

```{.cobol file="count.cob"}
IDENTIFICATION DIVISION.
PROGRAM-ID. COUNTING.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC S9(4) COMP VALUE 0.
PROCEDURE DIVISION.
COUNT-UP.
    PERFORM ONE-MORE 1000 TIMES.
    DISPLAY N.
    STOP RUN.
ONE-MORE.
    ADD 1 TO N.
```

```{.cobol .run .shell}
cobol -p list count
crun count
```

```{.output}
+1000
```

A paragraph that is larger than a page is cut in two by the compiler.

## Memory {#memory}

All data of a program, and that of all programs that it calls, must be in the 64K of its process, together with what `crun` and the library need. The code is outside. So much is left for data:

| The program has | bytes |
|--------------------------------|--------|
| only `DISPLAY` and the like | 42,000 |
| a sequential file | 40,000 |
| an indexed or relative file | 28,000 |

`crun` takes this memory by itself. `crun #40k prog` gives a program 40K from the beginning, which can help if it says `out of memory`.

Files with keys and `SORT` also use memory that no program has, if there is some: with 2 MB they are faster than with 512K.

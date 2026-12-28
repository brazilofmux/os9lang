# dsort: sorting files, as DFSORT does it

    dsort SORTIN=in [SORTIN=in2 ...] SORTOUT=out [SYSIN=statements] [NAME=file ...]
    dsort in out ["statement" ...]

`dsort` sorts, merges, copies, selects, sums, reshapes, splits and joins files under NitrOS-9 Level 2, on a 6309 or a 6809. What it does is said by
control statements, as DFSORT, the sorting program of IBM's mainframes, has them. They are in the file `SYSIN`, or in quotes behind the names, or come from
standard input. Without a statement `dsort in out` sorts whole lines in ascending order. It needs `crun`.

    dsort people sorted "SORT FIELDS=(1,20,CH,A,30,5,ZD,D)" "OMIT COND=(30,5,ZD,EQ,0)"

A file is only read in blocks, and the work files are mostly in the memory that no program uses, so a file may be larger than the 64K of a program. The work
files (`srtNNN.rec`, `srtNNN.key`) are in the current folder, or where `SORTWK=/d1/` says. They need about as much room as the input, if it does not
fit in memory. Records with the same key stay in the order they came in.

## Statements

    RECORD  TYPE={L|F|V},LENGTH=n
    SORT    FIELDS=(p,l,f,o,...)       MERGE FIELDS=(p,l,f,o,...)       SORT FIELDS=COPY       SORT FIELDS=(p,l,o,...),FORMAT=f
    INCLUDE COND=(p,l,f,op,x,{AND|OR},...)       OMIT COND=(...)
    SUM     FIELDS=(p,l,f,...)         SUM FIELDS=NONE
    INREC   FIELDS=(item,...)          OUTREC FIELDS=(item,...)
    OPTION  COPY,SKIPREC=n,STOPAFT=n
    OUTFIL  FNAMES=(name,...)[,INCLUDE=(...)|,OMIT=(...)|,SAVE][,OUTREC=(item,...)][,STARTREC=n][,ENDREC=n][,SPLIT|,SPLITBY=n]
    JOINKEYS F1=name,FIELDS=(p,l,o,...)[,SORTED[,NOSEQCK]][,LENGTH=n]       JOINKEYS F2=name,FIELDS=(...)
    JOIN    UNPAIRED[,F1][,F2][,ONLY]
    REFORMAT FIELDS=(F1:p,l,F2:p,l,?,...)[,FILL=C'c']
    * a comment

A statement goes on in the next line after a comma. What follows a statement in its line is a remark.

`p` is a position, the first one is 1; `l` a length; `o` is `A` or `D`: ascending or descending. The formats `f`:

| | |
|---|---|
| `CH` | characters. A field that goes on behind the end of the record ends there |
| `ZD` | digits; the sign is in the last one, as COBOL's `PIC S9(5)` has it, or a `-` before or after them. Up to 31 |
| `PD` | packed: COBOL's `COMP-3` |
| `BI`, `FI` | binary, the highest byte first, without and with a sign: `COMP`. Up to 8 bytes |
| `FS` | a number as one writes it: blanks, a sign, digits |

`op` is `EQ NE GT GE LT LE`; `x` is another field `p,l,f`, `C'text'`, `X'hex'` or a number. `AND` binds closer than `OR`. An `item` is `p,l` (from the record),
`C'text'`, `X'hex'`, `5X` (blanks), `5Z` (zeros), `3C'text'` (three times), or `20:` before one that begins in column 20.

* **RECORD.** `L`: lines, the default. They are as if blanks followed; one has up to 1024 characters, with `LENGTH` up to 4096, and longer ones are cut off.
  `F`: records of `LENGTH` characters, as COBOL's sequential files have. `V`: those of COBOL's `RECORD VARYING`; the first position of what is in one is 5, as
  its length is before it, and what `INREC`, `OUTREC` make must begin with `1,4`.
* **SUM.** Of the records with the same key one is left, the first, with the sums of the fields. If a sum has no room in its field, the two are left as they are,
  and a message says how often that was so.
* **SKIPREC, STOPAFT.** So many records are left out at the beginning; after so many that were selected the rest is not read.
* **OUTFIL.** Up to ten; the names are on the command line: `NAME=file`. Each has the records that its `INCLUDE` or `OMIT` selects, or those from `STARTREC` to `ENDREC`
  of the result; `SAVE` has those that no other one has; `SPLIT` gives the files one record each in turn, `SPLITBY=n` n. `SORTOUT`, if there is one, has all of them.
  OS-9 lets a program have 16 files open.
* **JOINKEYS.** Each record of F1 is put together with each one of F2 with the same key, as `REFORMAT` says; `?` is `B` for a pair, `1` or `2` for a record that
  has no partner and is there because of `UNPAIRED`. The other statements see the records so made.
* **MERGE.** The files must be in order; it is checked.

The number of records goes to standard error. After an error the exit status is 16.

There are no `HEADER` or `TRAILER`, no editing of numbers, no `IFTHEN`, `OVERLAY`, `ALTSEQ`, `ICETOOL`.

## Making it

`tools/build.sh` builds `build/dsort` for this computer, and `build/dsort.pc` and `build/command` for the CoCo (`CMDS/dsort0` and `CMDS/dsort`), after `../c/tools/build.sh`.
`tools/test.sh` runs the tests here and on the emulated CoCo; `RANDOM_DECKS=30` adds random ones, which `tools/randomdeck.py` makes.
The part that sorts is that of COBOL's `SORT`: `../cobol/lib/sorter.c`, `../xbase/src/sort.c` and `disk.c`. The statements are those of the DFSORT-like program in
[slow32-public](https://github.com/brazilofmux/slow32-public), which was also what the results were compared with.

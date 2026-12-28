# Introduction {#introduction}

## What it is {#what}

`cobol` compiles COBOL into a program for `crun`, which also runs the programs of the other languages of os9lang.
It makes machine code, for the processor of its disk: a 6309 or a 6809. A program can have much more code than fits in 64K, as code is in pages of 8K outside, which come and go by
themselves. Its data must fit in the 64K (section 21.3).

It is made for what COBOL was good at on small computers:

- **Forms** on the screen, with fields to fill in (chapter 18).
- **Tables:** its indexed and relative files are those of dBASE III PLUS, so that xBase, and others, can list and change them (chapter 16).
- **Reports** on paper, with headings and totals (chapter 19).
- **Money:** 18 digits, exactly.

It needs a CoCo 3 with 512K and NitrOS-9 Level 2, version 3. There are two disks, one for a 6309 and one for a 6809. The programs that they make are only for that processor.

## The first program {#first}

With the disk in drive 1, on a screen of 80 columns:

```
chd /d1
chx /d1/cmds
cobol hello
crun hello
```

This is a program of another kind: what `hello.cob` could look like on punched cards, which COBOL was made for. The columns matter then (section 3.1).

```{.cobol .run}
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TOTALS.
      * Adds up the numbers from 1 to 100
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  COUNTER       PIC 9(3) COMP.
       01  TOTAL         PIC 9(5) VALUE ZERO.
       01  TOTAL-SHOWN   PIC ZZ,ZZ9.
       PROCEDURE DIVISION.
       MAIN-PART.
           PERFORM ADD-ONE VARYING COUNTER FROM 1 BY 1
               UNTIL COUNTER > 100.
           MOVE TOTAL TO TOTAL-SHOWN.
           DISPLAY "The sum is " TOTAL-SHOWN.
           STOP RUN.
       ADD-ONE.
           ADD COUNTER TO TOTAL.
```

```{.output}
The sum is  5,050
```

More on the disk: `sales` sorts a file and writes a report, `roster` has a form for a table, and `tickets` sells seats at several windows at once.

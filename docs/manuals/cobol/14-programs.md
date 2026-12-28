# Several programs {#programs}

## Files and programs {#several}

A program can call others. They can be in the same file, one behind the other or one in another, or in files of their own:

```
cobol main sub1 sub2
```

compiles all three, and `main` is what begins. `cobol -c sub1` makes only `sub1.o`; `cobol main sub1.o` then takes that as it is, which is faster when only `main` has changed.

There is one finished program in the end, which has all of them in it. A program that is not in it cannot be called; `crun` and the shell do not look for others.

## CALL {#call}

`CALL` *name* [`USING` *argument* ...] [`RETURNING` *item*] [[`NOT`] `ON EXCEPTION` / `OVERFLOW` ...] [`END-CALL`]
:   Does the program with this `PROGRAM-ID`. *name* is a literal, or an item with the name in it.

`PROCEDURE DIVISION USING` *item* ... [`RETURNING` *item*]
:   What the program takes them as: items of level 01 or 77 in its `LINKAGE SECTION`, in the same order.

`EXIT PROGRAM`, `GOBACK`
:   Go back.

An argument is `BY REFERENCE`, if nothing is said: the program works with the caller's own item. `BY CONTENT` gives it a copy, and so do literals. Each of the two counts until the other one is said. `OMITTED` gives nothing. `BY VALUE` is not there.

The two items are the same bytes. Nobody checks whether they have the same description, or whether the caller's is long enough. An argument that is not given has a place of its own, with zeros in it.

`ON EXCEPTION` is for a name that nobody has. Without it the program ends then. If it can be seen while compiling, that is an error of the compiler.

```{.cobol file="tax.cob"}
IDENTIFICATION DIVISION.
PROGRAM-ID. TAX.
DATA DIVISION.
LINKAGE SECTION.
01 AMOUNT PIC 9(5)V99.
01 PERCENT PIC 99V9.
01 RESULT PIC 9(5)V99.
PROCEDURE DIVISION USING AMOUNT PERCENT RETURNING RESULT.
    COMPUTE RESULT ROUNDED = AMOUNT * PERCENT / 100.
    MOVE 0 TO AMOUNT.
    GOBACK.
```

```{.cobol .run also="tax.cob" .noqb}
01 PRICE PIC 9(5)V99 VALUE 19.99.
01 RATE PIC 99V9 VALUE 7.5.
01 TAX-PART PIC 9(5)V99.
01 WHO PIC X(8) VALUE "tax".
PROCEDURE DIVISION.
    CALL "TAX" USING BY CONTENT PRICE RATE RETURNING TAX-PART.
    DISPLAY TAX-PART " " PRICE.
    CALL WHO USING BY REFERENCE PRICE RATE RETURNING TAX-PART.
    DISPLAY TAX-PART " " PRICE.
    MOVE "nobody" TO WHO.
    CALL WHO ON EXCEPTION DISPLAY "There is no " WHO.
```

```{.output}
00001.50 00019.99
00001.50 00000.00
There is no nobody
```

A program cannot call itself, nor one that waits for it. `RETURN-CODE` is what the program that was called last left there; one that does not use it leaves 0.

## What a program remembers {#remember}

Its data, and its open files, stay as they are until the next `CALL`. With `INITIAL` behind its `PROGRAM-ID` it begins anew each time.

`CANCEL` *name* ...
:   Closes its files; its next `CALL` finds all as it was at first. The same goes for the programs in it.

```{.cobol .run}
IDENTIFICATION DIVISION.
PROGRAM-ID. COUNTING.
PROCEDURE DIVISION.
    CALL "TICK" CALL "TICK".
    CANCEL "TICK". CALL "TICK".
    STOP RUN.
END PROGRAM COUNTING.
IDENTIFICATION DIVISION.
PROGRAM-ID. TICK.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9 VALUE 0.
PROCEDURE DIVISION.
    ADD 1 TO N. DISPLAY N.
END PROGRAM TICK.
```

```{.output}
1
2
1
```

## Programs in programs {#nested}

A program can stand in another one, before its `END PROGRAM`. It has names and data of its own; those of the program around it are not known there, unless they are `GLOBAL`. If several programs have one name, a `CALL` means the one in the caller's own program.

In the standard only the program around it can call it, if it is not `COMMON`; here all can.

## GLOBAL and EXTERNAL {#global}

`01` *name* `GLOBAL` ...
:   The record is also known in the programs in this one.

`01` *name* `EXTERNAL` ...
:   All programs that have a record of this name with `EXTERNAL` have the same one, wherever they are. It must have the same length everywhere, and has no `VALUE`; it begins with zero bytes.

Only items can have these. Files cannot, nor can screens and reports.

```{.cobol .run}
IDENTIFICATION DIVISION.
PROGRAM-ID. OUTER.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 TOTAL PIC 9(3) GLOBAL VALUE 5.
01 COMMON-DATA PIC X(3) EXTERNAL.
PROCEDURE DIVISION.
    CALL "INNER". DISPLAY TOTAL.
    CALL "OTHER". DISPLAY COMMON-DATA.
    STOP RUN.
IDENTIFICATION DIVISION.
PROGRAM-ID. INNER.
PROCEDURE DIVISION.
    ADD 10 TO TOTAL.
END PROGRAM INNER.
END PROGRAM OUTER.
IDENTIFICATION DIVISION.
PROGRAM-ID. OTHER.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 COMMON-DATA PIC X(3) EXTERNAL.
PROCEDURE DIVISION.
    MOVE "yes" TO COMMON-DATA.
END PROGRAM OTHER.
```

```{.output}
015
yes
```

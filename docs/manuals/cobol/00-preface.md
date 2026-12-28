# Preface {-}

This is the manual of the COBOL in os9lang, a set of languages for NitrOS-9
Level 2 on the Tandy Color Computer 3. It says what the language does here, what
happens at the edges, and what is left to the compiler. It is for someone who has programmed
before; it does not teach COBOL, but it has an example for nearly everything.

## What decides {-}

The language is that of the standard of 1985, ANSI X3.23, with its amendment of 1989,
the functions. What it says decides what is right here. For what it does not have, two others do:
`SCREEN SECTION` is that of Microsoft COBOL 5.0 and of the standard of 2002, and the locks of files are those of the standard of 2023.
What is not there is in chapter 20, with what the standard leaves to a compiler. A difference that is not named is a
defect: please report it at `github.com/brazilofmux/os9lang`.

## How this manual is checked {-}

Most examples here are followed by what they write. All of those are
compiled and run under NitrOS-9 in an emulator, once on a 6309 and once on
a 6809, and must write exactly that (`tools/manual.py check cobol`).

They are also given to GnuCOBOL, another compiler, on another computer
(`tools/manual.py referee cobol`), and where it does something else that was looked up in the standard.
The compiler also passes those of the 1985 test programs of the NIST that it compiles
(`cobol/tools/nist.sh`). Nothing here has been tried on a real CoCo yet.

## Conventions {-}

Programs have a grey ground, and what they write a bar at its side:

```{.cobol .run}
01 PRICE PIC 9(3)V99 VALUE 12.5.
01 SHOWN PIC $$$9.99.
PROCEDURE DIVISION.
    MOVE PRICE TO SHOWN.
    DISPLAY "It costs" SHOWN.
```

```{.output}
It costs $12.50
```

Most examples are not whole programs. What is always the same is left out; this is the whole of that one:

```{.cobol .run .whole}
IDENTIFICATION DIVISION.
PROGRAM-ID. PROG.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 PRICE PIC 9(3)V99 VALUE 12.5.
01 SHOWN PIC $$$9.99.
PROCEDURE DIVISION.
    MOVE PRICE TO SHOWN.
    DISPLAY "It costs" SHOWN.
    STOP RUN.
```

```{.output}
It costs $12.50
```

An example that has no `PROCEDURE DIVISION` is only statements. They are in free form (section 3.1).

| Written | Is |
|-----|------------------------|
| `MOVE` | to be typed as it is |
| *name* | to be replaced with something of yours |
| [ ... ] | may be left out |
| `A` / `B` | one of the two |
| ... | may be repeated |

Words in small letters are the same as those in capitals.

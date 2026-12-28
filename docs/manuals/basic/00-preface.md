# Preface {-}

This is the manual of the BASIC in os9lang, a set of languages for
NitrOS-9 Level 2 on the Tandy Color Computer 3. It says what every
statement and function does, what happens at the edges, and where this
BASIC differs from others. It is for someone who has programmed before.

## What decides {-}

The language is that of *QBasic 1.1*, Microsoft's interpreter that came
with MS-DOS, and so that of QuickBASIC 4.5 as well. What QBasic does
decides what is right here. Where this BASIC does less, or something
else, this manual names it; chapter 16 has all of it in one list.
A difference that is not named is a defect: please report it at
`github.com/brazilofmux/os9lang`.

NitrOS-9 decides the rest: the names of files, the ends of lines, and the
terminal.

## How this manual is checked {-}

Most examples here are followed by what they write. All of those are
compiled and run under NitrOS-9 in an emulator, once on a 6309 and once on
a 6809, and must write exactly that (`tools/manual.py check basic`). They
have also been run in QBasic 1.1 itself (`tools/manual.py referee basic`),
which writes the same, but where the text says otherwise. Not run there
are the examples with pictures and those that are about NitrOS-9.
Nothing here has been tried on a real CoCo yet.

## Conventions {-}

Programs have a grey ground, and what they write a bar at its side:

```{.basic .run}
PRINT "Hello"; 2 + 3
```

```{.output}
Hello 5
```

| Written | Is |
|-----|------------------------|
| `PRINT` | to be typed as it is, in capitals or not |
| *name* | to be replaced with something of yours |
| [ ... ] | may be left out |
| *a* \| *b* | one of the two |
| ... | may be repeated |
| *x*, *n*, *text* | an expression: a number, an INTEGER, a string |

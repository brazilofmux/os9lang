# Preface {-}

This is the manual of the Forth in os9lang, a set of languages for
NitrOS-9 Level 2 on the Tandy Color Computer 3. It says what every word
does, what happens at the edges, and where this Forth differs from
others. It is for someone who has programmed before. It is not a
tutorial, but chapter 1 shows enough to try everything else.

## What decides {-}

*Forth 2012*, the standard of the Forth 200x committee, decides what its
words do. Its document is at `forth-standard.org`. Where this Forth does
less than the standard says, or something else, this manual names it.
A difference that is not named here is a defect: please report it at
`github.com/brazilofmux/os9lang`.

NitrOS-9 decides the rest: files, errors with positive numbers, and the
terminal.

## How this manual is checked {-}

Most examples here are followed by what they write. All of those are run
under NitrOS-9 in an emulator, once on a 6309 and once on a 6809, and
must write exactly that (`tools/manual.py check forth`). Nothing here has
been tried on a real CoCo yet.

## Conventions {-}

What you type has a grey ground, and what Forth writes a bar at its side.
The ` ok` that Forth adds to each line is left out:

```{.forth .run}
1 2 + .
```

```{.output}
3
```

A word is introduced with what it takes from the stack and what it
leaves there, the top of the stack at the right:

`+` ( n1 n2 -- n3 )
:   Adds.

| Written | Is |
|-----|------------------------|
| `n` | a signed number, -32768 to 32767 |
| `u` | an unsigned number, 0 to 65535 |
| `x` | any cell |
| `d`, `ud` | a double number, signed or unsigned: two cells, the high one on top |
| `char` | a character, 0 to 255 |
| `flag` | 0 for false, anything else for true; words leave -1 for true |
| `addr` | an address |
| `c-addr u` | a text: the address of its first character, and its length |
| `xt` | an execution token: what `'` leaves, and `EXECUTE` takes |
| `ior` | the result of an operation on a file: 0, or NitrOS-9's error |
| `"name"` | the next word in the input, which the word reads itself |
| `R:` | what the word does to the return stack |

Words are in capitals here. You may type them in either case.

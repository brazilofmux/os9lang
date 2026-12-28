# Making programs {#saving}

## Saving {#save}

`SAVE` ( "name" -- )
:   Writes this Forth, with all that was defined, as a new command. It goes
    into the execution directory (`chx`). When it is started it goes on from
    here: same words, same variables. The stacks are empty and `BASE` is 10.

`TURNKEY` ( xt "name" -- )
:   Writes a command that does this one word and ends. All that the word
    does not need is left out.

```{.forth .run then="greet Ada Grace"}
: MAIN BEGIN PARSE-NAME DUP WHILE ." Hello, " TYPE CR REPEAT 2DROP ;
' MAIN TURNKEY greet
```

```{.output}
Hello, Ada
Hello, Grace
```

- In a `TURNKEY` program the rest of the command line is the input: `PARSE-NAME`
  reads word after word of it. For what the user types use `ACCEPT` and `KEY`.
- An error that nothing catches writes `error` and its number, and ends the
  program; the Break key does so with -28. `ABORT"` writes its text, and
  `ABORT` nothing.
- A command with this name must not be there: that is error 218. Delete the
  old one first, from the shell or with `DELETE-FILE`.
- A name has 1 to 30 characters, or 24 if there are overlays.
- `forth` has an overlay, its editor. So a program that is made with it has a
  second file, its name with `.ovl` at the end, which must be in the same
  directory. The next section shows how to do without.
- Open files are not saved, and neither are changed blocks.

`MEMORY` ( -- u )
:   A `VALUE`: how much memory the command asks NitrOS-9 for, if it does not
    need more by itself. It is 24K. With overlays Forth sets it.

```{.forth .run .hidden then="bad1; bad2; bad3; myf 7 DOUBLED . X @ . BASE @ . BYE"}
: B1 1 0 / ; ' B1 TURNKEY bad1
: B2 TRUE ABORT" my text" ; ' B2 TURNKEY bad2
: B3 HEX 255 . ABORT ; ' B3 TURNKEY bad3
' B3 TURNKEY bad3
: DOUBLED 2* ; VARIABLE X 5 X ! HEX SAVE myf
DECIMAL ' B3 TURNKEY a123456789012345678901234
X @ .
```

```{.output}
? error 218
? error -19
5
error -10
my text
FF
14 5 10
```

## Small programs {#small-programs}

A program without overlays is best made with the bare kernel:

```{.forth .run cmd="forth63" then="total 3 40 500"}
INCLUDE core.f
INCLUDE save.f
: MAIN 0 BEGIN PARSE-NAME DUP WHILE NUMBER? 1 <> ABORT" a number?"
  + REPEAT 2DROP . ;
' MAIN TURNKEY total
```

```{.output}
543
```

Such a program has little more than 5,000 bytes, most of them the kernel, which stays
whole, and is one file.

## What TURNKEY keeps {#turnkey-keeps}

`TURNKEY` starts from the word, and keeps every word that a kept one calls or
whose address is in its data. It cannot see

- an address that the program calculates from something else;
- an address that the program will only store later.

And it keeps too much rather than too little:

- If the program can look words up by name, with `EVALUATE`, `INCLUDED`, `'`,
  `FIND-NAME` or `QUIT`, all words are kept, since any may be needed.
- Chance numbers in an `ALLOT`ted array may look like addresses. `ERASE` the
  array when you make it, and none do.

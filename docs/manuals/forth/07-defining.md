# Defining words {#defining}

## Definitions {#colon}

`:` ( "name" -- )
:   Starts a definition. What follows is put into it, not done, up to the
    `;`. The name is not found before that.

`;` ( -- )
:   Ends the definition. The word can be used.

`:NONAME` ( -- xt )
:   Starts a definition without a name, and leaves its token.

`IMMEDIATE` ( -- )
:   Makes the newest word immediate: it is done even inside a definition.

`[` ( -- ), `]` ( -- )
:   Leave the definition for a moment, and go on with it. What is between
    them is done now.

`LITERAL` ( x -- )
:   In a definition: puts x into it, as a number written there would be.

`STATE` ( -- addr )
:   A variable that is not 0 inside a definition.

```{.forth .run}
: SECONDS-A-DAY [ 24 60 * ] LITERAL 60 M* D. ;
SECONDS-A-DAY
: LOUD ." (compiling)" ; IMMEDIATE
: TEST LOUD ." running" ;
TEST
```

```{.output}
86400
(compiling)
running
```

The multiplication by 24 is done once, when the definition is made.

## Words that make words {#does}

`DOES>` ( -- )
:   Ends the part of a defining word that makes the new word with `CREATE`,
    and starts the part which that word will do. When it runs, the address
    of its data is on the stack.

`>BODY` ( xt -- addr )
:   The address of a `CREATE`d word's data.

```{.forth .run}
: ARRAY ( n "name" -- ) CREATE CELLS ALLOT
  DOES> ( n -- addr ) SWAP CELLS + ;
10 ARRAY SQUARES
: FILL-IT 10 0 DO I I * I SQUARES ! LOOP ; FILL-IT
7 SQUARES @ .
' SQUARES >BODY 9 CELLS + @ .
```

```{.output}
49
81
```

## Words that compile {#compiling}

`POSTPONE` ( "name" -- )
:   In a definition: the word is not done and not called now, but put into
    the definition that is being made when this one runs. With it you can
    extend the language.

`COMPILE,` ( xt -- )
:   Puts a call of the word into the current definition.

`AHEAD` ( -- )
:   Like `IF`, but always passes over what follows, up to the `THEN`.

`[CHAR]` ( "name" -- )
:   In a definition: the code of the next word's first character. `'A'` does
    the same.

```{.forth .run}
: UNLESS POSTPONE 0= POSTPONE IF ; IMMEDIATE
: SAFE/ ( n1 n2 -- n3 ) DUP UNLESS NIP ELSE / THEN ;
10 2 SAFE/ . 10 0 SAFE/ .
```

```{.output}
5 0
```

The words of chapter 6 are made in just this way, in `core.f`. While a
definition is made, `IF`, `BEGIN` and `DO` keep addresses on the data stack
for `THEN`, `UNTIL` and `LOOP`. So a definition may not use what was on the
stack before it, and `[ ... ] LITERAL` must leave the stack as it was
otherwise.

```{.forth .run .hidden}
: T AHEAD 1 . THEN 2 . ; T
: P ['] + COMPILE, ; IMMEDIATE : Q 1 2 P . ; Q
: Z [CHAR] ABC . STATE @ . [ STATE @ . ] ; Z
:NONAME 5 . ; EXECUTE
' DUP >BODY ' DUP - .
: W 1 [ 2 . 3 ] LITERAL . . ; W
```

```{.output}
2
3
0 65 0
5
3
2 3 1
```

## Looking words up {#lookup}

`FIND` ( c-addr -- c-addr 0 | xt 1 | xt -1 )
:   Looks up the counted text. 1 stands for an immediate word, -1 for any
    other.

`FIND-NAME` ( c-addr u -- nt | 0 )
:   Looks up a text and leaves the *name token*: the address of the word's
    header.

`NAME>INT` ( nt -- xt ), `IMM?` ( nt -- flag )
:   The execution token, and something other than 0 if the word is
    immediate.

`LATEST` ( -- addr )
:   A variable with the name token of the newest word. The first cell of a
    header is the name token of the word before it; then come the length of
    the name, with some flags in the upper three bits, and the name in
    capitals.

There is no `WORDS`. With these it is easily written:

```{.forth .run}
: WORDS LATEST @ BEGIN DUP 2 + COUNT 31 AND TYPE SPACE @ DUP 0= UNTIL
  DROP ;
: FIRST-THREE LATEST @ 3 0 DO DUP 2 + COUNT 31 AND TYPE SPACE @ LOOP DROP ;
FIRST-THREE
S" DUP" FIND-NAME IMM? 0<> . S" IF" FIND-NAME IMM? 0<> .
S" DUP" FIND-NAME NAME>INT ' DUP = .
```

```{.output}
FIRST-THREE WORDS ED
0 -1
-1
```

`ENVIRONMENT?` ( c-addr u -- 0 )
:   Should tell a program about the system it runs on. Here it answers
    every question with “unknown”, which the standard allows.

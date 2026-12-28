# Memory and data {#data}

## Reading and writing {#fetch-store}

`@` ( addr -- x ), `!` ( x addr -- )
:   Read and write a cell. Any address will do, an odd one as well.

`C@` ( addr -- char ), `C!` ( char addr -- )
:   The same with one byte.

`2@` ( addr -- x1 x2 ), `2!` ( x1 x2 addr -- )
:   The same with two cells, or a double number. x2 is at the lower address.

`+!` ( n addr -- )
:   Adds to a cell in memory.

```{.forth .run}
VARIABLE V  1000 V !  -1 V +!  V @ .
HEX 1234 V !  V C@ . V 1+ C@ .  DECIMAL
2VARIABLE W  100000. W 2!  W 2@ D.
```

```{.output}
999
12 34
100000
```

## Named data {#named-data}

`VARIABLE` ( "name" -- )
:   Makes a word that leaves the address of a cell of its own. The cell is
    0 at first.

`2VARIABLE` ( "name" -- )
:   The same with two cells.

`CONSTANT` ( x "name" -- ), `2CONSTANT` ( x1 x2 "name" -- )
:   Make a word that leaves the value, and two values.

`VALUE` ( x "name" -- )
:   Makes a word that leaves a value which `TO` can change.

`TO` ( x "name" -- )
:   Gives a `VALUE` another value. Nothing checks that the name is one: `TO`
    also changes a `CONSTANT`, and after any other word it spoils memory.

`BUFFER:` ( u "name" -- )
:   Makes a word that leaves the address of u bytes. What is in them at
    first is not defined.

```{.forth .run}
12 CONSTANT DOZEN
0 VALUE SCORE
: WIN ( n -- ) SCORE + TO SCORE ;
DOZEN WIN DOZEN WIN SCORE .
5 TO SCORE SCORE .
```

```{.output}
24
5
```

```{.forth .run .hidden}
DOZEN
1 2 2CONSTANT TWO TWO . . 7 CONSTANT C 8 TO C C .
20 BUFFER: B B 20 + HERE = .
VARIABLE A A @ . A 3 + @ DROP
2VARIABLE D D 2@ D. 5 6 D 2! D @ . D 2 + @ .
```

```{.output}
DOZEN ? error -13
2 1 8
-1
0
0 6 5
```

## The dictionary's memory {#dictionary-memory}

`HERE` ( -- addr )
:   The next free byte of the dictionary.

`ALLOT` ( n -- )
:   Takes n bytes, or gives some back if n is negative. More than are free
    is error -8.

`,` ( x -- )
:   Puts a cell at `HERE`, and takes its two bytes.

`C,` ( char -- )
:   The same with one byte.

`CREATE` ( "name" -- )
:   Makes a word that leaves the address of what follows it in memory. Fill
    it with `,`, `C,` and `ALLOT`.

`CELLS` ( n1 -- n2 ), `CELL+` ( addr1 -- addr2 )
:   The bytes that n1 cells have, and the address of the next cell. A cell
    has 2 bytes.

`CHARS` ( n1 -- n2 ), `CHAR+` ( addr1 -- addr2 )
:   The same for characters, which have 1 byte. `CHARS` does nothing.

`ALIGN` ( -- ), `ALIGNED` ( addr1 -- addr2 )
:   Do nothing. A cell may be at any address, but programs for other
    Forths need them.

```{.forth .run}
CREATE PRIMES 2 , 3 , 5 , 7 , 11 ,
: PRIME ( n -- n' ) CELLS PRIMES + @ ;
0 PRIME . 4 PRIME .
CREATE TABLE 100 CELLS ALLOT  TABLE 100 CELLS ERASE
: AT ( n -- addr ) CELLS TABLE + ;
42 99 AT !  99 AT @ .  50 AT @ .
```

```{.output}
2 11
42 0
```

Nothing checks an index. `100 AT !` writes into the word that was defined
next.

```{.forth .run .hidden}
HERE 20000 ALLOT
1 .
HERE 5 ALLOT HERE - . HERE -5 ALLOT HERE - .
MARKER BACK CREATE BIG UNUSED 100 - ALLOT UNUSED .
: X 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 ;
UNUSED 3 < .
1 , 1 ,
BACK UNUSED 10000 U> .
CREATE BIG UNUSED ALLOT 1 C,
BIG 0= UNUSED . .
```

```{.output}
? error -8
1
-5 5
100
? error -8
-1
? error -8
-1
? error -8
0 0
```

`UNUSED` ( -- u )
:   How many bytes are free (section 2.4). When they do not suffice for a
    definition or for `,`, that is error -8. What was begun stays in the
    way: remove it with the word of a `MARKER` (below), or start again.

`PAD` ( -- addr )
:   A place for a text on its way, at least 84 characters. It is 110 bytes
    above `HERE` and moves with it. Forth's own words use it as well, for
    the names of files and in `BLOCK`, but leave it alone between two words
    of yours that do not touch either.

`MARKER` ( "name" -- )
:   Makes a word that, when it runs, removes itself and all that was
    defined after it. It does not close files, and it gives no overlay
    back.

```{.forth .run}
: HELLO ." hello" ;
MARKER FRESH-START
: HELLO ." good bye" ;
HELLO FRESH-START
HELLO
```

```{.output}
good bye
hello
```

## Many bytes at once {#move-fill}

`MOVE` ( addr1 addr2 u -- )
:   Copies u bytes from addr1 to addr2. The two may overlap: what arrives
    is what was there before.

`CMOVE` ( addr1 addr2 u -- ), `CMOVE>` ( addr1 addr2 u -- )
:   Copy byte by byte, from the lowest up and from the highest down. If the
    areas overlap, a byte may be copied that was just written.

`FILL` ( addr u char -- )
:   Writes the character u times.

`ERASE` ( addr u -- )
:   Writes u zeros.

`BLANK` ( addr u -- )
:   Writes u blanks.

```{.forth .run}
CREATE A 8 ALLOT
: LETTERS A 8 0 DO I 'a' + A I + C! LOOP DROP ;
LETTERS A A 2 + 6 MOVE A 8 TYPE
LETTERS A A 2 + 6 CMOVE A 8 TYPE
LETTERS A 2 + A 6 CMOVE> A 8 TYPE
A 8 'x' FILL A 2 + 3 BLANK A 8 TYPE
```

```{.output}
ababcdef
abababab
ghghghgh
xx   xxx
```

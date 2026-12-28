# Blocks and the editor {#blocks}

A block is a page of 1024 characters: 16 lines of 64, without ends of lines.
Blocks are Forth's old way to keep source and data. Here they are in an
ordinary file, `blocks` in the data directory unless you choose another.

## The editor {#editor}

`EDIT` ( u -- )
:   Edits block u, on a screen with 80 columns.

`ED` ( -- )
:   Edits the block again that was last listed or edited.

| Key | Does |
|--------|------------------------|
| arrows | move the cursor |
| Enter | goes to the start of the next line |
| shift-left | deletes the character before the cursor |
| shift-right | deletes the one under it |
| shift-down | puts in an empty line |
| shift-up | takes out the line |
| Ctrl-left, Ctrl-right | the start of the line; the end of its text |
| Ctrl-down, Ctrl-up | the next block; the one before |
| Ctrl-U | the block as it was last saved |
| Break | saves all, and ends |

What you type is put in at the cursor. The bell sounds if the line is full,
or for shift-down if the last line is not empty.

Block 0 can be edited, but not loaded, so it is a good place to say what is
in the others.

## Blocks as source {#block-source}

`USING` ( "name" -- )
:   From now on blocks are in this file, which must be there. The changed
    ones of the last file are written first.

`CREATE-BLOCKS` ( "name" -- )
:   Makes an empty file for blocks, and uses it. If there is one with that
    name, that is error 218, and it is left alone.

`LIST` ( u -- )
:   Writes the block with the numbers of its lines.

`SCR` ( -- addr )
:   A variable: the block last listed or edited.

`LOAD` ( u -- )
:   Does the block as if it were typed. Not block 0: that is error -35.

`THRU` ( u1 u2 -- )
:   Loads the blocks from u1 to u2.

`-->` ( -- )
:   In a block: goes on with the next one.

`BLK` ( -- addr )
:   A variable: the block that is being loaded, or 0.

The end of a block ends a word, but a line does not: a word that goes up to
the last column runs into the next line. In a block, `\` passes over the
rest of the 64 characters.

## Blocks as data {#block-data}

`BLOCK` ( u -- addr )
:   Reads the block, if it is not in memory yet, and leaves where it is.

`BUFFER` ( u -- addr )
:   The same without reading: for a block that will be written all over.

`UPDATE` ( -- )
:   Marks the block that was used last as changed. Without it, changes are
    lost.

`SAVE-BUFFERS` ( -- )
:   Writes all changed blocks to the file.

`FLUSH` ( -- )
:   The same, and forgets what is in memory.

`EMPTY-BUFFERS` ( -- )
:   Forgets it without writing.

`CLOSE-BLOCKS` ( -- )
:   Does `FLUSH`, and closes the file. The next word that needs a block opens
    it again.

There are two buffers, so an address from `BLOCK` is good until the second
other block is asked for. A block past the end of the file is blank. When it
is written, the file becomes that long, and what is between is written blank.
`BYE` does **not** write changed blocks: use `FLUSH` before it. The editor
saves by itself.

```{.forth .run}
CREATE-BLOCKS shapes
: LINE! ( c-addr u line block -- ) BLOCK SWAP 64 * + SWAP MOVE UPDATE ;
S" : BAR 5 0 DO '-' EMIT LOOP ;  \ a comment" 0 1 LINE!
S" BAR .( loaded )" 1 1 LINE!
FLUSH 1 LOAD
1 BLOCK 5 TYPE
```

```{.output}
-----loaded
: BAR
```

```{.forth .run .hidden}
CREATE-BLOCKS bl1
: LINE! ( c-addr u line block -- ) BLOCK SWAP 64 * + SWAP MOVE UPDATE ;
0 LOAD
S" ( a comment" 0 3 LINE! S" over lines ) .( three) BLK @ . -->" 1 3 LINE!
S" .( four) BLK @ ." 0 4 LINE! 3 LOAD
3 4 THRU
FLUSH 3 LIST
CLOSE-BLOCKS 9 BLOCK 1024 -TRAILING . DROP
S" lost" 0 3 LINE! EMPTY-BUFFERS 3 BLOCK 11 TYPE
S" LOST" 0 3 LINE! 4 BLOCK 5 BLOCK 2DROP 3 BLOCK 4 TYPE
USING nofile 1 BLOCK
USING bl1 3 BLOCK 4 TYPE
CREATE-BLOCKS bl1
BLK @ . S" 1 0 /" 0 7 LINE! 7 LOAD
BLK @ . 0 BUFFER DROP
```

```{.output}
? error -35
three3 four4
three3 four4 four4

Block 3
 0 ( a comment
 1 over lines ) .( three) BLK @ . -->
 2
 3
 4
 5
 6
 7
 8
 9
10
11
12
13
14
15
0
( a comment
LOST
nofile? error -33
LOST
? error 218
0 ? error -10
0
```

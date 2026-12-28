# Files {#files}

These words are the standard's file word set. They need:

```
INCLUDE file.f
```

An *ior* is 0 if all went well, and otherwise NitrOS-9's error number, which
suits `THROW`. A *fid* is the number of an open file, NitrOS-9's path number.
Names are those of NitrOS-9: `notes`, `/d1/texts/notes`, or a device such as
`/p` for the printer.

## Opening and closing {#open-close}

`OPEN-FILE` ( c-addr u mode -- fid ior )
:   Opens a file that is there. If ior is not 0, the fid has no meaning.

`CREATE-FILE` ( c-addr u mode -- fid ior )
:   Makes a new file. One with this name that is there already is deleted
    first.

`CLOSE-FILE` ( fid -- ior )
:   Closes it. At the end of the program NitrOS-9 closes all files.

`R/O` `W/O` `R/W` ( -- mode )
:   For reading, for writing, for both.

`BIN` ( mode1 -- mode2 )
:   Does nothing, since NitrOS-9 has only one kind of file.

`DELETE-FILE` ( c-addr u -- ior )
:   Deletes it.

`RENAME-FILE` ( c-addr1 u1 c-addr2 u2 -- ior )
:   Gives the first file the second name. It stays in its directory: from the
    new name only what is after the last `/` counts, up to 29 characters. If
    there is a file with that name, the result is 218.

`FILE-STATUS` ( c-addr u -- x ior )
:   ior is 0 if the file is there and may be read. x has no meaning.

## Reading {#read-files}

`READ-LINE` ( c-addr u1 fid -- u2 flag ior )
:   Reads a line of at most u1 characters. The flag is 0 at the end of the
    file. The end of the line is not stored. A longer line comes in pieces,
    and nothing tells a piece from a line, but that it has u1 characters.
    The same is true of a line with just u1
    characters: an empty one seems to follow it. So make u1 larger by one than
    the longest line.

`READ-FILE` ( c-addr u1 fid -- u2 ior )
:   Reads u1 bytes, whatever they are. u2 is smaller only at the end of the
    file, and 0 after that.

## Writing {#write-files}

`WRITE-LINE` ( c-addr u fid -- ior )
:   Writes the text and the end of a line.

`WRITE-FILE` ( c-addr u fid -- ior )
:   Writes the bytes, and nothing else.

`FLUSH-FILE` ( fid -- ior )
:   Does nothing: Forth holds nothing back.

```{.forth .run with="file.f"}
0 VALUE F
: PUT ( c-addr u -- ) F WRITE-LINE THROW ;
: MAKE S" fruit" W/O CREATE-FILE THROW TO F
  S" apple" PUT S" pear" PUT S" cherry" PUT  F CLOSE-FILE THROW ;
: SHOW S" fruit" R/O OPEN-FILE THROW TO F
  BEGIN PAD 80 F READ-LINE THROW WHILE PAD SWAP TYPE SPACE REPEAT DROP
  F CLOSE-FILE THROW ;
MAKE SHOW
S" vegetables" R/O OPEN-FILE THROW
```

```{.output}
apple pear cherry
? error 216
```

## Going to any place {#seek-files}

`FILE-POSITION` ( fid -- ud ior )
:   Where the next byte is read or written: a double number, 0 at the start.

`REPOSITION-FILE` ( ud fid -- ior )
:   Goes there.

`FILE-SIZE` ( fid -- ud ior )
:   The length in bytes.

`RESIZE-FILE` ( ud fid -- ior )
:   Makes the file longer or shorter. What is new has no defined content.

With records of one length, record n is at n times that length:

```{.forth .run with="file.f"}
16 CONSTANT /REC   0 VALUE F
S" people" R/W CREATE-FILE THROW TO F
: SEEK ( n -- ) /REC UM* F REPOSITION-FILE THROW ;
: PUT ( c-addr u n -- ) SEEK PAD /REC BLANK PAD SWAP MOVE
  PAD /REC F WRITE-FILE THROW ;
: GET ( n -- ) SEEK PAD /REC F READ-FILE THROW PAD SWAP -TRAILING TYPE ;
S" Ada" 0 PUT  S" Grace" 1 PUT  S" Charles" 2 PUT
1 GET SPACE 0 GET
F FILE-SIZE THROW D.
```

```{.output}
Grace Ada
48
```

```{.forth .run .hidden with="file.f"}
S" t1" R/W CREATE-FILE . VALUE F
S" hello" F WRITE-FILE . S" one" F WRITE-LINE . S" 12345678" F WRITE-LINE .
F FILE-SIZE . D. F FILE-POSITION . D.
0. F REPOSITION-FILE . PAD 80 F READ-LINE . . .
PAD 8 F READ-LINE . . . PAD 80 F READ-LINE . . . PAD 80 F READ-LINE . . .
3. F RESIZE-FILE . F FILE-SIZE . D. 100. F RESIZE-FILE . F FILE-SIZE . D.
0. F REPOSITION-FILE . PAD 60 F READ-FILE . . PAD 80 F READ-FILE . .
PAD 80 F READ-FILE . . F FLUSH-FILE . F CLOSE-FILE . F CLOSE-FILE .
S" t1" W/O BIN OPEN-FILE . VALUE G PAD 5 G READ-FILE . . G CLOSE-FILE .
S" t1" S" /d1/t2" RENAME-FILE . S" t1" FILE-STATUS . DROP
S" t2" FILE-STATUS . DROP S" core.f" S" t2" RENAME-FILE .
S" t2" DELETE-FILE . S" t2" DELETE-FILE .
```

```{.output}
0
0 0 0
0 18 0 18
0 0 -1 8
0 -1 8 0 -1 0 0 0 0
0 0 3 0 0 100
0 0 60 0 40
0 0 0 0 201
0 203 0 0
0 216
0 218
0 216
```

## Files as source {#file-source}

`INCLUDE-FILE` ( fid -- )
:   Does the rest of an open file as `INCLUDE` does, and closes it.

`REQUIRE` ( "name" -- ), `REQUIRED` ( c-addr u -- )
:   Like `INCLUDE` and `INCLUDED`, but do nothing if a file was included with
    this name before. They know of files since `file.f` was there.

With `file.f`, `SAVE-INPUT` and `RESTORE-INPUT` also go back to an earlier line
of a file.

```{.forth .hidden file="part.f"}
: PART 1 . ; PART
```

```{.forth .run .hidden with="file.f"}
REQUIRE part.f REQUIRE part.f S" PART.F" REQUIRED INCLUDE part.f
S" part.f" R/O OPEN-FILE THROW INCLUDE-FILE 2 .
S" deep.f" W/O CREATE-FILE THROW VALUE F
S\" LEVEL @ . S\" deep.f\" R/O OPEN-FILE THROW INCLUDE-FILE"
F WRITE-LINE THROW F CLOSE-FILE THROW
INCLUDE deep.f
3 .
```

```{.output}
1 1
1 2
1 2 3 ? error -9
3
```

## The errors of files {#file-errors}

| Error | Means |
|------|------------------------|
| 201 | this file is not open |
| 203 | not open for this: reading a `W/O` file, for one |
| 211 | the end of the file |
| 214 | not allowed, or it is a directory |
| 215 | not a name |
| 216 | not there |
| 218 | there is one already |
| 248 | the disk is full |

NitrOS-9's own manual has the others.

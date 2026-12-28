# Memos {#memos}

A field of type `M` is a text of any length. The texts stand in a file beside the table, with its name and the ending `.dbt`; in the record is only a number that says where.
Both files belong together: `File` `.DBT` `file cannot be opened.` says that one is missing.

## Putting text in {#memo-write}

`REPLACE` *memo* `WITH` *expression*
:   gives it a text, or another memo of any length.

`APPEND MEMO` *memo* `FROM` *file* [ `OVERWRITE` ]
:   adds what is in a text file, `.txt`, or takes that instead of what was there.

`COPY MEMO` *memo* `TO` *file* [ `ADDITIVE` ]
:   writes it into a text file, or to the end of one.

In `EDIT`, `APPEND` and `BROWSE` the field shows `memo`; `CTRL-O` in it opens the editor (section 12.6), for memos up to 5,000 characters.

```{.xbase file="letter.txt"}
Dear Ada,
the club meets on Friday. Please bring the disk with the new programs.
```

```{.xbase .run also="letter.txt" as="none"}
create notes (day D, note M)
append blank
replace day with ctod("12/26/86"), note with "Call Grace. "
append memo note from letter
? len(note), left(note, 11), at("Friday", note)
copy memo note to both
type both
```

```{.output}
        95 Call Grace.         42
Call Grace. Dear Ada,
the club meets on Friday. Please bring the disk with the new programs.
```

## Showing them {#memo-show}

`?`, `LIST` and `DISPLAY` show a memo that is named in lines of 50 characters, broken between words, below each other in the same column. Without being named it is only `Memo`.

`SET MEMOWIDTH TO` *number*
:   the width of these lines, 1 to 254.

```{.xbase .run also="letter.txt" as="none"}
create notes (day D, note M)
append blank
replace day with ctod("12/26/86")
append memo note from letter
set memowidth to 30
list day, note
list
```

```{.output}
Record#  day      note
      1  12/26/86 Dear Ada,
                  the club meets on Friday.
                  Please bring the disk with the
                  new programs.

Record#  DAY      NOTE
      1  12/26/86 Memo
```

## Working with them {#memo-functions}

`LEN(`*m*`)`, `AT(`*t*, *m*`)`, *t* `$` *m*, `LEFT(`*m*, *n*`)`, `SUBSTR(`*m*, *n*, *count*`)`, `EMPTY(`*m*`)`
:   work with a memo of any length. The end of a line counts as two characters, `CHR(13)` and `CHR(10)`.

`MLCOUNT(`*m* [, *width* ]`)`
:   how many lines it has if they are so wide; 79 if nothing is said.

`MEMOLINE(`*m* [, *width* [, *line* ]]`)`
:   one of these lines, with blanks up to the width.

For everything else a memo becomes a text, and it is an error if it has more than 254 characters. Both functions take a text as well.

```{.xbase .run as="clipper"}
t = "It goes on, and on, until the line is full."
for i = 1 to mlcount(t, 15)
  ? "/" + memoline(t, 15, i) + "/"
next
```

```{.output}
/It goes on, and/
/on, until the  /
/line is full.  /
```

A memo cannot be sorted, indexed or be a key, and `TOTAL`, `JOIN` and text files leave memos out.

## Room {#memo-room}

Memos stand in blocks of 512 bytes. A new text takes the place of the old one if it fits there, else it is written behind the last one, and the old place stays unused.
What the editor writes always goes behind the last one. `COPY TO` makes a table whose file of memos has no such holes; `PACK` does not.

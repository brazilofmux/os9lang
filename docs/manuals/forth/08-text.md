# Text {#text}

A text is on the stack as the address of its first character and its
length. Characters are bytes; which one shows what is the terminal's
business. A line ends with the character 13, as everywhere in OS-9.

## Texts in a program {#strings}

`S"` ( "text" -- c-addr u )
:   The text up to the next `"`. In a definition it stays there for good. At
    the prompt it is put into one of two buffers in turn, so the last two
    such texts can be used. It may have 128 characters.

`S\"` ( "text" -- c-addr u )
:   The same with the special characters in the table.

`."` ( "text" -- )
:   Writes the text, at the prompt at once and in a definition when that
    runs.

`C"` ( "text" -- c-addr )
:   A counted text, for definitions only.

`SLITERAL` ( c-addr u -- )
:   In a definition: puts a text into it that is on the stack. From
    `string.f`.

| In `S\"` | is |
|------|------------------------|
| `\"` `\q` | a quotation mark; it does not end the text |
| `\\` | a backslash |
| `\n` `\r` | the end of a line, 13 |
| `\l` | 10, which moves the cursor down on the terminal |
| `\m` | the two characters 13 and 10 |
| `\t` | a tab, 9 |
| `\a` | the bell, 7 |
| `\b` | backspace, 8 |
| `\e` | escape, 27 |
| `\f` | a form feed, 12: it clears the screen |
| `\v` | 11 |
| `\z` | a zero |
| `\x41` | any character, with two hexadecimal digits |

The text begins after the blank that follows the word. A text that is
longer than allowed is error -18: 128 characters at the prompt, 255 in a
definition. Only in a block can a text be so long, since a line has no more
than 128 characters.

```{.forth .run}
S" one" S" two" TYPE TYPE
S\" say \"hi\"\x21" TYPE
: GREET ." Hello, " TYPE ." !" ;
S" world" GREET
```

```{.output}
twoone
say "hi"!
Hello, world!
```

```{.forth .run .hidden with="string.f"}
: B S\" \a\b\e\f\l\m\n\q\r\t\v\z\\\x4f" ;
: SHOW 0 ?DO DUP I + C@ . LOOP DROP ; B SHOW
: C C" abc" COUNT TYPE ; C
: D [ S" kept" ] SLITERAL TYPE ; S" x" 2DROP S" y" 2DROP D
S" " . DROP
```

```{.output}
7 8 27 12 10 13 10 13 34 13 9 11 0 92 79
abc
kept
0
```

## Writing {#output}

`TYPE` ( c-addr u -- )
:   Writes a text.

`EMIT` ( char -- )
:   Writes a character. 7 is the bell, 12 clears the screen.

`CR` ( -- )
:   Ends the line.

`SPACE` ( -- ), `SPACES` ( n -- )
:   Write a blank, and n of them.

`BL` ( -- 32 )
:   The code of a blank.

`.` ( n -- ), `U.` ( u -- )
:   Write a number and a blank, with a sign and without.

`.R` ( n1 n2 -- ), `U.R` ( u n -- )
:   Write a number at the right of a field that is n characters wide, and
    no blank after it. If it needs more, it takes more.

`D.` ( d -- ), `D.R` ( d n -- )
:   The same with a double number.

```{.forth .run}
: ROW ( n -- ) CR DUP 4 .R DUP DUP * 8 .R DUP DUP * M* 10 D.R ;
: TABLE 12 9 DO I ROW LOOP CR ; TABLE
```

```{.output}

   9      81       729
  10     100      1000
  11     121      1331
```

Forth holds nothing back: what is written goes to NitrOS-9 at once.

## Numbers in any form {#pictured}

A number is made from its last digit to its first, in a small area below
`PAD`. These words work on an unsigned double number:

`<#` ( -- )
:   Starts.

`#` ( ud1 -- ud2 )
:   Divides by the base and puts the remainder in front as a digit.

`#S` ( ud -- 0 0 )
:   Does `#` until nothing is left, at least once.

`HOLD` ( char -- ), `HOLDS` ( c-addr u -- )
:   Put a character, and a text, in front.

`SIGN` ( n -- )
:   Puts a `-` in front if n is negative.

`#>` ( xd -- c-addr u )
:   Removes the number and leaves the text. Use it before anything else is
    written or defined.

```{.forth .run}
: .CENTS ( d -- ) TUCK DABS <# # # '.' HOLD #S '$' HOLD ROT SIGN #> TYPE ;
1234567. .CENTS
-5. .CENTS
: .TIME ( u -- ) 0 <# # 6 BASE ! # DECIMAL ':' HOLD #S #> TYPE ;
754 .TIME
```

```{.output}
$12345.67
-$0.05
12:34
```

`.TIME` changes the base in the middle, for the tens of the seconds.

## Reading {#keyboard}

`ACCEPT` ( c-addr n1 -- n2 )
:   Reads a line of at most n1 characters, with NitrOS-9's usual editing
    keys, and leaves how many there were. The end of the line is not
    counted. It is one of the few words that wait for a person.

`KEY` ( -- char )
:   Reads one character, and waits for it. Unlike in the standard, NitrOS-9
    shows it on the screen; section 15.3 has a way to prevent that. At the
    end of an input that is a file, `KEY` ends Forth.

`>NUMBER` ( ud1 c-addr1 u1 -- ud2 c-addr2 u2 )
:   Reads digits in the current base: for each, multiplies ud1 by the base
    and adds the digit. It stops at the first character that is none, which
    is then at c-addr2.

`NUMBER?` ( c-addr u -- n 1 | d 2 | 0 )
:   Reads a whole number as Forth itself does, with prefix, sign and the
    point of a double number. 0 if the text is not one.

```{.forth .run}
CREATE NAME 20 ALLOT
: ASK ." Name? " NAME 20 ACCEPT ." Hello, " NAME SWAP TYPE ;
ASK
Alice
0. S" 123abc" >NUMBER TYPE SPACE D.
S" -12" NUMBER? . . S" 70000." NUMBER? . D. S" 1.5" NUMBER? .
```

```{.output}
Name? Hello, Alice
abc 123
1 -12 2 70000 0
```

```{.forth .run .hidden}
PAD 5 ACCEPT . PAD 5 TYPE
abcde
PAD 9 ACCEPT .

KEY . KEY .
xy
-7 0 .R 7 1 U.R 1234 2 .R
```

```{.output}
5 abcde
0
120 121
-771234
```

## Working on texts {#string-words}

`COUNT` ( c-addr1 -- c-addr2 u )
:   Takes the first character at the address, leaves it as u and moves on.
    So it turns a counted text, whose first byte is its length, into
    address and length.

`/STRING` ( c-addr1 u1 n -- c-addr2 u2 )
:   Cuts n characters off the front. Nothing checks that there are so many.

`-TRAILING` ( c-addr u1 -- c-addr u2 )
:   Cuts blanks off the end.

`COMPARE` ( c-addr1 u1 c-addr2 u2 -- n )
:   0 if both are equal, -1 if the first comes before the second, 1 if after
    it. The characters' codes decide, so capitals come before small letters.

The other words of the string word set need `INCLUDE string.f`:

`SEARCH` ( c-addr1 u1 c-addr2 u2 -- c-addr3 u3 flag )
:   Looks for the second text in the first. If it is there, leaves the first
    text from that place on, and true; otherwise the first text and false.

`REPLACES` ( c-addr1 u1 c-addr2 u2 -- )
:   The first text is what the second one, a name, stands for from now on.
    The text may have 32 characters: more is error -78. Names are the same
    in either case.

`SUBSTITUTE` ( c-addr1 u1 c-addr2 u2 -- c-addr2 u3 n )
:   Copies the first text to the buffer c-addr2 with u2 characters, and
    puts for each `%name%` what it stands for. n is how many there were, or
    -78 if the buffer is too small or overlaps the text. `%%` gives one `%`,
    and a name that is not known stays as it is.

`UNESCAPE` ( c-addr1 u1 c-addr2 -- c-addr2 u2 )
:   Copies the text and doubles each `%`, so that `SUBSTITUTE` gives the
    text back.

```{.forth .run with="string.f"}
S" apple" S" banana" COMPARE . S" b" S" B" COMPARE .
S" one   " -TRAILING . DROP
S" the quick fox" S" quick" SEARCH . TYPE
S" 1986" S" year" REPLACES
CREATE OUT 80 ALLOT
S" The CoCo 3 is from %year%, 100%% sure." OUT 80 SUBSTITUTE . TYPE
```

```{.output}
-1 1
3
-1 quick fox
1 The CoCo 3 is from 1986, 100% sure.
```

```{.forth .run .hidden with="string.f"}
S" abc" S" abc" COMPARE . S" ab" S" abc" COMPARE . S" abc" S" ab" COMPARE .
S" abc" S" x" SEARCH . TYPE
S" 123456789012345678901234567890123" S" x" REPLACES
S" 12345678901234567890123456789012" S" x" REPLACES
CREATE O 80 ALLOT S" %X%%no%" O 80 SUBSTITUTE . TYPE
S" long %x%" O 10 SUBSTITUTE . 2DROP S" long" O 4 SUBSTITUTE . TYPE
S" 50% off" O UNESCAPE TYPE
S" abc" 1 /STRING TYPE S" abc" 3 /STRING . DROP
```

```{.output}
0 -1 1
0 abc
? error -78
1 12345678901234567890123456789012%no%
-78 0 long
50%% off
bc0
```

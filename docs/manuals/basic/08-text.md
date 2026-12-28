# Strings {#strings}

A string has 0 to 32,767 characters, of the codes 0 to 255. `+` joins two. All strings of a program must fit in its
64K; if not, that is error 14. While a string is given to a variable it is there twice, so in practice
about 22,000 characters are the most for one.

A string is written in quotation marks, which it cannot have in it: use `CHR$(34)`.

## Parts and lengths {#parts}

`LEN`(*text*)
:   How many characters it has. With a variable of another type: how many bytes that takes.

`LEFT$`(*text*, *n*), `RIGHT$`(*text*, *n*)
:   Its first and its last *n* characters, or all if it has fewer.

`MID$`(*text*, *start* [, *n*])
:   *n* characters from the *start*-th on, or all from there on. A *start* below 1 is error 5.

`MID$`(*variable*, *start* [, *n*]) = *text*
:   Puts the text into the string, over what was there. The length stays the same.

`INSTR`([*start*,] *text*, *part*)
:   Where *part* first is in the text, from *start* on; 0 if it is not there.

```{.basic .run}
a$ = "NitrOS-9 Level 2"
PRINT LEN(a$); LEFT$(a$, 6); "|"; RIGHT$(a$, 7); "|";
PRINT MID$(a$, 10, 3); "|"; MID$(a$, 50); "|"
PRINT INSTR(a$, "e"); INSTR(12, a$, "e"); INSTR(a$, "x"); LEN(x%); LEN(d#)
MID$(a$, 1, 5) = "Micro": PRINT a$
```

```{.output}
 16 NitrOS|Level 2|Lev||
 11  13  0  2  8
MicroS-9 Level 2
```

## Making strings {#making}

`SPACE$`(*n*), `STRING$`(*n*, *x*)
:   *n* blanks, and *n* times a character: the first one of *x*, or the one with that code.

`UCASE$`(*text*), `LCASE$`(*text*)
:   In capitals, and in small letters.

`LTRIM$`(*text*), `RTRIM$`(*text*)
:   Without the blanks at the left, or right.

`LSET` *variable* = *text*, `RSET` *variable* = *text*
:   Put the text into the string at its left or right end, and blanks into the rest. The length stays. `LSET` of a record copies the
    bytes of another one, of any type.

```{.basic .run}
PRINT "["; SPACE$(3); "]"; STRING$(3, "ab"); STRING$(3, 42);
PRINT UCASE$("big"); LCASE$("SMALL")
PRINT "["; LTRIM$("  a  "); "]["; RTRIM$("  a  "); "]"
b$ = SPACE$(5): RSET b$ = "ab": PRINT "["; b$; "]";
LSET b$ = "ab": PRINT "["; b$; "]"
```

```{.output}
[   ]aaa***BIGsmall
[a  ][  a]
[   ab][ab   ]
```

## Codes and numbers {#codes}

`ASC`(*text*), `CHR$`(*n*)
:   The code of the first character, and the character with this code.

`STR$`(*x*)
:   The number as `PRINT` writes it, but without the blank behind it.

`VAL`(*text*)
:   The number at the start of the text, or 0. Blanks do not matter. It is a DOUBLE.

`HEX$`(*x*), `OCT$`(*x*)
:   The number in hexadecimal and octal. A negative INTEGER has 16 bits, others 32.

```{.basic .run}
PRINT ASC("A"); CHR$(66); STR$(5); STR$(-5.5); LEN(STR$(5))
PRINT VAL("12 apples"); VAL("&HFF"); VAL("1E3"); VAL("no"); VAL("1 2")
PRINT HEX$(255); " "; HEX$(-1); " "; HEX$(70000); " "; OCT$(8)
```

```{.output}
 65 B 5-5.5 2
 12  255  1000  0  12
FF FFFF 11170 10
```

`ASC("")` is error 5, and so is a `CHR$` of less than 0 or more than 255.

## Numbers as bytes {#bytes}

`MKI$`(*x*), `MKL$`(*x*), `MKS$`(*x*), `MKD$`(*x*)
:   The 2 bytes of an INTEGER, 4 of a LONG or SINGLE, 8 of a DOUBLE, as a string: for `FIELD` (section 11.4).

`CVI`(*text*), `CVL`(*text*), `CVS`(*text*), `CVD`(*text*)
:   The number again.

The high byte comes first, as is usual on a 6809, and not last as on a PC:

```{.basic .run .differs}
PRINT CVI(MKI$(258)); CVD(MKD$(2.5)); ASC(MKI$(5))
```

```{.output}
 258  2.5  0
```

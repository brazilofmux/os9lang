# Variables and data {#data}

## Variables {#variables}

[`LET`] *variable* = *expression*
:   Gives the variable a value. `LET` is hardly ever written.

A variable need not be declared. Until it gets a value it is 0, or the empty string.

`DIM` [`SHARED`] *name* `AS` *type* [, ...]
:   Declares a variable. *type* is `INTEGER`, `LONG`, `SINGLE`, `DOUBLE`, `STRING`, `STRING *` *n*, or the name of a
    `TYPE`. Then the name alone, without a character at its end, is that variable. With
    `SHARED` all `SUB`s and `FUNCTION`s know it, too (section 7.3).

`SWAP` *variable*, *variable*
:   The two change their values. They must have the same type.

```{.basic .run}
DIM count AS INTEGER, who AS STRING
count = 2.6: who = "Ada": PRINT count; who
a = 1: b = 2: SWAP a, b: PRINT a; b
```

```{.output}
 3 Ada
 2  1
```

## Constants {#const}

`CONST` *name* = *expression* [, ...]
:   Makes a name for a value that never changes. The expression has only numbers, strings, other
    constants and operators, but no functions. (QBasic also refuses `^`, and `+` for strings.)

```{.basic .run}
CONST PI = 3.141593, WHO$ = "Ada", TWICE = PI * 2
PRINT TWICE; WHO$
```

```{.output}
 6.283186 Ada
```

```{.basic .run}
CONST SIZE = 5
SIZE = 6
```

```{.output}
bc: line 2: a constant cannot be given a value
bc: 1 error(s)
```

## Arrays {#arrays}

`DIM` [`SHARED`] *name*([*low* `TO`] *high* [, ...]) [`AS` *type*] [, ...]
:   Makes an array with up to 8 indexes. An index goes from *low*, or else 0, to *high*. Both may be
    expressions.

`REDIM` [`SHARED`] *name*(...) [`AS` *type*] [, ...]
:   The same, for an array that there may be already: it is made anew, with other bounds if you
    like, and empty.

`ERASE` *name* [, ...]
:   An array whose bounds in `DIM` are constants is emptied. Any other is gone, and can be made
    again with `REDIM`.

`LBOUND`(*name* [, *n*]), `UBOUND`(*name* [, *n*])
:   The lowest and the highest value of its first, or *n*-th, index.

`OPTION` `BASE` *n*
:   The lowest index is *n*, 0 or 1, where a `DIM` does not say. It must come before the first array.

```{.basic .run}
DIM a(3), grid%(1 TO 2, -1 TO 1), n$(2)
a(3) = 7: grid%(2, -1) = 5: n$(0) = "zero"
PRINT a(3); a(0); grid%(2, -1); n$(0); UBOUND(a); LBOUND(grid%, 2)
n = 10: REDIM b(n): PRINT UBOUND(b)
REDIM b(n * 2): PRINT UBOUND(b)
```

```{.output}
 7  0  5 zero 3 -1
 10
 20
```

An array that is used without a `DIM` has indexes from 0 to 10. An index outside the bounds is
error 9:

```{.basic .run}
q(10) = 1: PRINT q(10)
q(11) = 1
```

```{.output}
 1
Error in line 2: Subscript out of range
```

To make an array a second time with `DIM` is error 10; `REDIM` may.

**Large arrays.** Arrays of numbers, of records and of `STRING *` *n* that would leave less than 4K
of the 64K free go to memory outside. On a machine with 512K they can have some 360K together. The
program sees no difference, but each element takes two to four times as long to get. The elements of all
indexes but the last must be fewer than 65,536 together. Arrays of other
strings have to fit in the 64K. QBasic's arrays have at most 64K each.

```{.basic .run .differs}
DIM big(20000), wide%(200, 200)
big(20000) = 1.5: wide%(200, 200) = 7
PRINT big(20000); wide%(200, 200); big(0)
```

```{.output}
 1.5  7  0
```

## Records {#records}

`TYPE` *name*
:   Begins the description of a record: a line with *field* `AS` *type* for each of its fields, up
    to `END TYPE`. A field is a number, a `STRING *` *n*, or a record of another `TYPE` above it. Arrays
    and strings without a length cannot be fields.

A variable or an array of the type is made with `DIM ... AS`. A field is written with a point. One record can be
assigned to another of the same type, whole.

```{.basic .run}
TYPE person
  who AS STRING * 8
  born AS INTEGER
END TYPE
DIM a AS person, them(2) AS person
a.who = "Ada": a.born = 1815
them(1) = a: them(2).born = 1906
PRINT them(1).who; them(1).born; them(2).born; LEN(a)
```

```{.output}
Ada      1815  1906  10
```

## Strings with a length {#fixed}

A `STRING *` *n* always has *n* characters. What is put into it is cut, or filled with
blanks. At first it has *n* characters with the code 0, which the terminal shows as blanks.

```{.basic .run}
DIM s AS STRING * 5
s = "ab": PRINT "["; s; "]"
s = "abcdefg": PRINT "["; s; "]"; LEN(s)
```

```{.output}
[ab   ]
[abcde] 5
```

## Data in the program {#data-statements}

`DATA` *value* [, ...]
:   Values for `READ`. They may be anywhere in the program. A string needs quotation marks only if it has a comma or
    a colon in it, or blanks at an end that count.

`READ` *variable* [, ...]
:   Gives the variables the next values. A value that is no number, for a variable that wants one,
    is error 2; if there are no more values, that is error 4.

`RESTORE` [*label*]
:   The next `READ` starts at the first `DATA` again, or at the first one from that line on.

```{.basic .run}
READ n%, who$, x: PRINT n%; who$; x
RESTORE more: READ a$, b$: PRINT a$; "|"; b$
READ c
DATA 5, "Lovelace, Ada", &HFF
more: DATA  no quotes  , ""
```

```{.output}
 5 Lovelace, Ada 255
no quotes|
Error in line 3: Out of DATA
```

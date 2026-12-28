# Values {#values}

A value is a text, a number, a date or true or false. A field has always the same type; a variable has that of its last value.

## Texts {#texts}

A text is between `"` and `"`, `'` and `'`, or `[` and `]`, so that it can have one of the other signs inside. It has at most 254 characters. `""` is the empty text.

```{.xbase .run}
? "It's", 'a "test"', [with "all" of 'them']
? len("")
```

```{.output}
It's a "test" with "all" of 'them'
         0
```

*text* `+` *text*
:   the first one and the second one.

*text* `-` *text*
:   the same, but the blanks at the end of the first one go to the end of the result.

*text* `$` *text*
:   is the first one somewhere in the second one? The second may be a memo of any length.

```{.xbase .run}
a = "New   "
? a + "York" + "!"
? a - "York" + "!"
? "ork" $ "New York", "ORK" $ "New York"
```

```{.output}
New   York!
NewYork   !
.T. .F.
```

Texts are compared letter by letter, in the order of the ASCII codes: digits, capitals, small letters. `=` is special: **it is true if the first one
begins with the second one**, and `<>` is the opposite. The others go by the same rule: `"abc" > "ab"` is false, as the two are equal. `SET EXACT ON` makes it compare all, but blanks at the end still do not count. `==` compares everything.

```{.xbase .run as="clipper"}
? "London" = "Lon", "Lon" = "London", "London" = "", "" = "London"
? "London" == "Lon", "Lon" == "Lon "
set exact on
? "London" = "Lon", "Lon" = "Lon  "
? "Abc" < "abc", "10" < "9", "a" < "ab"
```

```{.output}
.T. .F. .T. .F.
.F. .F.
.F. .T.
.T. .T. .T.
```

## Numbers {#numbers}

A number is written as `12`, `-3.5` or `.25`; there is no notation with a power of ten, and no commas. It has a value and a number of **decimals** that are shown.
Up to 9 digits it is kept as a decimal number, so 0.1 is exactly 0.1. A number that has more digits, or that is
the result of a division, a power or a root, is a `double` with 15 to 16 digits, up to 1e100.

| Operator | | decimals of the result |
|----|------------|-------------------------|
| `+` `-` | sum, difference | as many as the longer one of the two has |
| `*` | product | those of both together |
| `/` | quotient | `SET DECIMALS`, at first 2 |
| `**` or `^` | power | `SET DECIMALS` |
| `%` | remainder of a division | `SET DECIMALS` |

The value of a quotient has all its digits; only so many are shown.

```{.xbase .run}
? 1.5 + 2, 1.5 * 2.25, 7 / 2, 2 / 3
x = 2 / 3
? 2 ** 10, 2 ^ 0.5, x * 3, x * 3 = 2
```

```{.output}
         3.5          3.375          3.50          0.67
      1024.00          1.41          2.00 .T.
```

```{.xbase .run as="none"}
a = 17
? a % 5, -a % 5, a % -5
? 0.1 + 0.2 = 0.3
```

```{.output}
         2.00         -2.00          2.00
.T.
```

`?` shows a number at least 10 wide, with blanks in front, and its decimals behind that. How exactly is in section 3.8. `STR()` and `TRANSFORM()` show it as one wants it, `LTRIM(STR(n))` without blanks.

A result above 1e100 is an error, `Numeric overflow (data was lost).`; so is a division by zero.

```{.xbase .run .prompt}
? 1 / 0
? 10 ** 101
? 123456789 * 10
? 99999999999 + 0.5
```

```{.output}
Division by zero.
       ?
? 1 / 0
Numeric overflow (data was lost).
           ?
? 10 ** 101
1234567890
         99999999999.5
```

## Dates {#dates}

There is no way to write a date itself; `CTOD("12/26/86")` makes one from a text. A date is a day from the year 1 to 9999, or empty. `CTOD()` of something that is no day is the empty date, as in Clipper; dBASE III PLUS makes March 1 of February 29, 1987.

*date* `+` *number* / *date* `-` *number*
:   so many days later or earlier.

*date* `-` *date*
:   how many days are between them.

```{.xbase .run as="none"}
d = ctod("12/26/86")
? d, d + 7, d - 365
? d - ctod("01/01/86")
? ctod("02/29/87"), "is empty", ctod("02/29/87") + 30
? d < d + 1
```

```{.output}
12/26/86 01/02/87 12/26/85
       359
  /  /   is empty   /  /
.T.
```

How dates are shown and read is said by `SET DATE`, `SET CENTURY` and `SET EPOCH` (section 16.4). A year of two digits is one of 1900 to 1999 at first: **today's year must be written with four digits**,
or `SET EPOCH TO 1980` makes `26` mean 2026.

```{.xbase .run as="clipper"}
? ctod("12/26/26") - ctod("12/26/2026")
set century on
? ctod("12/26/26")
set epoch to 1980
? ctod("12/26/26")
```

```{.output}
    -36525
12/26/1926
12/26/2026
```

An empty date is smaller than all others. Added to, it stays empty.

## True and false {#logical}

`.T.` and `.F.`, or `.Y.` and `.N.`, in small letters as well. All comparisons give them.

`=`, `<>` or `#` or `!=`, `<`, `>`, `<=`, `>=`
:   compare two values of the same type. `.F.` is less than `.T.`

`.NOT.` or `!`, `.AND.`, `.OR.`
:   not, and, or. What stands behind `.AND.` and `.OR.` is only worked out if it is needed.

```{.xbase .run}
x = 0
? x = 0 .or. 10 / x > 1
? .not. x = 0, x <> 0, 1 <= 2 .and. 2 <= 3
? .y., .f.
```

```{.output}
.T.
.F. .F. .T.
.T. .F.
```

## What goes first {#precedence}

From the tightest on:

| | |
|--|----------------------|
| 1 | brackets, functions, `[ ]` |
| 2 | the signs `-` and `+` |
| 3 | `**`, `^` |
| 4 | `*`, `/`, `%` |
| 5 | `+`, `-` |
| 6 | `=`, `==`, `<>`, `#`, `!=`, `<`, `>`, `<=`, `>=`, `$` |
| 7 | `.NOT.`, `!` |
| 8 | `.AND.` |
| 9 | `.OR.` |

Those of one line of this table go from left to right.

```{.xbase .run}
? -2 ** 2, 2 ** 3 ** 2, 2 + 3 * 4
? .t. .or. .f. .and. .f.
```

```{.output}
         4.00         64.00         14
.T.
```

## Types that do not fit {#types-fit}

No type is made another one by itself: `"Age: " + 36` is an error, `"Age: " + STR(36, 2)` is right. Texts are made of other values by `STR()`, `DTOC()`, `DTOS()` and `TRANSFORM()`, the other way go
`VAL()` and `CTOD()`; `IIF(x, "yes", "no")` does it for `.T.` and `.F.`

```{.xbase .run .prompt}
? "Age: " + 36
? "Age: " + str(36, 2)
? type("36"), type("'36'"), type("36 + 'a'"), type("nosuch")
```

```{.output}
Data type mismatch.
              ?
? "Age: " + 36
Age: 36
N C UE U
```

## An expression's size {#expression-size}

Brackets, signs, functions and `.NOT.` can be 23 deep inside of each other. All expressions of a line together become codes, of which there are at most 900 bytes; a line of 511 characters
rarely has as many. `Expression is too complex.` says that it was too much of either.

## Showing values {#showing}

`?` [ *expression*, ... ]
:   begins a new line and writes the values, with a blank between two of them.

`??` *expression*, ...
:   goes on in the same line.

A text is written as it is, a date as `SET DATE` says, a logical value as `.T.` or `.F.` A number stands at the right of some places:

| Number | places | decimals |
|----------------------------|-----------|---------------------|
| a field, and a variable that got it | the field's | the field's |
| a constant | 10 in front of the point | as written |
| a sum or a difference | 10 | the larger number of the two |
| a product | 10 | those of both together |
| a division, `SQRT()` and the like | 10 | `SET DECIMALS`, 2 at the start |
| `DAY()`, `MONTH()`, `DOW()` | 3 | 0 |
| `VAL()` | as many as the text has | those of the text |

With more than ten digits in front of the point there are more places. These are Clipper's rules; dBASE III PLUS writes a constant without blanks in front of it.

```{.xbase .run as="clipper"}
use members
? 1, 12345678901, 1.50
? dues, dues + 1, dues * 1.5, dues / 3
? day(since), 2 ** 3, val("5.123")
?? "", name
set decimals to 4
? 1 / 3
```

```{.output}
         1  12345678901          1.50
 25.00         26.00         37.500          8.33
 10          8.00 5.123 Ada
         0.3333
```

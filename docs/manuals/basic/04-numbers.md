# Numbers and expressions {#numbers}

## The types {#types}

| Type | Values | Bytes |
|-----|------------------------------|---|
| INTEGER | -32768 to 32767 | 2 |
| LONG | -2147483648 to 2147483647 | 4 |
| SINGLE | up to 3.402823E+38, 7 digits | 4 |
| DOUBLE | up to 1.797693134862315D+308, 15 digits | 8 |

`INTEGER`, `LONG`, `SINGLE`, `DOUBLE`, `STRING`
:   These names of the types stand after `AS` (section 5.1); the last is that of texts (chapter 8).

INTEGERs are by far the fastest, and SINGLEs four times as fast as DOUBLEs. A
result that does not fit is error 6, `Overflow`, never a wrong number:

```{.basic .run}
PRINT 32766 + 1
PRINT 32767 + 1
```

```{.output}
 32767
Error in line 2: Overflow
```

## Writing numbers {#constants}

| Written | Type |
|-----------------|--------------------------|
| `5` | INTEGER |
| `40000` | LONG, since it is no INTEGER |
| `2.5`, `1E10` | SINGLE |
| `123456.789`, `1D10` | DOUBLE: more than 7 digits, or `D` for the exponent |
| `5%` `5&` `5!` `5#` | the type that the character says |
| `&HFF`, `&O17`, `&17` | hexadecimal and octal: INTEGER, or LONG if larger than `&HFFFF` |

`&H8000` to `&HFFFF` are negative INTEGERs; with an `&` at the end they are not.

```{.basic .run}
PRINT &HFF; &HFFFF; &HFFFF&; &O17; 1E3; 5D-1
```

```{.output}
 255 -1  65535  15  1000  .5
```

## Operators {#operators}

In this order, those further up first; from left to right among equals:

| Operator | |
|----------|------------------------------------|
| `^` | power |
| `-` `+` | sign |
| `*` `/` | |
| `\` | division of whole numbers |
| `MOD` | its remainder |
| `+` `-` | |
| `=` `<>` `<` `<=` `>` `>=` | comparisons |
| `NOT` | |
| `AND` | |
| `OR` | |
| `XOR` | |
| `EQV` | |
| `IMP` | |

```{.basic .run}
PRINT 2 + 3 * 4; (2 + 3) * 4; -2 ^ 2; 2 ^ 3 ^ 2; 2 ^ -1
PRINT 7 / 2; 7 \ 2; 7 MOD 3; -7 \ 2; -7 MOD 3
PRINT NOT 1 = 2; 1 = 1 = -1
```

```{.output}
 14  20 -4  64  .5
 3.5  3  1 -3 -1
-1 -1
```

- `/` and `^` always give a SINGLE or a DOUBLE.
- `\` and `MOD` first round both sides to whole numbers, so `7.5 \ 2` is 4. They go towards
  0: the remainder has the sign of the left side.
- A division by 0 is error 11. `0 / 0` is error 6.
- `0 ^ 0` is 1. A negative number to a power that is not whole is error 5, and so is
  0 to a negative one.

**The type of a result** is that of the larger type of the two sides. `32767 + 1` overflows since
both are INTEGERs; `32767& + 1` does not. A SINGLE with a LONG or a DOUBLE makes a DOUBLE.

```{.basic .run}
PRINT 32767& + 1; 200& * 200
PRINT 1 / 3; 1 / 3#; 100000 / 3
```

```{.output}
 32768  40000
 .3333333  .3333333333333333  33333.33333333334
```

## Comparisons and logic {#logic}

A comparison is -1 if it holds, and 0 if not. `IF`, `WHILE` and `UNTIL` take any
number but 0 for true. Strings are compared character by character, by their codes, so capitals come
before small letters; a string comes before a longer one that begins like it.

```{.basic .run}
PRINT 5 > 3; 5 < 3; "a" < "b"; "Z" < "a"; "ab" < "abc"
IF 5 THEN PRINT "true"
```

```{.output}
-1  0 -1 -1 -1
true
```

`NOT`, `AND`, `OR`, `XOR`, `EQV`, `IMP`
:   Work on each bit of INTEGERs or LONGs. Since -1 has all bits set, they combine comparisons
    as well. Both sides are always worked out.

| *a* | *b* | `AND` | `OR` | `XOR` | `EQV` | `IMP` |
|---|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 | 1 | 1 |
| 0 | 1 | 0 | 1 | 1 | 0 | 1 |
| 1 | 0 | 0 | 1 | 1 | 0 | 0 |
| 1 | 1 | 1 | 1 | 0 | 1 | 1 |

`MOD`
:   The remainder of a division, see above.

```{.basic .run}
PRINT 12 AND 10; 12 OR 10; 12 XOR 10; NOT 0; 12 EQV 10; 12 IMP 10
x = 5: PRINT x > 1 AND x < 9
```

```{.output}
 8  14  6 -1 -7 -5
-1
```

## Conversions {#conversions}

A number that goes into a variable gets that variable's type. To a whole number it is rounded, and
a half to the even side: 2.5 is 2, and 3.5 is 4. Between a number and a string there is no conversion but by
functions: that is a mistake which the compiler finds.

`CINT`(*x*), `CLNG`(*x*), `CSNG`(*x*), `CDBL`(*x*)
:   Make the number an INTEGER, LONG, SINGLE or DOUBLE.

`INT`(*x*), `FIX`(*x*)
:   The whole number below *x*, or without what follows the point. The type stays.

```{.basic .run}
a% = 2.5: b% = 3.5: PRINT a%; b%; CINT(-2.5); CLNG(70000.4)
PRINT INT(2.7); INT(-2.7); FIX(-2.7)
PRINT CDBL(1 / 3); CSNG(1 / 3#)
```

```{.output}
 2  4 -2  70000
 2 -3 -2
 .3333333333333333  .3333333
```

## How exact it is {#exact}

SINGLEs and DOUBLEs are IEEE's, as on a PC, and a variable holds the same bits as QBasic's. While
an expression is worked out, QBasic keeps 64 bits of every number; this BASIC keeps 32 for
SINGLEs, and rounds DOUBLEs after each operation. So the last digit of a long expression can differ
from QBasic's, seldom: in 25 of 7,200 random ones. An expression with a DOUBLE or a LONG in it
works with DOUBLEs throughout.

```{.basic .run .differs}
PRINT 1D-309 * 1D300
```

```{.output}
 1.000000000000002D-09
```

QBasic writes ` 9.99999999999997D-10`. Below 1E-38 and 1D-308 numbers have fewer digits, in both.

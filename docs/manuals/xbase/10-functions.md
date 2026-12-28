# Functions {#function-list}

A function has its arguments in brackets behind it, with commas between them; the brackets are there also if it has none. In this chapter *t* is a text, *n* a number, *d* a date and *x* any value. What is in [ ] may be left out.
Four letters are enough, as with commands: `SUBS(t, 1, 3)`.

Functions for tables are in sections 5.5, 6.1, 6.6, 7.4, 8.1, 8.2 and 8.3, those for programs in chapter 9, for screens in section 11.8, for memos in section 13.3, for the printer in section 14.1, and for locks in section 17.3.

## Texts {#f-texts}

`LEN(`*t*`)`
:   how many characters it has; of an array, how many elements or rows.

`SUBSTR(`*t*, *n* [, *count* ]`)`
:   the part from the *n*th character on, to the end or so many. If *n* is below 0 it counts from the end.

`LEFT(`*t*, *n*`)`, `RIGHT(`*t*, *n*`)`
:   the first or the last *n* characters.

`AT(`*t1*, *t2*`)`, `RAT(`*t1*, *t2*`)`
:   where *t1* is in *t2* for the first or the last time; 0 if it is not.

`TRIM(`*t*`)`, `RTRIM(`*t*`)`; `LTRIM(`*t*`)`; `ALLTRIM(`*t*`)`
:   without the blanks at the end; at the beginning; at both.

`UPPER(`*t*`)`, `LOWER(`*t*`)`
:   in capitals, in small letters.

`SPACE(`*n*`)`, `REPLICATE(`*t*, *n*`)`
:   *n* blanks; the text *n* times.

`STUFF(`*t*, *n*, *count*, *t2*`)`
:   takes *count* characters away from the *n*th on, and puts *t2* there.

`STRTRAN(`*t*, *what* [, *by* [, *from* [, *count* ]]]`)`
:   puts *by*, or nothing, for each *what*; from the *from*th one on, and only so many.

`PADL(`*x*, *n* [, *t* ]`)`, `PADR(`*x*, *n* [, *t* ]`)`, `PADC(`*x*, *n* [, *t* ]`)`
:   makes a text of exactly *n* characters, with blanks, or the first character of *t*, on the left, on the right, on both sides. A number or a date becomes a text first, without blanks. What is too long is cut at the end.

`ISALPHA(`*t*`)`, `ISDIGIT(`*t*`)`, `ISUPPER(`*t*`)`, `ISLOWER(`*t*`)`
:   is the first character a letter, a digit, a capital, a small letter?

`ASC(`*t*`)`, `CHR(`*n*`)`
:   the code of the first character; the character with this code.

```{.xbase .run as="clipper"}
t = "Color Computer"
? substr(t, 7), substr(t, 1, 5), substr(t, -3, 2), left(t, 3), right(t, 2)
? at("o", t), rat("o", t), at("x", t), len(t)
b = "  a b  "
? "/" + ltrim(b) + "/" + trim(b) + "/" + alltrim(b) + "/"
? stuff(t, 1, 5, "Colour"), strtran(t, "o", "0")
? strtran(t, "o", "0", 2, 1)
? padl(7, 3, "0"), "/" + padr("ab", 4) + "/", padc("ab", 6, "*")
? replicate("-=", 4) + "/" + space(3) + "/"
? isalpha(t), isdigit("7up"), isupper(t), islower(t), asc("A"), chr(66)
```

```{.output}
Computer Color te Col er
         2          8          0         14
/a b  /  a b/a b/
Colour Computer C0l0r C0mputer
Col0r Computer
007 /ab  / **ab**
-=-=-=-=/   /
.T. .T. .T. .F.         65 B
```

`substr(t, 0)` is the whole text. dBASE III PLUS has an error for 0 and for numbers below it.

## Numbers {#f-numbers}

`ABS(`*n*`)`
:   without its sign.

`INT(`*n*`)`
:   without its decimals: `INT(-1.7)` is -1.

`ROUND(`*n*, *decimals*`)`
:   rounded, a half away from zero. With decimals below 0 to tens, hundreds.

`MOD(`*n*, *m*`)`
:   what is left of *n* after a division by *m*. It has the sign of *m*, other than with `%`.

`MAX(`*x*, *y*`)`, `MIN(`*x*, *y*`)`
:   the larger, the smaller one of two numbers or dates.

`SQRT(`*n*`)`, `EXP(`*n*`)`, `LOG(`*n*`)`
:   the square root, *e* to the power of *n*, the natural logarithm. They show `SET DECIMALS` decimals.

```{.xbase .run as="clipper"}
? abs(-2.5), int(-1.7), round(2.345, 2), round(-0.5, 0), round(1250, -2)
? mod(17, 5), mod(-17, 5), max(3, 2.5), min(date(), date() + 1) = date()
? sqrt(2), exp(1), log(10)
set decimals to 5
? sqrt(2), exp(1), log(10)
```

```{.output}
         2.5         -1          2.35         -1       1300
         2.00          3.00          3 .T.
         1.41          2.72          2.30
         1.41421          2.71828          2.30259
```

## Numbers and texts {#f-str}

`STR(`*n* [, *width* [, *decimals* ]]`)`
:   the number as a text, at the right of so many places. Without decimals it is rounded to a whole one. If it does not fit it is stars. Without a width it is as `?` shows it.

`STRZERO(`*n* [, *width* [, *decimals* ]]`)`
:   the same with zeros in place of the blanks.

`VAL(`*t*`)`
:   the number at the beginning of the text; 0 if there is none.

`TRANSFORM(`*x*, *picture*`)`
:   the value as `@ ... SAY ... PICTURE` would show it (section 11.3).

```{.xbase .run as="clipper"}
? "/" + str(12.345, 8, 2) + "/" + str(12.5, 4) + "/" + str(1234, 3) + "/"
? "/" + str(12.345) + "/" + ltrim(str(12)) + "/" + strzero(-7, 5) + "/"
? val("12.50 dollars") + 1, val("x")
? transform(1234567.8, "@E 9,999,999.99"), transform("ada", "@!")
```

```{.output}
/   12.35/  13/***/
/        12.345/12/-0007/
        13.5000000000 0
1.234.567,80 ADA
```

## Dates and time {#f-dates}

`DATE()`, `TIME()`, `SECONDS()`
:   today; the time as a text, `12:30:59`; the seconds since midnight.

`CTOD(`*t*`)`, `DTOC(`*d*`)`
:   a date from a text, and a text from a date, as `SET DATE` says.

`DTOS(`*d*`)`
:   the date as a text `19861226`, whatever `SET DATE` says; that is what an index needs. Of an empty date it is 8 blanks.

`DAY(`*d*`)`, `MONTH(`*d*`)`, `YEAR(`*d*`)`
:   its parts, as numbers; 0 for an empty date.

`DOW(`*d*`)`, `CDOW(`*d*`)`, `CMONTH(`*d*`)`
:   the day of the week, 1 for Sunday; its name; the name of the month.

```{.xbase .run as="clipper"}
d = ctod("12/26/86")
? dtoc(d + 10), dtos(d), day(d), month(d), year(d)
? dow(d), cdow(d), cmonth(d)
? len(time()), "/" + dtos(ctod("")) + "/", dow(ctod(""))
```

```{.output}
01/05/87 19861226  26  12  1986
  6 Friday December
         8 /        /   0
```

## Any value {#f-any}

`IIF(`*condition*, *x*, *y*`)`, `IF(` ... `)`
:   *x* if it is true, else *y*. Only that one is worked out.

`TYPE(`*t*`)`
:   takes a text, that is an expression, and says what type its value has: `C`, `N`, `D`, `L`, `M`, `A` for an array; `U` if a variable in it is not there, `UE` if it has a mistake. No error is shown.

`EMPTY(`*x*`)`
:   is it 0, `.F.`, an empty date, or a text of blanks alone?

```{.xbase .run as="clipper"}
n = 0
? iif(n = 0, "none", 10 / n), type("n + 1"), type("m"), type("ctod('')")
? empty("  "), empty(n), empty(.f.), empty("x")
```

```{.output}
none N U D
.T. .T. .T. .F.
```

## The system {#f-system}

`FILE(`*t*`)`
:   is there a file with this whole name?

`OS()`, `VERSION()`
:   `NitrOS-9`, and `xBase 0.3` or a later number.

## Arrays {#f-arrays}

`LEN()` says how many elements an array has. In these functions *from* and *count* say which part is meant; without them it is all. An array of two dimensions counts as one row after another.

`AFILL(`*a*, *x* [, *from* [, *count* ]]`)`
:   gives elements the value.

`ASCAN(`*a*, *x* [, *from* [, *count* ]]`)`
:   where the value is; 0 if it is not there. Texts are compared as by `=`.

`ASORT(`*a* [, *from* [, *count* ]]`)`
:   sorts it, from low to high. Elements without a value go to the end.

`AINS(`*a*, *n*`)`, `ADEL(`*a*, *n*`)`
:   makes room at *n*: those behind it move up, and the last one is lost. Takes the *n*th out: those behind it move down, and the last one has no value then. The length stays.

`ACOPY(`*a*, *b* [, *from* [, *count* [, *to* ]]]`)`
:   copies elements into another array, there from *to* on.

`AFIELDS(`*names* [, *types* [, *widths* [, *decimals* ]]]`)`
:   puts what the fields of the table are into arrays that were made before, and gives their number.

```{.xbase .run as="clipper"}
declare a[5], b[5]
afill(a, 0)
a[1] = 30
a[2] = 10
a[3] = 20
asort(a, 1, 3)
ains(a, 1)
a[1] = 5
for i = 1 to 5
  ?? a[i]
next
? ascan(a, 20), ascan(a, 99)
adel(a, 1)
acopy(a, b, 1, 2, 3)
? a[1], b[3], b[4], type("b[1]"), type("a[5]")
use members
declare f[fcount()], t[fcount()], w[fcount()]
? afields(f, t, w), f[4], t[4], w[4]
```

```{.output}
         5        10        20        30         0
         3          0
        10         10         20 U U
         5 DUES N          6
```

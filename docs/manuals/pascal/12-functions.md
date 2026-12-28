# The functions that are there {#builtin}

## Arithmetic {#arith-functions}

`abs(`*x*`)`
:   *x* without its sign, of the same type.

`sqr(`*x*`)`
:   *x* times *x*, of the same type. Above 181 an integer is too large.

`sqrt(`*x*`)`
:   The square root, a real. *x* must not be negative.

`sin(`*x*`)`, `cos(`*x*`)`
:   *x* is an angle in radians: a half turn is 3.14159265358979.

`arctan(`*x*`)`
:   The angle whose tangent is *x*, from minus to plus a quarter turn. `4 * arctan(1)` is a half turn.

`exp(`*x*`)`, `ln(`*x*`)`
:   e to the power of *x*, and the natural logarithm, whose *x* must be above 0.

*x* may be an integer in all of them. The results are at most one unit of the last binary digit off.

```{.pascal .run}
var
   pi: real;
begin
   pi := 4 * arctan(1);
   writeln(pi:1:12, ' ', sin(pi / 6):1:6, ' ', cos(0):1:1);
   writeln(sqrt(2):1:6, ' ', exp(1):1:6, ' ', ln(10):1:6);
   writeln(sqr(-3):1, ' ', sqr(1.5):1:2, ' ', abs(-2.5):1:1);
   writeln('2 to the power of 0.5: ', exp(0.5 * ln(2)):1:6)
end.
```

```{.output}
3.141592653590 0.500000 1.0
1.414214 2.718282 2.302585
9 2.25 2.5
2 to the power of 0.5: 1.414214
```

## From real to integer {#transfer}

`trunc(`*x*`)`
:   Without its fraction: towards 0.

`round(`*x*`)`
:   The nearest integer; a half goes away from 0.

If the result is not an integer of this Pascal it is an error.

```{.pascal .run .differs}
begin
   writeln(trunc(2.9):3, trunc(-2.9):3, round(2.5):3, round(-2.5):3);
   writeln(round(4e4))
end.
```

```{.output}
  2 -2  3 -3
crun: line 3: round of a number too large
```

## Ordinals {#ordinals}

`ord(`*x*`)`
:   The number of an ordinal value: of a character, `false` 0 and `true` 1, the first of an enumeration 0. Of an integer it is that itself.

`chr(`*n*`)`
:   The character with this number, 0 to 255.

`succ(`*x*`)`, `pred(`*x*`)`
:   The next value, and the one before. If there is none it is an error.

`odd(`*n*`)`
:   Is the integer odd? A `boolean`.

```{.pascal .run}
type
   colour = (red, green, blue);
var
   c: colour;
begin
   writeln(ord('A'):1, chr(66):2, succ('a'):2, pred(10):3, odd(-3));
   c := red;
   writeln(ord(succ(c)):1);
   c := pred(c)
end.
```

```{.output}
65 B b  9 True
1
crun: line 9: value out of range
```

`eof` and `eoln` are in chapter 11.

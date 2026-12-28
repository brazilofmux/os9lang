# Mathematics: math.h, limits.h, float.h {#math}

## The functions {#math-functions}

All take a `double` and give one. A program that uses them, or a `double` at all, needs the file `crunlib` beside `crun`.

`sqrt(`*x*`)`, `pow(`*x*`,` *y*`)`
:   The square root, and *x* to the power of *y*. If *x* is negative, *y* must be a whole number.

`exp(`*x*`)`, `log(`*x*`)`, `log10(`*x*`)`
:   e to the power of *x*, and the logarithms with the base e and 10.

`sin(`*x*`)`, `cos(`*x*`)`, `tan(`*x*`)`
:   *x* is an angle in radians: a half turn is 3.14159265358979.

`asin(`*x*`)`, `acos(`*x*`)`, `atan(`*x*`)`, `atan2(`*y*`,` *x*`)`
:   The angles that belong to them. `atan2` is that of the point *x*, *y*, from minus to plus a half turn.

`sinh(`*x*`)`, `cosh(`*x*`)`, `tanh(`*x*`)`
:   The hyperbolic ones.

`floor(`*x*`)`, `ceil(`*x*`)`, `fabs(`*x*`)`
:   The next whole number below, or above, and the number without its sign.

`fmod(`*x*`,` *y*`)`
:   What is left of *x* when *y* is taken away as often as possible. It has the sign of *x*.

`modf(`*x*`,` *&whole*`)`
:   What is behind the point; the rest goes to the `double` *whole*.

`frexp(`*x*`,` *&n*`)`, `ldexp(`*x*`,` *n*`)`
:   *x* as a number from 0.5 to 1, times 2 to the power of *n*, an `int`; and *x* times 2 to the power of *n*.

```{.c .run}
double pi = 4 * atan(1.0), whole;
int n;

printf("%.12f %.6f %.6f\n", pi, sin(pi / 6), tan(pi / 4));
printf("%.6f %.6f %.6f %g\n", exp(1.0), log(10.0), sqrt(2.0), pow(2, 10));
printf("%g %g %g %g\n", floor(-2.5), ceil(-2.5), fabs(-2.5), fmod(-7, 3));
printf("%g ", modf(3.75, &whole));
printf("%g\n", whole);
printf("%g ", frexp(40.0, &n));
printf("%d %g\n", n, ldexp(0.625, 6));
```

```{.output}
3.141592653590 0.500000 1.000000
2.718282 2.302585 1.414214 1024
-3 -2 2.5 -1
0.75 3
0.625 6 40
```

In a test with 760 numbers all were as good as another computer's, but for the last one or two of the 53 bits.

## When it cannot be {#math-errors}

A function does not end the program. If its argument is not possible it gives 0, and `errno` is `EDOM`; if the result is too large it gives `HUGE_VAL`, with a `-` if it
is negative, and `errno` is `ERANGE`. A result that is too small is 0, and no error.

`HUGE_VAL`
:   The largest `double`, as there is no infinity.

```{.c .run .differs}
errno = 0;
printf("%g", sqrt(-1.0));
printf(" %d\n", errno == EDOM);
errno = 0;
printf("%d", exp(1000.0) == HUGE_VAL);
printf(" %d\n", errno == ERANGE);
```

```{.output}
0 1
1 1
```

But what an operator does with it may be too large in turn, and that ends the program: `2 * exp(1000.0)` does.

## How fast {#math-speed}

On a 6309, in milliseconds, with loading and storing the numbers:

| | `float` | `double` |
|-------|----|----|
| `x = y + z` | 0.5 | 1.6 |
| `x = y * z` | 0.7 | 2.6 |
| `x = y / z` | 1.1 | 3.5 |
| `x = sqrt(y)` | 8 | 7 |
| `x = sin(y)` | 12 | 11 |
| `x = exp(y)` | 15 | 14 |

`float` is worth it where there are no functions: these take a `double`, so a `float` is changed twice.

## limits.h {#limits-h}

`CHAR_BIT`, `CHAR_MIN`, `CHAR_MAX`, `SCHAR_MIN`, `SCHAR_MAX`, `UCHAR_MAX`
:   8; -128 and 127, twice; 255.

`SHRT_MIN`, `SHRT_MAX`, `USHRT_MAX`, `INT_MIN`, `INT_MAX`, `UINT_MAX`
:   -32768, 32767 and 65535, twice.

`LONG_MIN`, `LONG_MAX`, `ULONG_MAX`
:   -2147483648, 2147483647 and 4294967295.

`MB_LEN_MAX`
:   Always 1.

## float.h {#float-h}

`FLT_DIG`, `DBL_DIG`, `LDBL_DIG`
:   6, 15, 15: so many decimal digits are kept for certain.

`FLT_MAX`, `DBL_MAX`, `LDBL_MAX`
:   The largest: 3.40282e+38, 1.79769e+308.

`FLT_MIN`, `DBL_MIN`, `LDBL_MIN`
:   The smallest one above 0 with all its digits: 1.17549e-38, 2.22507e-308.

`FLT_EPSILON`, `DBL_EPSILON`, `LDBL_EPSILON`
:   The distance from 1 to the next number: 1.19209e-07, 2.22045e-16.

`FLT_RADIX`, `FLT_ROUNDS`, `FLT_MANT_DIG`, `DBL_MANT_DIG`, `LDBL_MANT_DIG`
:   2; 1, to the nearest; 24, 53 and 53 bits.

`FLT_MIN_EXP`, `FLT_MAX_EXP`, `FLT_MIN_10_EXP`, `FLT_MAX_10_EXP`
:   -125, 128, -37, 38: the exponents of 2 and of 10.

`DBL_MIN_EXP`, `DBL_MAX_EXP`, `DBL_MIN_10_EXP`, `DBL_MAX_10_EXP`
:   -1021, 1024, -307, 308.

`LDBL_MIN_EXP`, `LDBL_MAX_EXP`, `LDBL_MIN_10_EXP`, `LDBL_MAX_10_EXP`
:   The same as for `double`.

```{.c .run .differs}
printf("%d %d %u %ld\n", INT_MIN, INT_MAX, UINT_MAX, LONG_MAX);
printf("%g %g %g\n", FLT_MAX, DBL_MAX, DBL_EPSILON);
printf("%d %d\n", 1.0f + FLT_EPSILON > 1.0f, 1.0f + FLT_EPSILON / 2 > 1.0f);
```

```{.output}
-32768 32767 65535 2147483647
3.40282e+38 1.79769e+308 2.22045e-16
1 0
```

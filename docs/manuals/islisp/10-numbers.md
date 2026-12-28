# Numbers {#numbers}

Functions with numbers take integers and floats, also mixed, unless it is said that both must be integers. Anything else is a `<domain-error>`. If all arguments of `+`, `-`, `*`, `max` or `min` are integers, so is the result.
With a float among them, `+`, `-` and `*` give a float.

`(numberp` *object*`)`
:   `t` if it is a number.

`(integerp` *object*`)`, `(floatp` *object*`)`
:   `t` if it is an integer, or a float.

## Integers {#integers}

There is no size at which something overflows: integers are exact, up to some 3,850 figures. Then there is a `<storage-exhausted>` (section 23.1). Those from -16384 to 16383 need no memory and are the fastest.

```{.islisp .run .values}
(* 99999999999 99999999999)      ⇒ 9999999999800000000001
(expt 2 100)                     ⇒ 1267650600228229401496703205376
(defun factorial (n) (if (= n 0) 1 (* n (factorial (- n 1)))))
(factorial 25)                   ⇒ 15511210043330985984000000
```

`(div` *a* *b*`)`
:   The quotient of two integers, rounded down: the largest integer that is not above it. If *b* is 0, that is a `<division-by-zero>`.

`(mod` *a* *b*`)`
:   What is left then, `(- a (* (div a b) b))`. It has the sign of *b*.

`(gcd` *a* *b*`)`
:   The greatest common divisor of two integers, never below 0.

`(lcm` *a* *b*`)`
:   The least common multiple, never below 0.

`(isqrt` *n*`)`
:   The largest integer whose square is not above the integer *n*, which must not be below 0.

```{.islisp .run .values}
(list (div 7 2) (mod 7 2))       ⇒ (3 1)
(list (div -7 2) (mod -7 2))     ⇒ (-4 1)
(list (div 7 -2) (mod 7 -2))     ⇒ (-4 -1)
(div 7 0)                        ⇒ error: division by zero
(mod 7.0 2)                      ⇒ error: not an integer: 7.0
(list (gcd 12 -18) (gcd 0 0))    ⇒ (6 0)
(list (lcm 4 6) (lcm 0 5))       ⇒ (12 0)
(isqrt 17)                       ⇒ 4
```

## Floats {#floats}

A float has 64 bits, as IEEE 754 has them: some 16 figures. There is no infinity and no "not a number": what would be too large is a `<floating-point-overflow>`. What is too small for a float becomes `0.0` without an error. There is no -0.0 either.

`*pi*`
:   3.141592653589793

`*most-positive-float*`, `*most-negative-float*`
:   The largest float there is, and the same below 0.

```{.islisp .run .values}
*most-positive-float*            ⇒ 1.7976931348623157e308
(* *most-positive-float* 2)      ⇒ error: a float is too large
(+ 0.1 0.2)                      ⇒ 0.30000000000000004
1e-310                           ⇒ 1.0e-310
```

```{.islisp .run .values .differs}
(* 1e-200 1e-200)                ⇒ 0.0
(- 0.0)                          ⇒ 0.0
```

`(float` *x*`)`
:   The number as a float: the nearest to it. A float is returned as it is.

`(floor` *x*`)`
:   The largest integer that is not above *x*.

`(ceiling` *x*`)`
:   The smallest that is not below it.

`(truncate` *x*`)`
:   The nearest to *x* in the direction of 0.

`(round` *x*`)`
:   The nearest integer; if *x* is in the middle between two, the even one.

```{.islisp .run .values}
(list (floor 2.5) (ceiling 2.5) (truncate 2.5) (round 2.5))     ⇒ (2 3 2 2)
(list (floor -2.5) (ceiling -2.5))    ⇒ (-3 -2)
(list (truncate -2.5) (round -2.5))   ⇒ (-2 -2)
(round 3.5)                      ⇒ 4
(float 3)                        ⇒ 3.0
```

## Comparing {#compare}

`(=` *a* *b*`)`
:   `t` if two numbers have the same value, whatever their classes.

`(/=` *a* *b*`)`
:   `t` if they do not.

`(<` *a* *b*`)`, `(>` *a* *b*`)`, `(<=` *a* *b*`)`, `(>=` *a* *b*`)`
:   `t` if *a* is less than *b*, more, not more, or not less.

These take exactly two arguments. An integer and a float are compared as they are, without rounding:

```{.islisp .run .values}
(list (= 2 2.0) (/= 2 2.0) (< 1 1.5))    ⇒ (t nil t)
(< 1 2 3)        ⇒ error: a wrong number of arguments for: #<function <>
```

```{.islisp .run .values .differs}
(= 9007199254740993 9007199254740992.0)  ⇒ nil
```

`(max` *x* ...`)`, `(min` *x* ...`)`
:   The largest or the smallest of one or more numbers, as it was given. If an integer and a float are equal, that is the first of the two.

```{.islisp .run .values}
(max 3 9 4)                      ⇒ 9
(list (max 1 2.5) (max 3 2.5))   ⇒ (2.5 3)
(list (max 2 2.0) (max 2.0 2))   ⇒ (2 2.0)
```

## Arithmetic {#arithmetic}

`(+` *x* ...`)`
:   The sum of any number of numbers; of none, 0.

`(*` *x* ...`)`
:   The product; of none, 1.

`(-` *x* *y* ...`)`
:   *x* less all the others. With only one argument it is that with the other sign.

`(quotient` *x* *y* ...`)`
:   *x* divided by all the others, one after the other. The quotient of two integers is an integer if there is no rest, or else a float. A 0 to divide by, or 0.0, is a `<division-by-zero>`.

`(reciprocal` *x*`)`
:   `(quotient 1` *x*`)`.

`(abs` *x*`)`
:   The number without its sign.

```{.islisp .run .values}
(list (+) (*) (+ 1 2 3) (- 10 1 2) (- 5))   ⇒ (0 1 6 7 -5)
(list (+ 1 2.0) (* 2 0.5))       ⇒ (3.0 1.0)
(list (quotient 10 5) (quotient 10 4))      ⇒ (2 2.5)
(quotient 100 5 2)               ⇒ 10
(quotient 1 0.0)                 ⇒ error: division by zero
(list (reciprocal 4) (reciprocal -1))       ⇒ (0.25 -1)
(list (abs -5) (abs -5.5))       ⇒ (5 5.5)
(+ 1 'one)                       ⇒ error: not a number: one
```

## Powers and other functions {#mathfunctions}

`(expt` *x* *y*`)`
:   *x* to the power *y*. If *x* is an integer and *y* one that is not below 0, the result is exact, an integer. *y* must be above 0 if *x* is 0, except that `(expt` *x* `0)` is 1, or 1.0 for a float;
    and an integer if *x* is below 0. Else that is a `<domain-error>`.

`(sqrt` *x*`)`
:   The square root of a number that is not below 0. That of an integer is an integer if there is one.

`(exp` *x*`)`
:   *e* to the power *x*, a float.

`(log` *x*`)`
:   The natural logarithm of a number above 0, a float.

```{.islisp .run .values}
(expt 3 40)                      ⇒ 12157665459056928801
(list (expt 2 -1) (expt 2.0 3))  ⇒ (0.5 8.0)
(list (expt 0 0) (expt 2 0.5))   ⇒ (1 1.4142135623730951)
(list (sqrt 16) (sqrt 16.0) (sqrt 2))        ⇒ (4 4.0 1.4142135623730951)
(sqrt -1)                        ⇒ error: there is no result for: -1
(list (exp 1) (log 1))           ⇒ (2.718281828459045 0.0)
(exp 1000)                       ⇒ error: a float is too large
```

`(sin` *x*`)`, `(cos` *x*`)`, `(tan` *x*`)`
:   Of an angle, where 2π is a whole turn.

`(atan` *x*`)`
:   The angle, between -π/2 and π/2, whose tangent is *x*.

`(atan2` *y* *x*`)`
:   The angle of the point (*x*, *y*), above -π and up to π. For the point (0, 0) there is none: this is a `<domain-error>`.

`(sinh` *x*`)`, `(cosh` *x*`)`, `(tanh` *x*`)`
:   The hyperbolic functions.

`(atanh` *x*`)`
:   The inverse of `tanh`, for *x* between -1 and 1, without these two.

All of these give floats:

```{.islisp .run .values}
(list (sin 0) (cos 0))           ⇒ (0.0 1.0)
(sin (quotient *pi* 6))          ⇒ 0.49999999999999994
(* 4 (atan 1))                   ⇒ 3.141592653589793
(list (atan2 1 0) (atan2 0 -1))  ⇒ (1.5707963267948966 3.141592653589793)
(list (tanh 0) (cosh 0) (atanh 0.5))      ⇒ (0.0 1.0 0.5493061443340549)
```

```{.islisp .run .values .differs}
(atan2 0 0)                      ⇒ error: there is no result for: 0
```

The last figure or two of such a result can differ from other computers.

## Numbers from strings {#parsenumber}

`(parse-number` *string*`)`
:   The number that is written in the string. It must be one as in a program (section 3.3), with nothing before or behind, or else that is a `<parse-error>`.

```{.islisp .run .values}
(list (parse-number "-12") (parse-number "#xff") (parse-number "1.5e3"))
                                 ⇒ (-12 255 1500.0)
(parse-number " 12")             ⇒ error: not the text of a number: " 12"
```

```{.islisp .run .values .differs}
(parse-number ".5")              ⇒ error: not the text of a number: ".5"
```

The other direction is `(convert` *number* `<string>)`, or `format` with a string stream (section 17.4).

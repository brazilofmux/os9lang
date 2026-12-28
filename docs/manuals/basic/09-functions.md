# Mathematics {#mathematics}

`ABS`(*x*)
:   The number without its sign.

`SGN`(*x*)
:   -1, 0 or 1, as it is negative, 0 or positive.

`SQR`(*x*)
:   The square root. Of a negative number: error 5.

`SIN`(*x*), `COS`(*x*), `TAN`(*x*), `ATN`(*x*)
:   Sine, cosine and tangent of an angle, and the angle for a tangent. Angles are in radians: 180
    degrees are pi, which is `4 * ATN(1#)`.

`EXP`(*x*), `LOG`(*x*)
:   e to the power *x*, and the natural logarithm, which for 0 and less is error 5. `LOG(x) / LOG(10)` is that
    to the base 10.

They give a SINGLE for an INTEGER or a SINGLE, and a DOUBLE for a LONG or a DOUBLE.

```{.basic .run}
PRINT SQR(2); SQR(2#); SIN(1); COS(1); ATN(1) * 4; ATN(1#) * 4
PRINT EXP(1); LOG(10); TAN(.5); SGN(-3); ABS(-2.5)
```

```{.output}
 1.414214  1.414213562373095  .841471  .5403023  3.141593  3.141592653589793
 2.718282  2.302585  .5463025 -1  2.5
```

## Chance {#random}

`RND` [(*x*)]
:   The next random number, a SINGLE from 0 to less than 1. With *x* = 0 it is the last one again. A negative *x*
    starts a new row, always the same one for this *x*, and gives its first number.

`RANDOMIZE` [*x*]
:   Starts a new row, that of the number *x*. `RANDOMIZE TIMER` makes it a different one each time. Without a number
    the program asks for one.

The numbers are QBasic's, one by one, so that a game with the same start goes the same way:

```{.basic .run}
PRINT RND; RND; RND(0)
RANDOMIZE 5: PRINT RND
PRINT INT(RND * 6) + 1; "to 6"
```

```{.output}
 .7055475  .533424  .533424
 2.260333E-02
 2 to 6
```

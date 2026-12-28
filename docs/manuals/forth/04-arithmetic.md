# The stack and arithmetic {#arithmetic}

## Moving values {#stack-words}

`DUP` ( x -- x x )
:   Copies the top.

`?DUP` ( x -- 0 | x x )
:   Copies it unless it is 0.

`DROP` ( x -- )
:   Removes it.

`SWAP` ( x1 x2 -- x2 x1 )
:   Exchanges the two on top.

`OVER` ( x1 x2 -- x1 x2 x1 )
:   Copies the second.

`ROT` ( x1 x2 x3 -- x2 x3 x1 )
:   Brings the third to the top.

`NIP` ( x1 x2 -- x2 )
:   Removes the second.

`TUCK` ( x1 x2 -- x2 x1 x2 )
:   Puts a copy of the top under the second.

`PICK` ( xu ... x0 u -- xu ... x0 xu )
:   Copies one from further down: `0 PICK` is `DUP`, `1 PICK` is `OVER`.

`ROLL` ( xu ... x0 u -- xu-1 ... x0 xu )
:   Brings it to the top: `1 ROLL` is `SWAP`, `2 ROLL` is `ROT`. It takes
    longer the deeper it goes.

`2DUP` ( x1 x2 -- x1 x2 x1 x2 ), `2DROP` ( x1 x2 -- )
:   The same for two cells, or for a double number.

`2SWAP` ( x1 x2 x3 x4 -- x3 x4 x1 x2 )
:   Exchanges two pairs.

`2OVER` ( x1 x2 x3 x4 -- x1 x2 x3 x4 x1 x2 )
:   Copies the second pair.

`DEPTH` ( -- n )
:   How many cells are on the stack, without this one.

`.S` ( -- )
:   Writes all of the stack, the top at the right, and leaves it as it is.

```{.forth .run}
1 2 3 .S
ROT .S
TUCK .S
2 PICK .S DEPTH .
```

```{.output}
1 2 3
2 3 1
2 1 3 1
2 1 3 1 1 5
```

```{.forth .run .hidden}
: MANY 110 0 DO I LOOP ; MANY DEPTH .
: SUM 109 0 DO + LOOP ; SUM . DEPTH .
1 2 3 4 5 3 PICK . 3 ROLL .S
30000 30000 + . 7 2 - . -32768 ABS DUP . U. 20000 19 * 100 / .
1 16 LSHIFT . -1 16 RSHIFT .
5 0 MOD
5 0 /MOD
1 1 0 */
1. 0 FM/MOD
1. 0 UM/MOD
```

```{.output}
110
5995 0
2 1 3 4 5 2
-5536 5 -32768 32768 -132
0 0
? error -10
? error -10
? error -10
? error -10
? error -10
```

The stack has room for more than 100 cells. Nothing checks that. A
program that puts more there runs into the return stack.

**The return stack** holds where each word goes back to, and what `DO`
loops count. Inside a definition a value may be put there for a while. It
must be gone before the definition ends, and a `DO` loop must not come
between.

`>R` ( x -- ) ( R: -- x )
:   Moves the top to the return stack.

`R>` ( -- x ) ( R: x -- )
:   Moves it back.

`R@` ( -- x ) ( R: x -- x )
:   Copies it back.

`2>R` ( x1 x2 -- ), `2R>` ( -- x1 x2 ), `2R@` ( -- x1 x2 )
:   The same with two cells, which stay in their order.

```{.forth .run}
: SUM-AND-DIFFERENCE ( n1 n2 -- n3 n4 ) 2DUP + >R - R> SWAP ;
10 3 SUM-AND-DIFFERENCE . .
```

```{.output}
7 13
```

## Whole numbers {#integers}

All results have 16 bits. What does not fit is cut off, without an error:
`30000 30000 +` is -5536.

`+` `-` `*` ( n1 n2 -- n3 )
:   Add, subtract, multiply. `7 2 -` is 5.

`/` ( n1 n2 -- n3 )
:   Divides, and drops the fraction.

`MOD` ( n1 n2 -- n3 )
:   The remainder.

`/MOD` ( n1 n2 -- remainder quotient )
:   Both at once.

`1+` `1-` ( n1 -- n2 )
:   Add and subtract 1.

`2*` `2/` ( n1 -- n2 )
:   Shift by one bit. The sign stays, and `2/` rounds down.

`NEGATE` ( n1 -- n2 )
:   Changes the sign.

`ABS` ( n -- u )
:   Without the sign. For -32768 that is 32768, which `.` writes as -32768.

`MIN` `MAX` ( n1 n2 -- n3 )
:   The smaller, and the larger.

**Division** goes towards zero, so the remainder has the sign of the
first number. The standard allows this and the other way, rounding down,
which `FM/MOD` does. The two differ only when exactly one number is
negative and something remains. `2/` always rounds down:

```{.forth .run}
7 2 /MOD . .
-7 2 /MOD . .
-7 2/ .
-7 S>D 2 FM/MOD . .
```

```{.output}
3 1
-3 -1
-4
-4 1
```

A division by zero is error -10.

## Scaling, and double numbers {#scaling}

A product of two cells has 32 bits, and these words do not lose any of
them on the way:

`*/` ( n1 n2 n3 -- n4 )
:   n1 times n2, divided by n3. The product has 32 bits.

`*/MOD` ( n1 n2 n3 -- remainder quotient )
:   The same with the remainder.

That is how to calculate with fractions: 355/113 is pi, to six decimals.
Money is best kept in cents.

```{.forth .run}
: CIRCUMFERENCE ( diameter -- n ) 355 113 */ ;
1000 CIRCUMFERENCE .
: PERCENT ( n1 n2 -- n3 ) 100 */ ;
20000 19 PERCENT .
```

```{.output}
3141
3800
```

`20000 19 * 100 /` would be wrong, since the product does not fit.

`M*` ( n1 n2 -- d ), `UM*` ( u1 u2 -- ud )
:   Multiply two cells to a double number, with and without signs.

`UM/MOD` ( ud u1 -- u2 u3 )
:   Divides a double number by a cell: remainder and quotient, without
    signs. If the quotient does not fit into a cell, both are
    meaningless; that is no error.

`SM/REM` ( d n1 -- n2 n3 )
:   The same with signs, towards zero.

`FM/MOD` ( d n1 -- n2 n3 )
:   With signs, rounding down: the remainder has the sign of n1.

`S>D` ( n -- d )
:   Makes a cell a double number.

`D+` `D-` ( d1 d2 -- d3 )
:   Add and subtract double numbers.

`DNEGATE` ( d1 -- d2 ), `DABS` ( d -- ud )
:   Change the sign, and remove it.

```{.forth .run}
1000 1000 M* D.
100000. 7 UM/MOD . .
1. 2. D- D.
```

```{.output}
1000000
14285 5
-1
```

The rest of the double-number words is in `double.f`, chapter 10.

## Bits {#bits}

`AND` `OR` `XOR` ( x1 x2 -- x3 )
:   Bit by bit.

`INVERT` ( x1 -- x2 )
:   Turns every bit round.

`LSHIFT` `RSHIFT` ( x1 u -- x2 )
:   Shift by u bits; zeros come in. For 16 bits or more all is 0.

```{.forth .run}
%1100 %1010 AND . %1100 %1010 OR . %1100 %1010 XOR .
0 INVERT . 1 15 LSHIFT U. -1 12 RSHIFT .
```

```{.output}
8 14 6
-1 32768 15
```

## Comparing {#comparing}

These leave a flag: -1 for true, 0 for false. Every bit of -1 is set, so
`AND`, `OR` and `INVERT` work on flags as well.

`=` `<>` ( x1 x2 -- flag )
:   Equal; not equal.

`<` `>` ( n1 n2 -- flag )
:   Less; greater. With signs.

`U<` `U>` ( u1 u2 -- flag )
:   The same without signs. Use them for addresses.

`0=` `0<>` `0<` `0>` ( n -- flag )
:   Compare with 0. `0=` also turns a flag round.

`WITHIN` ( n1 n2 n3 -- flag )
:   True if n1 is at least n2 and less than n3.

`TRUE` ( -- -1 ), `FALSE` ( -- 0 )
:   The two flags.

```{.forth .run}
3 4 < . -1 1 < . -1 1 U< .
5 1 6 WITHIN . 6 1 6 WITHIN .
0 0= . 5 0<> .
```

```{.output}
-1 -1 0
-1 0
-1 -1
```

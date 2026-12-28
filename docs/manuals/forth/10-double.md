# Double numbers {#double}

A double number has 32 bits: -2147483648 to 2147483647, or 0 to 4294967295
without a sign. A number with a point at its end is one (section 3.2).
`D+`, `D-`, `DNEGATE`, `DABS`, `D.`, `D.R`, `2VARIABLE`, `2CONSTANT` and the
words of section 4.3 are always there. All others need:

```
INCLUDE double.f
```

`D=` `D<` ( d1 d2 -- flag ), `DU<` ( ud1 ud2 -- flag )
:   Compare, the last one without signs.

`D0=` `D0<` ( d -- flag )
:   Compare with 0.

`DMAX` `DMIN` ( d1 d2 -- d3 )
:   The larger, and the smaller.

`D2*` `D2/` ( d1 -- d2 )
:   Shift by one bit. The sign stays, and `D2/` rounds down.

`D>S` ( d -- n )
:   The lower cell. If the number does not fit there, higher bits are lost.

`M+` ( d1 n -- d2 )
:   Adds a cell.

`M*/` ( d1 n1 n2 -- d2 )
:   d1 times n1, divided by n2, which must be greater than 0. The product
    has 48 bits. Like `/` it goes towards zero.

`2ROT` ( d1 d2 d3 -- d2 d3 d1 )
:   Brings the third pair to the top.

`2LITERAL` ( x1 x2 -- )
:   In a definition: puts both numbers into it.

`2VALUE` ( x1 x2 "name" -- )
:   A `VALUE` with two cells. After `INCLUDE double.f`, `TO` works on both
    kinds.

```{.forth .run with="double.f"}
2000000. 355 113 M*/ D.
100000. 99999. D< . -1. 1. D< . -1. 1. DU< .
70000. 5 M+ D. -7. D2/ D.
70000. 2VALUE POPULATION
POPULATION 1200 M+ TO POPULATION  POPULATION D.
```

```{.output}
6283185
0 -1 0
70005 -4
71200
```

```{.forth .run .hidden with="double.f"}
1. 1. D= . 1. 2. D= . 0. D0= . -1. D0< . 0. D0< .
5. -5. DMAX D. 5. -5. DMIN D. 3. D2* D. 70000. D>S . -5. D>S .
1. 2. 3. 2ROT D. D. D.
: T [ 70000. ] 2LITERAL D. ; T : U 5. TO P ;
1. 2VALUE P 3 VALUE Q : U 5. TO P 6 TO Q ; U P D. Q .
-7. 1 2 M*/ D. 1. 1 0 M*/
2147483647. D. -2147483648. D. 2147483647. 1. D+ D. 65535. D.
```

```{.output}
-1 0 -1 -1 0
5 -5 6 4464 -5
1 3 2
70000 P ? error -13
5 6
-3 ? error -10
2147483647 -2147483648 -2147483648 65535
```

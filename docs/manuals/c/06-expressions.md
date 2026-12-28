# Expressions {#expressions}

## The operators {#operators}

Those further up bind more strongly:

```
x[n]   f(x)   x.y   x->y   x++   x--                       from the left
++x  --x  +x  -x  !x  ~x  *x  &x  sizeof  (type)           from the right
*   /   %                                                  from the left
+   -                                                      from the left
<<   >>                                                    from the left
<   <=   >   >=                                            from the left
==   !=                                                    from the left
&                                                          from the left
^                                                          from the left
|                                                          from the left
&&                                                         from the left
||                                                         from the left
? :                                                        from the right
=  +=  -=  *=  /=  %=  <<=  >>=  &=  ^=  |=                from the right
,                                                          from the left
```

`==` binds more strongly than `&`, which is often forgotten:

```{.c .run}
printf("%d %d\n", 6 & 2 == 2, (6 & 2) == 2);
printf("%d %d\n", 1 << 2 + 1, 10 - 4 - 3);
```

```{.output}
0 1
8 3
```

**The order** in which the parts of an expression are worked out is only certain for `&&`, `||`, `? :` and `,`, as in every
C. Here the arguments of a function are worked out from the last to the first. What depends on that,
such as `f(i++, i++)`, may be otherwise with other compilers, or in native code.

## Arithmetic {#arithmetic}

*a* `*` *b*, *a* `/` *b*, *a* `%` *b*
:   Product, quotient, and what is left. Whole numbers are divided towards 0, so `%` has the sign of *a*.
    Division by zero ends the program.

*a* `+` *b*, *a* `-` *b*, `-`*a*, `+`*a*
:   As one would think. For pointers see section 6.5.

```{.c .run}
printf("%d %d %d %d\n", 7 / 2, -7 / 2, -7 % 2, 7 % -2);
printf("%g %g\n", 7 / 2.0, 7 / 2 * 1.0);
```

```{.output}
3 -3 -1 1
3.5 3
```

`++`*a*, *a*`++`, `--`*a*, *a*`--`
:   Add 1 to a variable, or take 1 away. The value is the new one if the operator stands in front, else the one before.

```{.c .run}
int n = 5, m;

m = n++ * 2;
printf("%d %d\n", m, n);
m = --n * 2;
printf("%d %d\n", m, n);
```

```{.output}
10 6
10 5
```

## Bits {#bits}

*a* `&` *b*, *a* `|` *b*, *a* `^` *b*, `~`*a*
:   Of each bit: and, or, one but not both, the opposite.

*a* `<<` *n*, *a* `>>` *n*
:   Shift the bits of *a* by *n* places. To the right, a signed number keeps its sign: -5 `>>` 1 is -3. The type is that of *a*.
    *n* must be from 0 to 15, or to 31 for a `long`; the standard does not say what happens otherwise.

```{.c .run .differs}
printf("%x %x %x %x\n", 0x0ff0 & 0x3c3c, 0x0f00 | 0xff, 5 ^ 1, ~5);
printf("%d %d %u\n", 3 << 4, -5 >> 1, 0xfffbu >> 1);
printf("%ld %d\n", 1L << 20, 1 << 15);
```

```{.output}
c30 fff 4 fffa
48 -3 32765
1048576 -32768
```

## Comparing, and logic {#logic}

*a* `==` *b*, *a* `!=` *b*, *a* `<` *b*, *a* `<=` *b*, *a* `>` *b*, *a* `>=` *b*
:   1 if it is so, else 0; both `int`.

`!`*a*, *a* `&&` *b*, *a* `||` *b*
:   Not, and, or. Anything but 0 counts as true. *b* is only worked out if it matters.

*a* `?` *b* `:` *c*
:   *b* if *a* is not 0, else *c*. Only one of the two is worked out.

```{.c .run}
int n = 0;

printf("%d %d %d\n", 3 > 2, 3 > 2 > 1, !5);
if (n != 0 && 10 / n > 1) puts("no");
printf("%s\n", n ? "not zero" : "zero");
```

```{.output}
1 0 0
zero
```

## Pointers {#pointers}

`&`*a*, `*`*p*
:   The address of a variable or function; and what is at an address.

*p*`[`*n*`]`
:   The same as `*(`*p* `+` *n*`)`.

*s*`.`*field*, *p*`->`*field*
:   A field of a struct, and of the struct to which *p* points.

An array, but for `sizeof` and `&`, is the address of its first element. *p* `+` *n* is the address *n* elements further;
two pointers into the same array can be subtracted, which gives the number of elements between, an `int`, and compared with `<`
and the like. A pointer can be compared with 0, or `NULL`: this is never the address of anything.

```{.c .run}
int a[5] = { 10, 20, 30, 40, 50 }, *p = a, *q = &a[4];

p += 2;
printf("%d %d %d\n", *p, p[1], (int)(q - p));
p++;
printf("%d %d\n", *p, p[-2]);
printf("%d %d\n", 1[a], q > p);
```

```{.output}
30 40 2
40 20
20 1
```

```{.c .run}
int n = 5;

n->x = 1;
```

```{.output}
c1: line 3: this is not a struct
```

Nothing checks a pointer when it is used, unless the program was compiled with `-g`: chapter 17.
What is written through a null pointer goes to the memory where `crun` has its own variables.

## Assignment {#assignment}

*a* `=` *b*
:   Gives *a* the value of *b*, changed to the type of *a*. That is also the value of the expression.

*a* `+=` *b*
:   The same as *a* `=` *a* `+` *b*, but *a* is worked out once. So with `*=` `/=` `%=` `-=` `<<=` `>>=` `&=` `^=` `|=`.

```{.c .run}
int a, b, v[3] = { 1, 2, 3 }, *p = v;
char c;

a = b = 7;
a *= b + 1;
*p++ += 10;
printf("%d %d %d\n", a, v[0], *p);
printf("%d\n", (c = 300));
```

```{.output}
56 11 2
44
```

## The others {#others}

`sizeof` *a*, `sizeof(`*type*`)`
:   How many bytes it has, an `unsigned`. *a* itself is not worked out.

`(`*type*`)` *a*
:   A *cast*: *a* as that type. Between pointers and `float` or `double` there is none, and a struct cannot be cast.

*a* `,` *b*
:   Works out *a*, then *b*, whose value it has.

```{.c .run .differs}
char s[20];
int i, j, n = 1;

printf("%d %d\n", (int)sizeof s, (int)sizeof(n = 5));
for (i = 0, j = 9; i < j; i++, j--) ;
printf("%d %d %d\n", i, j, n);
printf("%d\n", (int)sizeof(struct { char c; long l; }));
```

```{.output}
20 2
5 4 1
5
```

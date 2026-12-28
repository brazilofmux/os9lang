# Types {#types}

## The basic types {#basic}

| Type | Bytes | From | To |
|-------------|--|-------|-------|
| `char`, `signed char` | 1 | -128 | 127 |
| `unsigned char` | 1 | 0 | 255 |
| `short`, `int`, `enum` | 2 | -32768 | 32767 |
| `unsigned`, `unsigned short` | 2 | 0 | 65535 |
| `long` | 4 | -2147483648 | 2147483647 |
| `unsigned long` | 4 | 0 | 4294967295 |
| `float` | 4 | 6 digits | about 3.4e38 |
| `double`, `long double` | 8 | 15 digits | about 1.8e308 |
| a pointer | 2 | | |

`char`, `short`, `int`, `long`, `signed`, `unsigned`, `float`, `double`, `void`
:   The words of which these types are made.

`limits.h` and `float.h` have these numbers as names (sections 13.4 and 13.5). The highest byte of a number comes first in
memory, as the 6809 has it.

```{.c .run .differs}
printf("%d %d %d %d\n", (int)sizeof(char), (int)sizeof(int),
    (int)sizeof(long), (int)sizeof(char *));
printf("%d %d\n", INT_MAX, INT_MIN);
{
    union { long l; unsigned char c[4]; } u;

    u.l = 0x01020304;
    printf("%d %d\n", u.c[0], u.c[3]);
}
```

```{.output}
1 2 4 2
32767 -32768
1 4
```

The words of a type can stand in any order, and `int` can be left out if there is another one: `unsigned`,
`long unsigned int` and `short` are complete. Words that do not go together are refused:

```{.c .run}
unsigned float x;
```

```{.output}
c1: line 1: these words cannot be together
```

`void` is no value at all: the result of a function that has none, and `void *` a pointer to anything.

## Numbers that do not fit {#overflow}

A sum, difference or product of `unsigned` or `unsigned long` that does not fit loses its upper bits, as the standard wants.
Signed ones do the same here, without a word; the standard promises nothing for them. With `-g`
an `int` that overflows ends the program (section 17.3).

```{.c .run .differs}
unsigned u = 65535;
int i = 32767;

u++;
i++;
printf("%u %d\n", u, i);
```

```{.output}
0 -32768
```

**`int` is small.** A product of two of them overflows soon. One of the two must be made a `long` before:

```{.c .run .differs}
int hours = 24;

printf("%ld ", (long)(hours * 3600));
printf("%ld\n", hours * 3600L);
```

```{.output}
20864 86400
```

`float` and `double` have the form of IEEE 754, and each result of `+ - * /` is rounded to the nearest number, as that
wants. But there is no infinity, no "not a number", and no -0: a result that is too large ends the program, as does
division by zero. One that is too small becomes less exact, and then 0.

```{.c .run .differs}
double x = 1e200;

printf("%g\n", 1 / x / x);
printf("%g\n", x * x);
```

```{.output}
0
crun: prog.c line 4: this number is too large
```

## Conversions {#conversions}

In an expression a `char` or a `short` becomes an `int` first, also an `unsigned char`; an `unsigned short` is the same as
`unsigned`. If the two sides of an operator have different types, the one that comes earlier
in this list becomes the later one:

`int`, `unsigned`, `long`, `unsigned long`, `float`, `double`

So two `float`s are added as `float`s, which is 2.5 to 3.5 times faster than with `double`. An `int` with an
`unsigned` becomes `unsigned`, and that has surprised many:

```{.c .run}
int i = -1;
unsigned u = 1;

if (i > u) puts("-1 is larger");
printf("%d\n", (char)200 + 1);
```

```{.output}
-1 is larger
-55
```

When a value is assigned, given to a function that says what it takes, or returned, it gets the type that is wanted there:

- A whole number that goes into a shorter type loses its upper bits.
- A number with a point becomes a whole one by losing what is behind the point. It must fit into a `long`, or `unsigned long`
  for `unsigned long`; if it does not, the program ends.
- A whole number, or a `double`, becomes the nearest `float`.

```{.c .run}
long n = 100000;
double d = -3.99;

printf("%d %d %d\n", (short)n, (unsigned char)n, (int)d);
printf("%d\n", 0.1f == 0.1);
```

```{.output}
-31072 160 -3
0
```

A pointer becomes a number, or a number a pointer, only by a cast. Both have 16 bits.

A pointer to one type is not taken for one to another, but for `void *`, and
for types that differ only in having a sign:

```{.c .run}
int n, *p = &n;
void *v = p;
long *q;

p = v;
q = p;
```

```{.output}
c1: line 6: a pointer to another type is needed
```

(`char *` and `unsigned char *` are taken for one another, which other compilers warn about.)

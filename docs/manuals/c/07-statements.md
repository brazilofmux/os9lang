# Statements {#statements}

## Simple ones and blocks {#blocks}

An expression with `;` is a statement; `;` alone does nothing. `{` and `}` make one statement of several, a *block*, which
may have its own variables.

```{.c .run}
int n = 1;

{
    int n = 2;

    printf("%d ", n);
}
printf("%d\n", n);
```

```{.output}
2 1
```

## if {#if}

`if (`*a*`)` *statement* [`else` *statement*]
:   The first statement if *a* is not 0, else the second one. An `else` belongs to the last `if` before it that has none.

```{.c .run}
int n = 5;

if (n > 3)
    if (n > 8) puts("large");
    else puts("between");
```

```{.output}
between
```

## switch {#switch}

`switch (`*n*`)` *statement*
:   Goes to the `case` with the value of *n* in the statement, a block nearly always. If there is none, to `default`, and
    if that is missing, behind the statement.

`case` *constant*`:`, `default:`
:   Where to go on. From there it runs through the following ones, too, until `break`.

*n* can be a `char`, `int` or `long`, signed or not. The values must all be different. There can be 257 of them, in all `switch`es that are
within one another; with a `long` half as many.

```{.c .run}
char *p;

for (p = "a1-z"; *p; p++)
    switch (*p) {
    case '0': case '1': case '2':
        printf("digit ");
        break;
    case 'a':
        printf("a, a ");
    case 'z':
        printf("letter ");
        break;
    default:
        printf("(%c) ", *p);
    }
puts("");
```

```{.output}
a, a letter digit (-) letter 
```

```{.c .run}
long l = 100000;

switch (l) {
case 100000: puts("long"); break;
case 34464: puts("its lower half"); break;
}
switch (1) { case 1: case 1: ; }
```

```{.output}
c1: line 7: this case is there twice
```

## Loops {#loops}

`while (`*a*`)` *statement*
:   As long as *a* is not 0; it is tested before each time.

`do` *statement* `while (`*a*`);`
:   The same, tested after each time, so it runs at least once.

`for (`[*a*]`;` [*b*]`;` [*c*]`)` *statement*
:   Works out *a* once; then, as long as *b* is not 0, the statement and *c*. Without *b* there is no end.

`break;`
:   Leaves the innermost loop or `switch`.

`continue;`
:   Goes to the next turn of the innermost loop: in a `for` to *c*, else to the test.

```{.c .run}
int i, n = 0;

for (i = 0; i < 10; i++) {
    if (i % 2) continue;
    if (i > 6) break;
    n += i;
}
do n++; while (n < 5);
while (n > 10) n -= 4;
printf("%d %d\n", i, n);
```

```{.output}
8 9
```

## goto and return {#goto}

*name*`:` *statement*
:   A label, for `goto`. It is known in the whole function, also before it.

`goto` *name*`;`
:   Goes there, also into a block or out of several. Variables of a block that is entered in this way have no first value.

`return` [*a*]`;`
:   Ends the function, with *a* as its result. In a function that is `void` there must be no *a*.

```{.c .run}
int i, j;

for (i = 0; i < 5; i++)
    for (j = 0; j < 5; j++)
        if (i * j == 6) goto found;
puts("none");
found:
printf("%d %d\n", i, j);
```

```{.output}
2 3
```

```{.c .run}
int main(void)
{
    goto nowhere;
}
```

```{.output}
c1: line 5: this label is not there: nowhere
```

A label that is missing is noticed only behind the end of the function.

# Functions and programs {#functions}

## Functions {#define-function}

*type* *name*`(`*parameters*`)` *block*
:   Defines a function. `void` as the type: it has no result; `void` for the parameters: there are none.

*type* *name*`(`*parameters*`);`
:   Declares it, a *prototype*: the types that it takes and gives. Their names can be left out. It must stand before the first call.

```{.c .run}
#include <stdio.h>

long power(int base, int n);

int main(void)
{
    printf("%ld\n", power(7, 5));
    return 0;
}

long power(int base, int n)
{
    return n ? base * power(base, n - 1) : 1;
}
```

```{.output}
16807
```

With a prototype the number of arguments must be right, and each one is changed to the type that is wanted. So is the result.
An argument is a copy; a function that is to change a variable gets its address. An array as an argument is the address of its first element:

```{.c .run .differs}
#include <stdio.h>

void clear(int v[10], int n, int *done)
{
    while (n--) v[n] = 0;
    *done = sizeof v;
}

int main(void)
{
    int a[3] = { 1, 2, 3 }, size;

    clear(a, 2, &size);
    printf("%d %d %d\n", a[0], a[2], size);
    return 0;
}
```

```{.output}
0 3 2
```

```{.c .run}
#include <stdio.h>
int f(int a, int b);

int main(void) { return f(1); }
```

```{.output}
c1: line 4: too few arguments
```

All arguments of a call together have at most 255 bytes: 127 of type `int`, or 31 of type `double`. A struct counts as large as it is.

Functions can call themselves. Each call takes 6 bytes of the stack beside the arguments and variables, and if there is none left the program ends with `stack overflow`.

## The old style {#old-style}

Before 1989 parameters were written like this, and it still works:

```{.c .run}
#include <stdio.h>

add(a, b, c)
    int a, b;
    char *c;
{
    printf("%s%d\n", c, a + b);
}

int main(void)
{
    add(2, 3, "sum ");
    return 0;
}
```

```{.output}
sum 5
```

Without a type the result is `int`. Nothing is checked, and nothing changed, in a call of such a function, or of one that was not declared at
all: a `char` goes as an `int`, a `float` as a `double`, and a `long` must be given if a `long`
is wanted. A function that is not declared is taken to give an `int`; if it is nowhere at the end, the linker says so:

```{.c .run}
printf("%d\n", missing(5));
```

```{.output}
c3: not defined: missing
```

## Any number of arguments {#varargs}

*type* *name*`(`*parameters*`, ...)`
:   More arguments may follow. `stdarg.h` says how to get them (section 14.3).

## main {#main}

`int main(void)`, `int main(int argc, char *argv[])`
:   Where the program begins. `argv[1]` to `argv[argc - 1]` are the words of the command line, and `argv[argc]` is `NULL`.

`argv[0]` is the program's name as it was typed. There can be 40 words. One in `"` or `'` can have blanks in it; the quotes are taken away. `*` and
`?` are not replaced by names of files, as NitrOS-9's shell does not do that.

```{.c file="echo.c"}
#include <stdio.h>

int main(int argc, char *argv[])
{
    int k;

    for (k = 0; k < argc; k++) printf("<%s>", argv[k]);
    printf(" %d\n", argv[argc] == NULL);
    return 0;
}
```

```{.c .run .shell}
c89 echo.c
crun echo a "b c" 'd "e"' *.c
```

```{.output}
<echo><a><b c><d "e"><*.c> 1
```

What `main` returns is the program's status, as with `exit`. If it ends without `return` the status is 0.

## Several files {#files}

Each source is compiled for itself. What one uses of another must be declared in it, best in a header of its own
that both include:

```{.c file="stack.h"}
#ifndef STACK_H
#define STACK_H
extern int depth;
void push(int n);
int pop(void);
#endif
```

```{.c file="stack.c"}
#include "stack.h"

static int items[20];           /* not known elsewhere */
int depth;

void push(int n) { items[depth++] = n; }
int pop(void) { return items[--depth]; }
```

```{.c .run also="stack.c"}
#include <stdio.h>
#include "stack.h"

int main(void)
{
    push(5);
    push(6);
    printf("%d", pop());
    printf(" %d\n", depth);
    return 0;
}
```

```{.output}
6 1
```

The linker looks for names only: whether the types agree in all files is not checked. Only functions that are
reached from `main` go into the program, and of the library only those that are used. A
program may have a function of its own with the name of one in the library, and then that is taken everywhere.

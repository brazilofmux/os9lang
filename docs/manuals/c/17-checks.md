# Finding errors: c89 -g {#checks}

C does not look where a pointer goes. A program that writes to a wrong place ruins something, and stops
later, somewhere else, or never. With `-g` the program looks each time:

```{.c .run opt="-g" .differs}
#include <stdio.h>
#include <stdlib.h>

struct item { int value; struct item *next; };

static int last(struct item *p)
{
    while (p->next) p = p->next;
    return p->value;
}

int main(void)
{
    struct item one = { 5, NULL };

    printf("%d\n", last(&one));
    printf("%d\n", last(NULL));
    return 0;
}
```

```{.output}
5
crun: prog.c line 8: null or wild pointer
```

Without `-g` this program would read something from address 2 and go on with that.

## Pointers {#check-pointers}

Before something is read or written by a pointer, and before a function is called by one, the address must be in the program's variables, its `malloc` memory or its stack.

**Found:** a null pointer, also a field or element up to 511 bytes further; most pointers that never got a value; and one to a variable of a function that has ended, as long as nothing else is there.

**Not found:** memory that was given back by `free`, and an address that is wrong but still in the program's memory.

The library is not compiled with `-g`. Instead, what is given to those of its functions that need a real address is looked at, such as the file for `fgetc`, or the strings
for `strcpy`:

```{.c .run opt="-g" .differs}
#include <stdio.h>

int main(void)
{
    FILE *f = fopen("nothere", "r");

    printf("%d\n", fgetc(f));
    return 0;
}
```

```{.output}
crun: prog.c line 7: null or wild pointer
```

## Indexes {#check-indexes}

An index is compared with the size of its array, if that is known at this place:

```{.c .run opt="-g" .differs}
#include <stdio.h>

int main(void)
{
    int a[10], k;

    for (k = 0; k <= 10; k++) a[k] = k;
    printf("%d\n", a[9]);
    return 0;
}
```

```{.output}
crun: prog.c line 7: index out of range
```

It is not known behind a pointer, and so not for an array that is a function's parameter. An array of one element is not checked, as at the end of
a struct it often stands for more. A constant index that is just one too large is not found; `&a[10]` is allowed in C.

## Numbers {#check-numbers}

An `int` that does not fit any more ends the program, for `+`, `-`, `*`, a sign, `++`, `--`, and `+=` and the like:

```{.c .run opt="-g" .differs}
#include <stdio.h>

int main(void)
{
    int k = 1;
    unsigned u = 65535;

    u++;
    printf("%u\n", u);
    while (k > 0) k *= 2;
    printf("%d\n", k);
    return 0;
}
```

```{.output}
0
crun: prog.c line 10: integer overflow
```

`unsigned` and `long` may overflow as before, and so may what the compiler works out itself. A program that wants an `int` to do so must use `unsigned`.

## What it costs {#check-cost}

The program is larger, and takes up to half as long again, or in native code 2 to 3.5 times as long. So use it while you look for errors. The files of a program can be compiled some with `-g` and some without.

`assert` (section 14.1) finds what only you can know.

# Memory, numbers, sorting: stdlib.h {#stdlib}

## Memory {#malloc}

`malloc(`*n*`)`
:   The address of *n* bytes for the program's use, or `NULL` if there are not that many. What is in them is not said.

`calloc(`*n*`,` *size*`)`
:   The same for *n* things of *size* bytes, all 0.

`realloc(`*p*`,` *n*`)`
:   Changes the size of what `malloc` gave. It may move; the result is where it is then. `NULL`: there is no room, and *p* is still good. `realloc(NULL, n)` is `malloc(n)`, and
    `realloc(p, 0)` is `free(p)`.

`free(`*p*`)`
:   Gives it back. `NULL` is allowed. Giving back something twice ruins the memory.

A block takes 2 bytes more than was asked for, and is always even. `malloc(0)` is `NULL`. How much there is: section 2.2. For more than 40K see `far.h`, section 15.4.

```{.c .run .differs}
int *p = malloc(3 * sizeof(int)), k;

if (!p) return 1;
for (k = 0; k < 3; k++) p[k] = k * k;
p = realloc(p, 100 * sizeof(int));
printf("%d\n", p[2]);
free(p);
p = calloc(10, sizeof(int));
printf("%d\n", p[9]);
free(p);
printf("%d\n", malloc(65500u) == NULL);
```

```{.output}
4
0
1
```

## Numbers from strings {#strtol}

`atoi(`*s*`)`, `atol(`*s*`)`, `atof(`*s*`)`
:   The `int`, `long` or `double` at the beginning of the string, after blanks; 0 if there is none. `atoi` does not notice a number that is too large.

`strtol(`*s*`,` *&end*`,` *base*`)`, `strtoul(`*s*`,` *&end*`,` *base*`)`
:   A `long`, or `unsigned long`, with a base from 2 to 36; the letters are digits from 10 on. With the base 0 a number is written as in C: `0x` for 16, `0` for 8, else 10. *end*, a `char *`, is then where the
    number ended, unless `NULL` is given for it. One that is too large gives `LONG_MAX`, `LONG_MIN` or `ULONG_MAX`, and `errno` is `ERANGE`.

`strtod(`*s*`,` *&end*`)`
:   A `double`. If it is too large, `HUGE_VAL` or `-HUGE_VAL`, and `errno` is `ERANGE`. One that is too small is 0, and no error.

```{.c .run .differs}
char *end;
long n = strtol("ff rest", &end, 16);

printf("%ld <%s>\n", n, end);
printf("%ld %ld %ld\n", strtol("0x1F", NULL, 0), strtol("z", NULL, 36),
    strtol("-12", NULL, 10));
printf("%d %g\n", atoi(" 42abc"), atof("2.5e-1x"));
errno = 0;
n = strtol("9999999999", NULL, 10);
printf("%d\n", errno == ERANGE);
n = strtol("abc", &end, 10);
printf("%ld <%s>\n", n, end);
```

```{.output}
255 < rest>
31 35 -12
42 0.25
1
0 <abc>
```

## Whole numbers {#abs}

`abs(`*n*`)`, `labs(`*n*`)`
:   Without its sign, an `int` and a `long`.

`div(`*a*`,` *b*`)`, `ldiv(`*a*`,` *b*`)`
:   Quotient and remainder at once, as the fields `quot` and `rem` of a struct.

`div_t`, `ldiv_t`
:   The types of these structs, with fields of type `int` and `long`.

`rand()`, `srand(`*n*`)`
:   A random number from 0 to `RAND_MAX`, 32767; and where the row begins: the same *n* gives the same numbers. Without `srand` it is as after `srand(1)`.

`RAND_MAX`
:   The largest of them, 32767.

```{.c .run}
div_t d = div(-17, 5);
int a, b;

printf("%d %d %ld\n", d.quot, d.rem, labs(-100000L));
srand(7);
a = rand();
srand(7);
b = rand();
printf("%d %d\n", a == b, rand() % 6 < 6);
```

```{.output}
-3 -2 100000
1 1
```

To begin somewhere else each time: `srand((unsigned)time(NULL))`.

## Sorting and searching {#qsort}

`qsort(`*array*`,` *n*`,` *size*`,` *compare*`)`
:   Sorts *n* things of *size* bytes. `compare(a, b)` gets the addresses of two, and gives a number below 0 if *a* comes first, 0 if they are the same to it, and one above 0 if *b* comes
    first. In which order the same ones are then is not certain.

`bsearch(`*key*`,` *array*`,` *n*`,` *size*`,` *compare*`)`
:   The address of one in a sorted array for which `compare(key, it)` is 0, or `NULL`.

```{.c .run}
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int order(const void *a, const void *b)
{
    return strcmp(*(char *const *)a, *(char *const *)b);
}

int main(void)
{
    char *names[] = { "Moe", "Curly", "Larry", "Shemp" }, *key = "Moe", **p;
    int k;

    qsort(names, 4, sizeof names[0], order);
    for (k = 0; k < 4; k++) printf("%s ", names[k]);
    p = bsearch(&key, names, 4, sizeof names[0], order);
    printf("%d\n", p ? (int)(p - names) : -1);
    return 0;
}
```

```{.output}
Curly Larry Moe Shemp 2
```

`qsort` is a heap sort: it needs no more memory, and is never much slower than usual.

## The end of a program {#exit}

`exit(`*status*`)`
:   Ends the program, from anywhere, as a `return` in `main` does.

`atexit(`*function*`)`
:   This function is called at the end, `void f(void)`; the last one that was named first. There can be 32. Drawing, `far.h` and `tmpfile` each take one.
    0 if there was room.

`abort()`
:   Writes `abort` to `stderr`, and ends with the status 1. The functions of `atexit` are called here, too, as some of them give memory back that the system
    would lose; the standard does not want that.

`EXIT_SUCCESS`, `EXIT_FAILURE`
:   0 and 1.

```{.c .run}
#include <stdio.h>
#include <stdlib.h>

void bye(void) { puts("bye"); }

int main(void)
{
    atexit(bye);
    puts("working");
    exit(EXIT_SUCCESS);
    return 0;
}
```

```{.output}
working
bye
```

## The system {#system}

`system(`*command*`)`
:   The shell does this command; the result is its status, 0 if all went well, or -1 if the shell could not be started. The program waits. `system(NULL)` is 1: there is a shell.

`getenv(`*name*`)`
:   Always `NULL`: OS-9 has no such thing.

```{.c .run .noqb}
printf("%d\n", system("echo from the shell"));
printf("%d\n", system("del nothere") != 0);
```

```{.output}
from the shell
0
1
```

`MB_CUR_MAX`
:   Always 1. The functions for characters of several bytes, `mblen`, `mbtowc`, `wctomb`, `mbstowcs` and `wcstombs`, are not there.

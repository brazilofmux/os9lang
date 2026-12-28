# Speed and size {#native}

## Native code {#native-code}

With `c89 -n` the functions become machine code for the processor of that disk, 6309 or 6809. It is still a program for `crun`, and still in pages. It does the same, but for what the
standard leaves open.

| Seconds, on a 6309 | P-code | `-n` |
|------------------------------|----|----|
| sieve, 10 times | 29.3 | 9.6 |
| counting the words in 200K of text | 38.2 | 9.1 |
| 8 queens, 3 times | 11.4 | 4.0 |
| `fib(23)`, hardly anything but calls | 15.8 | 9.2 |

It takes about 1.3 times the room. The library stays P-code, but its busiest functions, such as `getc` and `strcpy`, are part of `crun`, and machine code.

Often a few functions take nearly all the time. Their names in a file, one in each line or with blanks between, make only those native:

```{.c file="sum.c"}
#include <stdio.h>

static long sum(int n)
{
    long s = 0;

    while (n) s += n--;
    return s;
}

int main(void)
{
    printf("%ld\n", sum(10000));
    return 0;
}
```

```{.c file="busy"}
sum
```

```{.c .run .shell}
c89 -f busy sum.c
crun sum
c89 -n sum.c
crun sum
```

```{.output}
50005000
50005000
```

A function that is too large for a page as native code, which is written as `c2n:` *name* `stays P-code`, is that.

A program that watches a variable which something else changes, such as the flag of `_catch`, should declare it `volatile` out of habit. It is not needed here: neither kind of code keeps a global variable's value over
a loop.

## What makes a program fast {#fast}

- `unsigned char` or `int` for counting, not `long`: counting with it takes 8 to 10 times as long; `float` rather than `double`.
- `p++` instead of `a[i]`, where a loop goes through an array.
- `for (i = 0; i < n; i++)` with a local `i` and a local or constant `n`: that is one instruction of P-code.
- `getc`, `fread` with much at a time, and a larger buffer with `setvbuf`, for files.
- `puts` and `fputs` instead of `printf`, where nothing is to be put in; a program without `printf` is 1.2K smaller, too.

## Pages {#pages}

Code is in pages of 7,680 bytes. Those that are in use are in windows of the program's memory; there are more of them, the less memory the program has. A call to a function whose page is not there takes longer. That
matters only when it happens thousands of times.

The option `-p` *list* puts functions that call one another into one page. Each line of *list* begins with `page`, and has names of functions; those that are not named are added at the end. Names before the first such
line are of small native functions of which each page is to have one of its own.

```{.c file="list"}
page main sum
```

```{.c .run .shell}
c89 -p list sum.c
crun sum
```

```{.output}
50005000
```

One function must fit into a page, some 350 lines of C like the compiler's own. If it does not, the compiler says so, and it must be divided.

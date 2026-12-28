# Using it {#using}

## The compiler {#compiler}

```
c89 [options] file ... [-o prog]
```

Each *file* is one that ends in `.c`, a source, or in `.o`, one that is compiled
already. All of them become one program. Its name is that of the first file without the
ending, or what `-o` says. The files between, such as `prog.p`, are deleted at the
end. With more than one source the name of each is shown as its turn comes.

`-c`
:   Only compiles: each *name*`.c` becomes a *name*`.o`, and there is no program.

`-o` *name*
:   The program's name.

`-I`*folder*
:   Another folder where `#include` looks. It is searched before `CC`.
    No blank after the `I`; as with `-D`.

`-D`*name*[`=`*text*]
:   As `#define` *name* *text* before the first line of each source. Without a text it is 1.

`-g`
:   With checks: of pointers, of indexes, and that an `int` does not overflow (chapter 17).

`-n`
:   Native code (chapter 18).

`-f` *list*
:   Native code only for the functions whose names are in the file *list*.

`-p` *list*
:   Which functions are to share a page (section 18.3).

```{.c file="twice.c"}
int twice(int n) { return 2 * n; }
```

```{.c file="main.c"}
#include <stdio.h>
int twice(int n);

int main(void)
{
    printf("%d\n", twice(N));
    return 0;
}
```

```{.c .run .shell}
c89 -DN=21 main.c twice.c
crun main
c89 -c twice.c
c89 -DN=4 main.c twice.o -o eight
crun eight
```

```{.output}
main.c
twice.c
42
main.c
8
```

An option may stand anywhere, and there can be up to 20 of `-I`, `-D` and `-g` together, and 20
files. But each of the compiler's parts gets its own command line, and that is
limited to 126 characters: with many options, or files with long names, `c89`
says that it is too long.

`c89 prog.pas` compiles a Pascal program, if that is on the disk, too.

## Running a program {#crun}

```
crun prog [argument ...]
crun #40k prog [argument ...]
```

`prog` is looked for in the data directory. `crun` alone does not know where commands are;
a program that is to be a command can be called with its full name, `crun /dd/progs/count`.

The memory for variables, `malloc` and the stack is 24K, less some of `crun`'s own,
or more if the variables need more. `#40k` gives all that there is without a loss; up to `#48k` is possible,
but then only one page of code is there at a time, and a program with more than one
becomes slow. This one says how much `malloc` can give:

```{.c file="much.c"}
#include <stdio.h>
#include <stdlib.h>

int main(void)
{
    int n = 0;

    while (malloc(1000)) n++;
    printf("%d times 1000 bytes\n", n);
    return 0;
}
```

```{.c .run .shell}
c89 much.c
crun much
crun #40k much
```

```{.output}
22 times 1000 bytes
38 times 1000 bytes
```

Input and output can be sent elsewhere by the shell, with `<`, `>` and `>>`; `>>` is for
`stderr`, where errors go. The Break key ends a program, unless
it asks for something else (section 15.3). What `main` returns is what the command ends
with: the shell shows it as an error if it is not 0, and `return 216` looks to it like a file that is
not there.

## Errors while it runs {#runtime}

What cannot go on ends the program with a message on `stderr`, with the source's
name and the line, and the status is 2:

```{.c .run .differs}
#include <stdio.h>

int main(void)
{
    int n = 0;

    puts("before");
    printf("%d\n", 5 / n);
    return 0;
}
```

```{.output}
before
crun: prog.c line 8: division by zero
```

| Message | |
|---------|--------------------------------|
| division by zero | of whole numbers, and of those with a point |
| this number is too large | the result of a calculation with `float` or `double` |
| stack overflow | too many calls in one another, or too large variables in functions |
| null or wild pointer | only with `-g`, as the next two |
| index out of range | |
| integer overflow | |
| out of memory | `crun` finds no room for a page |

If a program is not for this `crun`, it says one of these: `not a program for a 6309`, `needs a 6309`,
`needs a newer crun`, `needs its crunlib`.

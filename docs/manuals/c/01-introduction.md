# Introduction {#introduction}

## What it is {#what}

`c89` compiles C into a program for `crun`. That program is not machine code, but
*P-code*: instructions for a machine that `crun` plays. P-code is smaller, and takes 2 to 4 times the time. With the option
`-n` the program becomes native code instead (chapter 18), and with a list of names only some
of its functions.

The code of a program is not in its 64K. It is in pages of 8K outside, which come and
go by themselves, so that a program can have much more code than fits in 64K.
Its variables, strings and stack share up to 40K, or 48K at the cost of speed.

The compiler is written in this C, and compiles itself on the CoCo.

It needs a CoCo 3 with 512K and NitrOS-9 Level 2, version 3. There are two
disks, one for a 6309 and one for a 6809. The programs that they make are only for
that processor.

## The first program {#first}

With the disk in drive 1, on a screen of 80 columns:

```
chd /d1
chx /d1/cmds
c89 hello.c
crun hello
```

`c89` makes `hello` from the file `hello.c`, in about a quarter of a minute, and `crun` runs
it. A file of your own can be written with any editor. This is `count.c`:

```{.c file="count.c"}
#include <stdio.h>

int main(int argc, char *argv[])
{
    int k;

    for (k = 1; k < argc; k++) printf("%d: %s\n", k, argv[k]);
    return 0;
}
```

```{.c .run .shell}
c89 count.c
crun count one "two three" 4
```

```{.output}
1: one
2: two three
3: 4
```

If there is a mistake, `c89` names the first one, and makes no program:

```{.c .run}
#include <stdio.h>

int main(void)
{
    printf("%d\n", 1 +);
    return 0;
}
```

```{.output}
c1: line 5: an expression is missing
```

`c1` is the part of the compiler that reads the language. Chapter 20 lists all messages.

## On your own disk {#install}

The commands `c89`, `cc0`, `c1`, `c2`, `c2n`, `c3`, `crun` and `crunlib` of the folder `CMDS`
go to where your commands are. The folder `CC` has the headers and the library
`clib`; it is looked for on `/dd`, `/d0` and `/d1`, in this order. A finished program
needs `crun` only, and `crunlib` beside it if it has numbers with a point, or
to say in which line an error was.

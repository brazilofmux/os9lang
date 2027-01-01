# Assembler for the slow parts {#assembler}

Most of a program is fast enough in C. What is not is often one short loop: the one that puts a picture on the screen, or mixes a sound. Such a loop can be a function in
assembler, and the rest of the program stays as it is.

How much that gives was measured with the work of a game for one picture: 12 figures with masks, 240 tiles, 32 points rotated, bullets and targets compared, four voices mixed, and 16 opponents moved. On a 6809, in
thousands of cycles:

| | Cycles |
|-----------------------------------------------|------|
| all in C, `-n` | 496 |
| five loops in assembler, 600 bytes together; the rest in C, `-n` | 149 |
| all in assembler | 129 |

**An assembler is not part of `c89`.** Files in assembler are made into `.o` files on another computer, with `c/tools/cc.sh` of os9lang's sources; it needs Python 3, and `lwasm` of LWTOOLS or a container with it. Such a `.o` file can be linked there, or
by `c89` on the CoCo.

## A function {#asm-function}

This is a file `blend.asm` with one function:

```{.asm file="blend.asm"}
        func    blend           void blend(to, from, n)
        pshs    u
        ldx     ARG,u           to
        ldy     ARG+4,u         n
        ldu     ARG+2,u         from
loop    lda     ,x
        adda    ,u+
        sta     ,x+
        leay    -1,y
        bne     loop
        puls    u
        return
```

And this is a program that uses it. To C it is a function like any other, and needs a prototype:

```{.c .run also="blend.asm" opt="-n" .noqb}
#include <stdio.h>

void blend(unsigned char *to, unsigned char *from, int n);

int main(void)
{
    static unsigned char a[] = { 1, 2, 3 }, b[] = { 10, 20, 30 };

    blend(a, b, 3);
    printf("%d %d %d\n", a[0], a[1], a[2]);
    return 0;
}
```

```{.output}
11 22 33
```

`c/tools/cc.sh -n prog.c blend.asm` makes `prog` of the two; with `-9` in place of `-n` it is for a 6809. `cc.sh -c blend.asm` only makes `blend.o`, and on the CoCo `c89 -n prog.c blend.o` links it. A `.o` file for the 6309 is not for a 6809.

`func` *name*
:   begins a function, which goes on to the next `func` or the end of the file. It is not in the first column. A label belongs to its function: another one can have the same. What stands before the first `func` is for all functions of the file: `equ`, macros, `include`.

`return`
:   goes back to C from a function without a result (`void`).

`result`
:   goes back with a result, which is in D.

The two must not be mistaken for each other: the program's stack would be wrong afterwards, and nothing checks that.

## Arguments and the result {#asm-arguments}

When the function begins, `ARG,u` is its first argument, `ARG+2,u` the second, and so on.

- An `int`, `unsigned`, pointer or `char` takes two bytes. A `char` is the second of them: `ARG+1,u`.
- A `long` takes four bytes, the upper half first, and a `float` also four.
- The result is an `int`, `unsigned`, pointer or `char`, in D. A `char` must fill D, as C would do it: `sex` after it is in B, or `clra` if it is `unsigned`. For a `long` or anything larger, let C pass a pointer to where it is to go.

```{.asm file="find.asm"}
        func    find            int find(s, c): where c is in s, or -1
        ldx     ARG,u
loop    lda     ,x+
        beq     no
        cmpa    ARG+3,u
        bne     loop
        tfr     x,d
        subd    ARG,u
        subd    #1
        result
no      ldd     #-1
        result
```

```{.c .run also="find.asm" .noqb}
#include <stdio.h>

int find(char *s, char c);

int main(void)
{
    printf("%d %d\n", find("assembler", 'm'), find("assembler", 'x'));
    return 0;
}
```

```{.output}
4 -1
```

## What a function may do {#asm-rules}

- **U must be at the end what it was at the beginning**, when `return` or `result` comes. All other registers but DP are free: A, B, X, Y, and E, F and V on a 6309.
- **S** always points to the stack, as interrupts use it. There are 200 bytes for the function. What is still on the stack at the end does no harm.
- **The direct page** from `TMP` up to `TMPEND`, 107 bytes, is free while the function runs; `<TMP` is faster than the stack. After the function nothing stays there, and the rest of the direct page belongs to `crun`.
- **No address of its own is known.** Code is in pages (section 18.3), and where a page will be is known only when the program runs. So it is `leax table,pcr`, not `ldx #table`, and `lbsr` and `lbra`, not `jsr` and `jmp`. If this is forgotten, `cc.sh` says in which line.
- **Nothing is kept in the code.** What is to stay until the next call belongs to C, which passes its address.
- It cannot call functions of C, and does not know C's variables by name. C passes what it needs; if that is much, in a `struct`, whose address is the only argument.
- At most 7,680 bytes, as for every function.
- The option `-g` does not check what it does.

`M6809` is defined with `-9`, so that a file can have both:

```{.asm file="copy.asm"}
        func    copy            void copy(to, from, n)
        ifdef   M6809
        pshs    u
        ldx     ARG,u
        ldy     ARG+4,u
        ldu     ARG+2,u
loop    lda     ,u+
        sta     ,x+
        leay    -1,y
        bne     loop
        puls    u
        else
        ldx     ARG+2,u
        ldy     ARG,u
        ldw     ARG+4,u
        tfm     x+,y+
        endc
        return
```

```{.c .run also="copy.asm" .noqb}
#include <stdio.h>

void copy(char *to, char *from, int n);

int main(void)
{
    char s[20];

    copy(s, "the same on both", 17);
    puts(s);
    return 0;
}
```

```{.output}
the same on both
```

## How to make it worth while {#asm-worth}

- **First the program in C, and then the time it takes.** In the measurement above the opponents' moves take three times as long in C as in assembler, but they are only 1 percent of it all.
- **The loop belongs into the function, not only what is in it.** A call from native code costs about 250 cycles with its loop in C. With one call for each of the 240 tiles, the 149 above would be 206; it is one call for each row of 20.
- **The C around it should be native code**, with `-n`, and in the same page: the option `-p` (section 18.3) takes names of functions in assembler, too.
- Keep the C version. It says what the other one is to do, and with both, a program can compare them.

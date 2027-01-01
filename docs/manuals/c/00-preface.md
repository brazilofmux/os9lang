# Preface {-}

This is the manual of the C in os9lang, a set of languages for NitrOS-9
Level 2 on the Tandy Color Computer 3. It says what the language and the
library do here, what happens at the edges, and where this C differs from the
standard. It is for someone who has programmed before; it does not teach C,
but it has an example for nearly everything.

## What decides {-}

The language is that of the standard of 1989, ANSI X3.159-1989, which is also
ISO 9899:1990: "C89" for short, and so the command is `c89`. What the standard says
decides what is right here. It leaves many things to each compiler; this manual says
what they are here. Where this C has less than the standard, or something
else, this manual names it; chapter 20 has all of it in one list. A difference that
is not named is a defect: please report it at `github.com/brazilofmux/os9lang`.

## How this manual is checked {-}

Most examples here are followed by what they write. All of those are
compiled and run under NitrOS-9 in an emulator, once on a 6309 and once on
a 6809, and must write exactly that (`tools/manual.py check c`).

They are also given to `clang`, another compiler, on another computer
(`tools/manual.py referee c`). It must accept, as C89 for a processor whose `int` has 16
bits, what is accepted here, and refuse what is refused here. And
the program that it makes must write the same, but where the text says
otherwise. There an `int` has 32 bits, so an example that shows the size of
something writes something else there. Not run there are the examples that are about
NitrOS-9. Nothing here has been tried on a real CoCo yet.

## Conventions {-}

Programs have a grey ground, and what they write a bar at its side:

```{.c .run}
#include <stdio.h>

int main(void)
{
    printf("Hello, %d\n", 2 + 3);
    return 0;
}
```

```{.output}
Hello, 5
```

Many examples are shorter: they are only what stands in `main`. The lines
before and after it are then as above, with all headers of chapters 10 to 14.

```{.c .run}
int n = 6;

printf("%d\n", n * 7);
```

```{.output}
42
```

| Written | Is |
|-----|------------------------|
| `return` | to be typed as it is |
| *name* | to be replaced with something of yours |
| [ ... ] | may be left out |
| ... | may be repeated |

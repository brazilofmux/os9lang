# Limits and differences {#limits}

## Limits {#limit-list}

| | At most |
|---------------------------|---------------------|
| variables, strings, `malloc` and stack together | 40K, or 48K (section 2.2) |
| one array, struct | what fits there; at most 65535 bytes |
| variables of a function | 32000 bytes |
| code of a function | 7,680 bytes |
| code of a program | 64 pages of 7,680 bytes, if there is as much memory |
| arguments of a call | 255 bytes |
| a string | 1000 characters |
| a name | 127 characters, all count |
| `case`s | 257, in all `switch`es within one another; 128 with a `long` |
| parameters of a macro | 31 |
| the arguments of a macro, and what comes out | 800 characters each |
| `#if` within one another | 32 |
| files and macros within one another | 40 |
| options `-I`, `-D`, `-g` and files for `c89` | 20 each |
| words of a command line | 40 |
| open files | 14, and `stdin`, `stdout`, `stderr` |

On the CoCo the compiler has about 24K for the names, types and macros of one source and its headers. The standard wants 511 global names or 1024 macros at the same time to be possible; that is too much here. If it says
`the program is too large`, divide the source into files. The compiler's own largest file has 3,700 lines and nearly fills it. Names that are used only inside of functions take room only once.

```{.c .run .differs}
#include <stdio.h>
#define F(x) case x: case x + 1: case x + 2: case x + 3:
#define G(x) F(x) F(x + 4) F(x + 8) F(x + 12)
#define H(x) G(x) G(x + 16) G(x + 32) G(x + 48)

int main(void)
{
    switch (300) {
    H(0) H(64)
    H(128) H(192)
    case 256: puts("a small one");
        break;
    case 300: puts("one too many");
    }
    return 0;
}
```

```{.output}
c1: line 13: too many cases
```

## Differences from the standard {#differences}

**What is not there:** `signal.h` and `locale.h`; wide characters, `L"..."`, and the functions for them; trigraphs; infinity, "not a number" and -0 (section 4.2).

**What is taken though the standard forbids it:**

- `//` comments, declarations between statements, and a comma after the last name of an `enum`.
- `char *` and `unsigned char *` for one another, and the same with `int` and `unsigned`; an `enum` and an `int` are one type.
- A pointer to something `volatile` for one to something that is not.
- `return;` in a function with a result, and a function that ends without `return`: the result is then anything.
- A file with nothing in it.

**What behaves otherwise:**

- After `fseek` in a file opened with `"a"`, what is written goes to that place (section 10.4).
- `abort`, and an `assert` that fails, call the functions of `atexit` (section 11.5).
- `clock` counts from the last midnight, not from the program's beginning (section 14.6).
- `_IONBF` is as `_IOLBF` (section 10.2).
- The compiler stops at the first mistake.

## What the standard leaves to the compiler {#implementation}

- `char` has a sign. Numbers are two's complement, the highest byte first.
- A signed number keeps its sign when it is shifted to the right.
- `/` and `%` go towards 0.
- `'\n'` is 13 and `'\r'` 10. `'ab'` is `'a' * 256 + 'b'`.
- A number that does not fit into a signed type loses its upper bits.
- Bit fields are in words of 16 bits, the lowest bits first; one of type `int` has a sign.
- There are no gaps in structs, and `enum` is `int`.
- `register` does nothing.
- Arguments are worked out from the last to the first.
- Files: a new one has the size 0; a last line may be without `\n`; blanks before a `\n` stay; nothing is added to a file.
- `malloc(0)` is `NULL`.
- `remove` of an open file fails; `rename` to a name that is there, too.
- The program's status is what `main` returns, its lower 8 bits.

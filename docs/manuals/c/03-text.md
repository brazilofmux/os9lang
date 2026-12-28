# The text of a program {#text}

## Characters and lines {#characters}

A source is a file of lines, as NitrOS-9's editors write them. Capitals and small letters
are different everywhere. A blank, a tab and the end of a line only separate words, but
in strings and in lines that begin with `#`.

A `\` at the end of a line joins the next line to it, before anything else is looked at:

```{.c .run}
printf("%s\n", "one \
line"); /* and a comment goes
           over two */
```

```{.output}
one line
```

A comment is from `/*` to the next `*/`, and counts as a blank. Also, from `//` to the end of
the line, which the standard of 1989 did not have yet:

```{.c .run .differs}
puts("a");      // a comment
```

```{.output}
a
```

The *trigraphs* of the standard, three characters such as `??(` for `[`, are not
replaced: a CoCo has the brackets on its keyboard.

```{.c .run .differs}
puts("what??(");
```

```{.output}
what??(
```

## Names {#names}

A name is made of letters, digits and `_`, and does not begin with a digit. It can have 127 characters, and
all of them count, also when files are linked. Names that begin with `_` are used by the headers and the library. There
are four spaces of names: labels, tags of `struct`, `union` and `enum`, the fields
of each struct, and all others.

```{.c .run}
struct x { int x; } x;

x.x = 5;
goto x;
x: printf("%d\n", x.x);
```

```{.output}
5
```

These words belong to the language, and cannot be names:

```
auto      break     case      char      const     continue  default
do        double    else      enum      extern    float     for
goto      if        int       long      register  return    short
signed    sizeof    static    struct    switch    typedef   union
unsigned  void      volatile  while
```

`inline`, `restrict` and `long long`, which came later, are not there, nor is `asm`.

## Whole numbers {#integers}

| Written | |
|-----|-----------------------------------|
| `42` | decimal |
| `052` | octal, as it begins with `0` |
| `0x2A` | hexadecimal, digits to `F` in capitals or not |
| `42u`, `42L`, `42uL` | `unsigned`, `long`, both; also `U` and `l` |

The type is the first of these which can hold the number. Decimal: `int`, `long`, `unsigned long`. Octal
and hexadecimal: `int`, `unsigned`, `long`, `unsigned long`. With `u` or `L` only those that have
this word. As an `int` ends at 32767, `40000` is a `long`, but `0x9C40` is `unsigned`:

```{.c .run .differs}
printf("%d %d ", (int)sizeof 32767, (int)sizeof 40000);
printf("%d\n", (int)sizeof 0x9C40);
printf("%d %d %d\n", 0x2A, 052, 'A');
```

```{.output}
2 4 2
42 42 65
```

A number above 4294967295 is refused:

```{.c .run}
long n = 4294967296;
```

```{.output}
c1: line 1: this number is too large
```

## Numbers with a point {#floats}

`1.5`, `.5`, `5.`, `1e3` and `2.5E-4` are `double`; with `f` or `F` at the end `float`, and with `l` or `L`
`long double`, which is the same as `double` here.

```{.c .run}
printf("%g %g %g %g\n", 1.5, .5, 1e3, 2.5E-4);
printf("%d %d\n", (int)sizeof 1.5, (int)sizeof 1.5f);
```

```{.output}
1.5 0.5 1000 0.00025
8 4
```

## Characters and strings {#strings}

`'A'` is an `int`, the number of that character; `"abc"` an array of `char`, with a 0 after the last character.
In both a `\` begins something special:

| | | |
|-----|-----|----------------------|
| `\n` | 13 | the end of a line |
| `\r` | 10 | |
| `\t` | 9 | tab |
| `\b` | 8 | back one place |
| `\a` | 7 | the bell |
| `\f` | 12 | clears the screen, or a new page |
| `\v` | 11 | |
| `\\` `\'` `\"` `\?` | | the character itself |
| `\101` | | the character with this number, one to three octal digits |
| `\x41` | | the same with hexadecimal digits, as many as there are |

**`\n` is 13** and not 10, because NitrOS-9 ends a line with 13; `\r` is then the other one. OS-9's own C did the same.
It matters only to a program that writes 10 or 13 as a number, or
reads files that come from other systems.

```{.c .run .differs}
printf("%d %d %d\n", '\n', '\r', '\t');
printf("%d %d %d\n", '\101', '\x41', '\0');
```

```{.output}
13 10 9
65 65 0
```

A character above 127 is negative, as `char` has a sign. Two characters between the quotes make a number
of both, the first one times 256:

```{.c .run}
printf("%d %d\n", '\377', 'AB' == 'A' * 256 + 'B');
```

```{.output}
-1 1
```

Strings that follow one another are one string. It can have 1000 characters.

```{.c .run}
char *s = "one " "string"
    " of three";

printf("%s: %d characters\n", s, (int)strlen(s));
printf("%d bytes\n", (int)sizeof "abc");
```

```{.output}
one string of three: 19 characters
4 bytes
```

Each string is there for itself, even if two are the same, and can be changed, though the standard does not promise that.
`L"wide"` and `L'w'` are not there.

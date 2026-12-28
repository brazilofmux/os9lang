# The preprocessor {#preprocessor}

Lines whose first character, but for blanks, is `#` are for it. There are no other steps before the compiler: both
work in one run.

## Macros {#macros}

`#define` *name* [*text*]
:   From here on, *name* is replaced with *text* wherever it stands as a word.

`#define` *name*`(`*parameters*`)` *text*
:   The same with parameters: no blank before the `(`. In the text each parameter is replaced with its argument. If no `(` follows the name later, it is
    left alone.

`#undef` *name*
:   Forgets the macro. It is no error if there is none.

`#`*parameter*
:   In the text: the argument as a string.

*a*`##`*b*
:   In the text: joins the two words into one.

```{.c .run}
#define SIZE 10
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#define SHOW(x) printf(#x " = %d\n", x)
#define JOIN(a, b) a##b

int n1 = 7;

SHOW(MAX(3, SIZE) + 1);
SHOW(JOIN(n, 1));
```

```{.output}
MAX(3, SIZE) + 1 = 11
JOIN(n, 1) = 7
```

An argument is replaced itself before it is put in, but not beside `#` or `##`. A macro is not replaced again within its own text. So a second macro is needed to make a string of a macro's
value:

```{.c .run}
#define VERSION 12
#define TEXT(x) #x
#define VALUE(x) TEXT(x)
#define puts(s) puts(s "!")

puts(TEXT(VERSION));
puts(VALUE(VERSION));
```

```{.output}
VERSION!
12!
```

A macro can be defined again only with the same text, or after `#undef`:

```{.c .run}
#define N 5
#define N 6
```

```{.output}
c1: line 2: defined before with another text: N
```

## Including files {#include}

`#include "`*file*`"`
:   The lines of that file take this one's place. It is looked for in the folder of the file in which the line stands, then as with `<`.

`#include <`*file*`>`
:   Looked for in the folders of `-I`, in the order in which they are given, and then in `CC`.

The rest may also be a macro. A name that begins with `/` is taken as it is. Files can include others; files and macros
together up to 40 deep.

```{.c .run}
#include "none.h"
```

```{.output}
c1: line 1: cannot open none.h
```

## Conditions {#conditions}

`#if` *expression*
:   The lines up to `#elif`, `#else` or `#endif` count only if the expression is not 0.

`#ifdef` *name*, `#ifndef` *name*
:   If there is such a macro, or none.

`#elif` *expression*, `#else`, `#endif`
:   Another condition, if none before it was true; if none was true; and the end.

`defined` *name*, `defined(`*name*`)`
:   In the expression: 1 if there is such a macro.

The expression has whole numbers, of 32 bits, and all operators but those for variables. A name that is no macro counts as 0. What is left out must
still have its `#if`s in order, and is not looked at otherwise. They can be 32 deep.

```{.c .run}
#define DEBUG 2

#if defined(DEBUG) && DEBUG > 1
puts("much");
#elif defined DEBUG
puts("some");
#else
this isn't even C
#endif
#ifndef OTHER
puts("no OTHER");
#endif
```

```{.output}
much
no OTHER
```

## The others {#other-directives}

`#error` *text*
:   Ends the compiler with this message.

`#line` *number* ["*file*"]
:   The next line has this number, and the file this name, in messages and in `__LINE__` and `__FILE__`.

`#pragma` ...
:   Is ignored.

`#`
:   Alone in a line: nothing.

```{.c .run}
#if INT_MAX < 100000
#error an int is too short for this
#endif
#line 100 "other.c"
x = 5;
```

```{.output}
c1: line 2: #error an int is too short for this
```

## Macros that are there {#predefined}

`__LINE__`, `__FILE__`
:   The number of this line, and the file's name as a string.

`__DATE__`, `__TIME__`
:   When it was compiled: `"Dec 28 2026"` and `"15:04:09"`.

`__STDC__`
:   Always 1.

`OS9`
:   Also 1. A program can see by it that it is compiled here.

```{.c .run .noqb}
#line 7 "part.c"
printf("%s %d %d\n", __FILE__, __LINE__, __STDC__);
#ifdef OS9
printf("%d %d\n", (int)strlen(__DATE__), (int)strlen(__TIME__));
#endif
```

```{.output}
part.c 7 1
11 8
```

These cannot be changed or undefined, but `OS9` can.

# Declarations {#declarations}

## Variables {#variables}

*type* *name* [`=` *value*] `,` ... `;`
:   Declares variables. Those outside of functions are there all the time, and begin with
    0 if no value is given. Those inside a function are there while their block is running, and begin with whatever was
    in that memory.

```{.c .run}
#include <stdio.h>

int total;                      /* 0 */
char letter = 'x', *text = "abc";

int main(void)
{
    int a = 5, b = a + 1;

    printf("%d %c %s %d\n", total, letter, text, b);
    return 0;
}
```

```{.output}
0 x abc 6
```

A declaration may also stand between statements, as C has it since 1999. But not in a `for`:

```{.c .run .differs}
puts("first");
int n = 3;
printf("%d\n", n);
```

```{.output}
first
3
```

```{.c .run}
for (int k = 0; k < 3; k++) ;
```

```{.output}
c1: line 1: an expression is missing
```

If the type is left out it is `int`, but then something else must be there, such as `static` or `const`.

## Where and how long {#storage}

`static`
:   Outside of functions: only this file knows the variable or function. In a function:
    the variable is there all the time, and keeps its value from one call to the next. Its first value must be a constant.

`extern`
:   The variable or function is somewhere else, in this file or another one.

`auto`
:   What a variable in a function is anyway.

`register`
:   A hint that the variable is used often. It is ignored, but the variable has no address then.

Only one of these, or of `typedef`, can stand in a declaration.

```{.c .run}
#include <stdio.h>

int next(void)
{
    static int n = 10;

    return ++n;
}

int main(void)
{
    extern int later;

    next();
    next();
    printf("%d %d\n", next(), later);
    return 0;
}

int later = 7;
```

```{.output}
13 7
```

```{.c .run}
register int r = 5;
int *p = &r;
```

```{.output}
c1: line 2: a register has no address
```

A variable is known from its declaration to the end of the block, or of the file. One in an inner block hides one outside with the same name.
The same name twice in one block is an error, and so is a function's parameter and a variable of its body with one name.

A global variable may be declared several times in a file, if the types agree, but have a value only once.
If two files have a variable of the same name with neither `extern` nor `static`, the linker
says `defined twice`.

## Pointers, arrays, functions {#declarators}

What stands around the name in a declaration says what it is. `[]` and `()` go before `*`, and brackets change that.

| Declaration | `x` is |
|-----|-----------------------------|
| `int *x` | a pointer to an `int` |
| `int x[3]` | an array of three, `x[0]` to `x[2]` |
| `int x[2][3]` | an array of two arrays of three |
| `int *x[3]` | an array of three pointers |
| `int (*x)[3]` | a pointer to an array of three |
| `int x(char)` | a function that takes a `char` and gives an `int` |
| `int (*x)(char)` | a pointer to such a function |
| `int (*x[3])(char)` | an array of three such pointers |

```{.c .run}
#include <stdio.h>

int plus(int a, int b) { return a + b; }
int times(int a, int b) { return a * b; }

int main(void)
{
    int (*op[2])(int, int);
    int table[2][3] = { { 1, 2, 3 }, { 4, 5, 6 } }, (*row)[3] = table;

    op[0] = plus;
    op[1] = times;
    row++;
    printf("%d %d %d\n", op[0](3, 4), (*op[1])(3, 4), (*row)[1]);
    return 0;
}
```

```{.output}
7 12 5
```

An array's size is a constant, and at least 1. It can be left out if values follow, or for an `extern` or a
parameter. An array cannot be larger than 65535 bytes, and all variables together must fit into the memory (section 19.1).

## Values at the beginning {#initializers}

An array, struct or union gets its values in braces. What is not given is 0. Inner braces can be left out; then the values go
in one after the other. A comma may stand after the last one.

```{.c .run}
int a[5] = { 1, 2 }, b[] = { 7, 8, 9, };
int c[2][2] = { 1, 2, 3 };
char s[] = "abc", t[3] = "abc", u[6] = "ab";
struct { int n; char *name; } v[] = { { 1, "one" }, { 2, "two" } };

printf("%d %d %d\n", a[1], a[4], (int)(sizeof b / sizeof b[0]));
printf("%d %d\n", c[1][0], c[1][1]);
printf("%d %d %d\n", (int)sizeof s, t[2], u[5]);
printf("%s\n", v[1].name);
```

```{.output}
2 0 3
3 0
4 99 0
two
```

`t` has no 0 at its end: there is no room for it. A union's value is that of its first field.

Values in braces must be constants, also for a variable in a function, and so must be the value of a `static` or global variable:
numbers, strings, addresses of such variables and of functions, and these with a number added. A simple
variable in a function, or a struct that gets another struct, can have any expression.

```{.c .run}
int n = 5;
int a[2] = { n, 6 };
```

```{.output}
c1: line 2: a constant is needed
```

Too many values are an error.

## struct and union {#struct}

`struct` [*tag*] `{` *declarations* `}`
:   A type with several fields, one after the other. The tag is a name for it, used as `struct` *tag*.

`union` [*tag*] `{` *declarations* `}`
:   The same, but all fields are at the same place.

There are never gaps between fields, so a struct is as large as all of them together. A struct can be assigned, given to a function and returned, but not compared.

```{.c .run .differs}
#include <stdio.h>

struct point { char name; int x, y; };
struct line { struct point from, to; };

struct point middle(struct line l)
{
    struct point m;

    m.name = 'M';
    m.x = (l.from.x + l.to.x) / 2;
    m.y = (l.from.y + l.to.y) / 2;
    return m;
}

int main(void)
{
    struct line l = { { 'A', 0, 0 }, { 'B', 10, 20 } };
    struct point m = middle(l), *p = &m;

    printf("%c %d %d\n", p->name, p->x, middle(l).y);
    printf("%d\n", (int)sizeof(struct point));
    return 0;
}
```

```{.output}
M 5 10
5
```

A struct can have a pointer to itself, or to a struct that comes later. `struct` *tag* `;` alone, in a block, says that this
block will have one of its own with that tag. Two fields with the same name, or one tag for two structs in a block, are refused:

```{.c .run}
struct s { int a, b, a; };
```

```{.output}
c1: line 1: declared twice: a
```

## Bit fields {#bitfields}

*type* [*name*] `:` *bits* `;`
:   In a struct: a field of 1 to 16 bits. The type is `int`, with a sign, or `unsigned`. Without a name the bits are only left out; `: 0`
    lets the next field begin a new word.

Bit fields are in words of 16 bits, beginning with the lowest bit. One that does not fit any more goes into
the next word. They have no address, and `sizeof` does not take one.

```{.c .run .differs}
union {
    struct { unsigned low : 4, mid : 8; int top : 4; } f;
    unsigned all;
} u;

u.all = 0;
u.f.low = 5;
u.f.mid = 255;
u.f.top = -1;
printf("%x %d %d\n", u.all, u.f.top, (int)sizeof u);
u.f.low += 12;
printf("%d %d\n", u.f.low, u.f.mid);
```

```{.output}
fff5 -1 2
1 255
```

## enum {#enum}

`enum` [*tag*] `{` *name* [`=` *value*] `,` ... `}`
:   Names for whole numbers: 0, 1, 2 and so on; after one with a value it goes on from there.

An `enum` is the same type as `int`: any `int` can be assigned to it.

```{.c .run}
enum color { RED, GREEN = 5, BLUE } c = BLUE;

printf("%d %d\n", c, RED);
```

```{.output}
6 0
```

A comma after the last name is allowed, as in the later C.

## typedef {#typedef}

`typedef` *declaration*
:   The names that would be variables become types.

```{.c .run}
typedef unsigned char byte;
typedef int (*compare)(const void *, const void *);
typedef struct node { int value; struct node *next; } node;

byte b = 255;
node n;
compare f = 0;

n.next = &n;
n.value = 3;
b++;
printf("%d %d %d\n", b, n.next->next->value, f == 0);
```

```{.output}
0 3 1
```

## const and volatile {#const}

`const`
:   What has this type cannot be changed after its first value.

`volatile`
:   Is read, and ignored: every variable is read from memory each time anyway, but see section 18.1.

`const` before a `*` is about what the pointer points to, after it about the pointer.

```{.c .run}
const int k = 5;

k = 6;
```

```{.output}
c1: line 3: this is const
```

```{.c .run}
char text[] = "abc";
const char *p = text;
char *const q = text;

p++;
*q = 'x';
printf("%s\n", p);
*p = 'y';
```

```{.output}
c1: line 8: this is const
```

An address of something `const` can only go into a pointer to `const`. A cast can take the `const` away.

```{.c .run}
const char *p = "abc";
char *q = p;
```

```{.output}
c1: line 2: this points to something const
```

A string is not `const`: `char *s = "abc"` is allowed. A `const` variable is no constant for the size of
an array or a `case`; for these use `#define` or an `enum`. It takes the same memory as any other.

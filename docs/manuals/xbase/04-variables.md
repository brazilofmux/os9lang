# Variables {#variables}

A variable is there as soon as it gets a value. It keeps it until it gets another one, is released, or the program that made it
is over. There can be 256 at once.

## Giving values {#assigning}

*name* `=` *expression* / *name* `:=` *expression*
:   gives the variable the value. At the prompt it is shown, too, unless `TALK` is off.

*name* `+=` *expression*, `-=`, `*=`, `/=`; *name*`++`, *name*`--`
:   change what it has: `n += 5` is `n = n + 5`, `n++` is `n = n + 1`. `+=` works with texts and dates, too.

`STORE` *expression* `TO` *name* [, *name* ...]
:   gives several variables the same value.

```{.xbase .run as="clipper"}
store 0 to a, b, c
a = a + 5
b += 2.5
b *= 3
c--
t = "New"
t += " York"
? a, b, c, t
```

```{.output}
         5          7.5         -1 New York
```

A variable without a value cannot be used: `Variable not found.` `TYPE("name")` asks without an error whether it is there: `U` if not.

## Asking the user {#asking}

`ACCEPT` [ *text* ] `TO` *name*
:   shows the text and waits for a line. The variable gets it as a text, without anything if only `Enter` was typed.

`INPUT` [ *text* ] `TO` *name*
:   the same, but what is typed is an **expression**, whose value it gets: a number, a text in quotation marks, `DATE() + 1`. An empty line is asked for again.

`WAIT` [ *text* ] [ `TO` *name* ]
:   shows the text, or `Press any key to continue...`, and waits for a key. The variable gets it as a text of one character, or an empty one if the key was none that can be shown.
    `BREAK` ends the program.

```{.xbase .run input="Ada; 36 + 1; 'x'" .noqb}
accept "Your name? " to who
input "Your age, please: " to age
input to z
? who, age, z, type("age")
```

```{.output}
Your name? Your age, please: Ada         37 x N
```

(What was typed is not seen here, as it came from a file.) Screens to fill in are made with `@ ... GET` (chapter 11).

## Who sees a variable {#scope}

A variable that a program makes belongs to that program or procedure. Those that it calls see it and can change it; when it returns, the variable is gone.

`PUBLIC` *name* [, ... ]
:   makes variables that stay after the program, and are seen by all. A new one is `.F.`; one that is there already keeps its value and its owner.
    Those that are made at the prompt are public, too.

`PRIVATE` *name* [, ... ]
:   makes variables of this procedure. If the callers have some of the same name, these are hidden until it returns.

`LOCAL` *name* [, ... ]
:   makes variables that only this procedure itself sees, and not those that it calls. They are the fastest ones, and go before a field of the same name.

`STATIC` *name* [, ... ]
:   makes a local variable that keeps its value from one call to the next, as long as the program runs. What gives it its first value is only worked out the first time.

Each of them can give values at once: `LOCAL i := 0, a[10]`. Without one, a variable of `PRIVATE`, `LOCAL` and `STATIC` has none yet, and cannot be used.

```{.xbase .run as="clipper"}
x = 1
y = 1
do inner
? x, y, type("z")
? next1(), next1(), next1()

procedure inner
private x
x = 2
y = 2
z = 2
do inmost
? x, y

procedure inmost
x = 3
return

function next1
static n := 0
n++
return n
```

```{.output}
         3          2
         1          2 U
         1          2          3
```

`PRIVATE` stands where the variable is wanted, not at the top; the same with `LOCAL`.

`PRIVATE ALL` [ `LIKE` *pattern* / `EXCEPT` *pattern* ]
:   hides all variables of the callers, or those whose names fit, or do not fit (section 4.5). Parameters are not hidden.

## Arrays {#arrays}

`DECLARE` *name*`[`*n*`]` / `DECLARE` *name*`[`*rows*`,` *columns*`]` [, ... ]
:   makes an array of variables, `name[1]` to `name[n]`, or a table of them. It has at most 2,000 elements in all; memory has room for some 800 (section 19.2). `PUBLIC`, `PRIVATE`, `LOCAL` and `STATIC` do it as well.

The elements have no value at first, and may be of different types. A number with decimals as an index is cut. An index that is too large or below 1 is an
error: `Not an array, or it has no such element.`

```{.xbase .run as="clipper"}
declare day[3], grid[2, 2]
day[1] = "Monday"
day[2] = 17
day[3] = ctod("12/26/86")
for i = 1 to len(day)
  ? i, day[i]
next
grid[2, 1] = 5
grid[2, 1] = grid[2, 1] * 2
? grid[2, 1], len(grid), type("grid"), type("day[2]")
```

```{.output}
         1 Monday
         2         17
         3 12/26/86
        10          2 A N
```

An array is not copied by `=`: afterwards two variables have the same one. The same goes for one that is given to a procedure or function. `ACOPY()` copies elements.

```{.xbase .run as="clipper"}
declare a[2]
a[1] = 1
a[2] = 2
b = a
b[1] = 100
? a[1]
```

```{.output}
       100
```

The functions for arrays are in section 10.7.

## Looking at them, letting them go {#release}

`LIST MEMORY` / `DISPLAY MEMORY`
:   shows all variables: the name, whether it is `pub`, `priv` or `loc`, its type, its value, and for numbers the value with 8 decimals. `DISPLAY` stops when the screen is full.
    [ `TO PRINT` ] or [ `TO FILE` *file* ] writes it elsewhere, too.

`RELEASE` *name* [, ... ]
:   lets these go.

`RELEASE ALL` [ `LIKE` *pattern* / `EXCEPT` *pattern* ]
:   lets all go that this procedure made, or those whose names fit, or do not fit. In a pattern `*` is any number of characters and `?` is one.

`CLEAR MEMORY`
:   lets all go, public ones, too.

`CLEAR ALL`
:   also closes all tables and selects area 1.

```{.xbase .run .prompt}
name = "Ada"
born = ctod("12/10/1815")
nn = 2 / 3
yes = .t.
list memory
release all like n*
release yes
list memory
```

```{.output}
Ada
12/10/15
         0.67
.T.
NAME        pub   C  "Ada"
BORN        pub   D  12/10/15
NN          pub   N           0.67  (          0.66666667)
YES         pub   L  .T.
    4 variables defined,       25 bytes used
  252 variables available
BORN        pub   D  12/10/15
    1 variables defined,        9 bytes used
  255 variables available
```

## Keeping them {#saving}

`SAVE TO` *file*
:   writes all variables into *file*`.mem`, but arrays. `SAVE ALL LIKE` *pattern* `TO`, `SAVE ALL EXCEPT` *pattern* `TO` only some.

`RESTORE FROM` *file* [ `ADDITIVE` ]
:   makes them again. Without `ADDITIVE` all that are there go first. In a program they become variables of the procedure that has the `RESTORE`, at the prompt they are public.

```{.xbase .run}
amount = 12.5
when = ctod("12/26/86")
x = 1
save all except x to keep
amount = 0
restore from keep additive
? amount, when, x
restore from keep
? type("amount"), type("x")
```

```{.output}
        12.5 12/26/86          1
N U
```

The files are those of dBASE III PLUS.

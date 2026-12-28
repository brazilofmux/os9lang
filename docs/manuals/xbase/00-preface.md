# Preface {-}

This is the manual of xBase, one of the os9lang languages for NitrOS-9 Level 2 on the
Tandy Color Computer 3. It says what each command and each function does, what happens at the edges,
and where it is not like its models. It does not teach how to plan a database, but it has an example for nearly everything.

## What decides {-}

There is no standard for this language. Two programs decide what is right here:

- **dBASE III PLUS** for the prompt, for all commands that work on tables, for the screens and for the files.
- **Clipper**, Summer '87, for what it added to programs: functions of one's own, arrays, `FOR`, `BEGIN SEQUENCE`, menus.

Where these two do different things, the text says which of them is followed here. All that is not like either is in
chapter 18. A difference that is not named is a defect: please report it at
`github.com/brazilofmux/os9lang`.

## How this manual is checked {-}

Most examples are followed by what they write. All of those are run under NitrOS-9 in an emulator,
once on a 6309 and once on a 6809, and must write exactly that
(`tools/manual.py check xbase`). Screens are compared as a whole, on a PC and in the emulator, as far as the emulator
can be given their keys.

The programs among them are also run by dBASE III PLUS 1.1 itself, in an emulator of a PC, and by Harbour, a free Clipper
(`tools/manual.py referee xbase`). Where one of them writes something else, that is known to the test and named in the text.
Nothing here has been tried on a real CoCo yet.

## Conventions {-}

Programs have a grey ground, and what they write a bar at its side:

```{.xbase .run}
price = 19.99
? "Three cost", price * 3
```

```{.output}
Three cost         59.97
```

An example like this is a program, a file `prog.prg`, that is started with `xbase prog`. `?` begins a new line before
it writes; the empty line that this gives at the start of a program is left out here.

What is typed at the prompt looks the same. The text says that it is the prompt, and the prompt's points are not shown:

```{.xbase .run .prompt}
price = 19.99
? price * 3
```

```{.output}
        19.99
        59.97
```

| Written | Is |
|-----|------------------------|
| `LIST` | to be typed as it is; small letters do as well |
| *name* | to be replaced with something of yours |
| [ ... ] | may be left out |
| `ON` / `OFF` | one of the two |
| ... | may be repeated |

## The table members {-}

Many examples have the same table, and each of them begins with a fresh copy of it. This is how it was made. There are
two indexes for it, `members` by name and `cities` by city:

```{.xbase table="members"}
create members (name C 8, city C 8, since D, dues N 6 2, paid L)
do member with "Ada", "London", "12/10/85", 25, .t.
do member with "Grace", "New York", "12/09/84", 25, .f.
do member with "Konrad", "Berlin", "06/22/83", 12.5, .t.
do member with "Charles", "London", "12/26/82", 40, .f.
do member with "Hedy", "Vienna", "11/09/86", 12.5, .f.
index on name to members
index on city to cities
use

procedure member
parameters n, c, s, d, p
append blank
replace name with n, city with c, since with ctod(s)
replace dues with d, paid with p
```

```{.xbase .run .prompt}
use members
list
```

```{.output}
Record#  NAME     CITY     SINCE      DUES PAID
      1  Ada      London   12/10/85  25.00 .T.
      2  Grace    New York 12/09/84  25.00 .F.
      3  Konrad   Berlin   06/22/83  12.50 .T.
      4  Charles  London   12/26/82  40.00 .F.
      5  Hedy     Vienna   11/09/86  12.50 .F.
```

A second one is `payments`: what they have paid, in the order in which it came.

```{.xbase table="payments"}
create payments (name C 8, day D, amount N 6 2)
do paid with "Ada", "01/05/86", 25
do paid with "Konrad", "01/20/86", 10
do paid with "Ada", "01/07/87", 25
do paid with "Konrad", "02/01/87", 2.5
do paid with "Hedy", "03/15/87", 5

procedure paid
parameters n, d, a
append blank
replace name with n, day with ctod(d), amount with a
```

```{.xbase .run .prompt}
use payments
list
```

```{.output}
Record#  NAME     DAY      AMOUNT
      1  Ada      01/05/86  25.00
      2  Konrad   01/20/86  10.00
      3  Ada      01/07/87  25.00
      4  Konrad   02/01/87   2.50
      5  Hedy     03/15/87   5.00
```

# Limits {#limits}

| What | at most |
|---------------------------------------------|---------------|
| characters in a text, a text field | 254 |
| characters in a line, with those it goes on in | 510 |
| characters of a name | 10 |
| digits of a number that are exact | 15 |
| decimals | 15 |
| width in `STR()` | 120 |
| signs, brackets and functions inside of each other in an expression | 23 |
| variables | 256 |
| different names of variables, fields and procedures at a time | 600 |
| elements of an array | 2,000; memory has room for some 800 |
| `DO`s and functions inside of each other | 24 |
| `IF`s and loops inside of each other, in one program | 15 |
| `BEGIN SEQUENCE` inside of each other | 12 |
| files with programs that are read at a time | 16 |
| program, all files together | 128K |
| tables open | 10 |
| fields in a table | 128 |
| characters in a record | 4,000 |
| width of a number field | 19 |
| indexes open for a table | 7 |
| files open: tables, indexes, memos, locks | 14 |
| characters in a key | 100 |
| characters in the expression of an index | 220 |
| fields in `SORT` | 10 |
| variables for `SUM`, `AVERAGE` | 32 |
| memos longer than a line, side by side in `LIST` or `?` | 6 |
| characters in a memo | the disk |
| characters in the editor | 5,000 |
| characters of `KEYBOARD` | 64 |
| columns of a report | 24 |
| lines of a label, width, labels side by side | 16, 120, 15 |

Just below some of them, and just above:

```{.xbase .run .hidden as="none"}
on error ? message()
x = replicate("a", 254)
? len(x)
x = x + "a"
? len(str(1, 120))
? len(str(1, 121))
declare a[600]
? len(a)
declare b[2001]
use members
index on replicate("a", 100) to long
index on replicate("a", 101) to long
```

```{.output}
       254
Character string too long.
       120
Invalid function argument.
       600
Not an array, or it has no such element.
Index expression is too big.
```

```{.xbase .run .hidden as="clipper"}
n = 0
do deep
? n

procedure deep
n = n + 1
if n < 23
  do deep
endif
```

```{.output}
        23
```

```{.xbase .run as="none"}
on error ? message()
name = "v"
for i = 1 to 253
  name = "v" + ltrim(str(i))
  &name = i
next
one = 1
two = 2
? one, v253, type("two")
release v1
two = 2
? two
```

```{.output}
Out of memory variable slots.
         1        253 U
         2
```

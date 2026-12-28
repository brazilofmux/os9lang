# Commands {#commands}

## Words {#words}

A command begins with a **verb**, `LIST`, and may have **clauses** behind it, `FOR` *condition*, `TO PRINT`. In most commands their order does not matter.
Capitals and small letters are the same, but inside of texts.

Of a word with more than four letters the first four are enough, and so is each longer part of it: `APPE`, `APPEN`. `APPENT` is not known.
The same goes for functions.

```{.xbase .run as="dbase"}
use members
disp off name for recn() = 2
go 2
repl city with "Boston"
? city, subs(name, 2, 3)
```

```{.output}
 name
 Grace

Boston   rac
```

## Lines {#lines}

A command is one line. In a program a line that ends in `;` goes on in the next one. The blanks at the beginning of that line do not count; one
in front of the `;` does. At the prompt a line cannot go on.

```{.xbase .run as="dbase"}
? 1 + ;
  2, "one text ;
that goes on"
```

```{.output}
         3 one text that goes on
```

A line, with those that it goes on in, has at most 510 characters; what `&` puts in counts, too.

`*` *text* / `NOTE` *text*
:   a line that is only a remark.

`&&` *text*
:   a remark behind a command. Inside of quotation marks it is text.

```{.xbase .run as="clipper"}
* what a book costs with tax
price = 10              && dollars
? price * 1.07          && two decimals
note the end
? "a && b"
```

```{.output}
        10.70
a && b
```

## Names {#names}

Fields, variables, aliases, procedures and functions have names of letters, digits and `_`, with a letter or `_` first. **Only the first ten characters count**:
`customer_name` and `customer_number` are the same name. (dBASE III PLUS refuses longer ones.)

```{.xbase .run as="none"}
customer_name = "Ada"
customer_number = 17
? customer_name
```

```{.output}
        17
```

No word is forbidden as a name: `total = 5` is an assignment, although there is a command `TOTAL`. dBASE III PLUS takes it for the command. A procedure that is called `while` or `case` cannot be
called, as `DO WHILE` is something else.

A name is looked for among the fields of the selected table first, then among the variables. `M->`*name* or `MEMVAR->`*name* is the variable,
*alias*`->`*name* a field of another table, `FIELD->`*name* one of this table. A `LOCAL` variable goes before a field.

```{.xbase .run as="clipper"}
name = "a variable"
use members
? name, "/", m->name
name = "changed"
? name, "/", m->name, "/", members->name, "/", field->name
```

```{.output}
Ada      / a variable
Ada      / changed / Ada      / Ada
```

*name* `=` *value* always changes the variable. A field is changed by `REPLACE`.

## Macros {#macros}

`&`*name*
:   puts the text that the variable has into the line, before the line is read. A point behind the name ends it and is taken away.

With it the user can say what is a part of a command: a field, a condition, a file. It works everywhere in a line, inside of quotation marks, too.

```{.xbase .run as="dbase"}
use members
cond = 'city = "London"'
fld = "dues"
list off name, &fld for &cond
? "The field is &fld.!"
n = 2
v2 = "two"
i = "2"
? v&i
```

```{.output}
 name       dues
 Ada       25.00
 Charles   40.00

The field is dues!
two
```

It is text that is put in, not a value. Here is what that means, and what brackets are good for:

```{.xbase .run as="dbase"}
c = "3 + 1"
? &c * 2, (&c) * 2
```

```{.output}
         5          8
```

What was put in is not looked at for another `&`. If there is no such variable, or it is no text, the line has an error; inside of quotation marks the `&` and the name
just stay.

A line with a macro is read anew each time a program comes to it. Without one, commands that are used most are only read once, so they are faster (chapter 19).

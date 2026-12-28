# Programs and declarations {#blocks}

## The program {#program}

`program` *name* [`(`*name*`,` ...`)`] `;` *block* `.`
:   A program. The names in brackets are the files that it has to do with (section 11.2): `input` if it reads what is typed, `output` if it writes to the screen, and others, which must be declared as variables.

What follows the last `.` is not looked at.

A *block* has these parts, in this order; each may be missing but the last:

```
label ...       const ...       type ...       var ...
procedures and functions
begin ... end
```

## label and const {#label-const}

`label` *number* `,` ... `;`
:   Declares the labels for `goto` in this block, from 0 to 9999 (section 8.6). Each must then stand before a statement of it.

`const` *name* `=` *value* `;` ...
:   Names for values: a number, a character, a string, a value of an enumeration, or the name of another constant, with a sign before it if it is a number. No other expressions.

```{.pascal .run}
const
   width = 10;
   left = -width;
   mark = '*';
   title = 'Sales';
begin
   writeln(title, mark, left:1)
end.
```

```{.output}
Sales*-10
```

`true`, `false` and `maxint` are constants that are there already.

## type and var {#type-var}

`type` *name* `=` *type* `;` ...
:   Names for types. Chapters 5, 6 and 10 say what there is.

`var` *name* `,` ... `:` *type* `;` ...
:   Variables. At first a variable has no value, and must be given one before it is used. This mistake is not noticed (section 14.3).

```{.pascal .run}
type
   price = 0..999;
var
   old, new: price;
begin
   old := 5;
   new := old * 2;
   writeln(old:1, ' ', new:1)
end.
```

```{.output}
5 10
```

Here `new`, a procedure that is there already, is a variable.

## Where a name is known {#scope}

A name is known in the block where it is declared, from its declaration on, and in the procedures inside of that block. One declared inside with the same name hides it there. In one block a name can be declared only once, and in all of a block it has one meaning: it cannot be used
as the outer one first and then be declared.

```{.pascal .run}
var
   n: integer;

procedure inner;
var
   n: char;
begin
   n := 'x';
   writeln(n)
end;

begin
   n := 1;
   inner;
   writeln(n:1)
end.
```

```{.output}
x
1
```

```{.pascal .run}
var
   a: integer;
   A: char;
begin
end.
```

```{.output}
p7: line 3: identifier declared twice in this block
```

Variables of a procedure are there while it runs, and each call has its own. Those of the program are there all the time.

# Statements {#statements}

## Assignment {#assignment}

*variable* `:=` *expression*
:   The types must be the same, or fit: an integer for a real, a value of the whole type for a subrange if it is in it, a string of the same length, sets whose elements have one type.

In a function, *its name* `:=` *expression* sets its result.

## Compound and empty {#compound}

`begin` *statement* `;` ... `end`
:   Several statements as one.

A `;` separates statements; it does not end them. Before `end` it does no harm, as there may be an empty statement, but before `else` it is an error:

```{.pascal .run}
var
   n: integer;
begin
   n := 1;
   if n = 1 then writeln('one');
   else writeln('not one')
end.
```

```{.output}
p7: line 6: "end" expected
```

## if {#if}

`if` *condition* `then` *statement* [`else` *statement*]
:   An `else` belongs to the last `if` before it that has none.

```{.pascal .run}
var
   n: integer;
begin
   n := 5;
   if n > 3 then
      if n > 8 then writeln('large')
      else writeln('between')
end.
```

```{.output}
between
```

## case {#case}

`case` *value* `of` *constant*`,` ... `:` *statement* `;` ... `end`
:   Does the statement that has the value. The value is of an ordinal type; the constants must all be different, and stand one by one.

```{.pascal .run}
var
   n: integer;
begin
   for n := 1 to 4 do
      case n of
         1: write('one ');
         2, 3: write('some ');
         4: writeln('many')
      end
end.
```

```{.output}
one some some many
```

If no constant is the value it is an error, not nothing. (`otherwise` is an extension: section 13.2.)

```{.pascal .run .differs}
var
   n: integer;
begin
   n := 9;
   case n of
      1: writeln('one');
      2: writeln('two')
   end
end.
```

```{.output}
crun: line 5: no case constant matches the selector
```

## Loops {#loops}

`while` *condition* `do` *statement*
:   As long as the condition is true; it is looked at before each time.

`repeat` *statement* `;` ... `until` *condition*
:   Until the condition is true; it is looked at after each time, so the statements are done at least once.

`for` *variable* `:=` *first* `to` *last* `do` *statement*
:   For each value from *first* up to *last*; with `downto` down to it. Both are worked out once, at the beginning. If there is no value between, it does nothing.

```{.pascal .run}
var
   i, n: integer;
   c: char;
begin
   for i := 3 downto 1 do write(i:2);
   for c := 'a' to 'e' do write(c:2);
   for i := 2 to 1 do write('never');
   writeln;
   n := 100;
   while n > 0 do n := n div 2;
   repeat n := n + 3 until n > 10;
   writeln(n:1)
end.
```

```{.output}
 3 2 1 a b c d e
12
```

`to`, `downto`, `do`, `until`
:   Parts of these statements.

The variable of a `for` must be a simple one of an ordinal type, declared in the same block. Nothing may change it: not the statement, and not a procedure of that block either, whether it is called there or not. After the loop it has no value that a program can rely on.

```{.pascal .run}
var
   i: integer;
begin
   for i := 1 to 10 do
      if i = 5 then i := 10
end.
```

```{.output}
p7: line 5: the control variable of a for statement is threatened
```

## goto {#goto}

`goto` *label*
:   Goes on at the statement with this label. It can lead out of loops and out of procedures, but not into another statement.

*label* `:` *statement*
:   The label must have been declared in this block (section 4.2).

```{.pascal .run}
label
   1;
var
   n: integer;

procedure look(k: integer);
begin
   if k * k > 50 then goto 1;
   writeln(k:1)
end;

begin
   for n := 6 to 100 do look(n);
   writeln('never');
1: writeln('done')
end.
```

```{.output}
6
7
done
```

```{.pascal .run .differs}
label
   5;
begin
   goto 5;
   if true then
      5: writeln('inside')
end.
```

```{.output}
p7: line 6: goto into a statement that does not contain it
```

## with {#with}

`with` *record* `,` ... `do` *statement*
:   In the statement the fields can be named without the record. Which record it is, is worked out once, at the beginning.

```{.pascal .run}
type
   date = record
             day, month: integer
          end;
var
   a: array [1..2] of date;
   i: integer;
begin
   i := 1;
   with a[i] do begin
      day := 24;
      i := 2;
      month := 12
   end;
   writeln(a[1].day:1, '.', a[1].month:1)
end.
```

```{.output}
24.12
```

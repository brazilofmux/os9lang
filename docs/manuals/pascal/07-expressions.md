# Expressions {#expressions}

## The operators {#operators}

Those further up bind more strongly; of the same line the left one goes first:

```
not
*   /   div   mod   and
+   -   or
=   <>   <   >   <=   >=   in
```

So `and` and `or` bind more strongly than comparisons, which need brackets beside them. A sign may only stand at the beginning, before a whole term: `-3 + 1` is -2, but `3 * -2` is refused, and must be `3 * (-2)`. Two comparisons in a row need brackets, too.

```{.pascal .run}
var
   n: integer;
begin
   n := 5;
   writeln(1 + 2 * 3 - 4 div 2:1, ' ', -3 + 1:1, ' ', 3 * (-2):1);
   writeln((n > 3) and (n < 9), not odd(n))
end.
```

```{.output}
5 -2 -6
 TrueFalse
```

```{.pascal .run}
var
   n: integer;
begin
   n := 5;
   if n > 3 and n < 9 then writeln('yes')
end.
```

```{.output}
p7: line 5: boolean expression expected
```

## Arithmetic {#arithmetic}

`+`, `-`, `*`
:   With integers the result is an integer; if one of the two is a real, it is a real.

`/`
:   A quotient, always a real. Division by zero is an error.

`div`
:   A quotient of integers without its fraction: towards 0.

`mod`
:   `i mod j` is what is left of *i* so that it is from 0 to *j* - 1: never negative, also if *i* is. *j* must be greater than 0.

```{.pascal .run}
begin
   writeln(7 / 2:1:2, ' ', 7 div 2:1, ' ', -7 div 2:1, ' ',
           7 mod 3:1, ' ', (-7) mod 3:1)
end.
```

```{.output}
3.50 3 -3 1 2
```

An integer that becomes too large is an error, and not a wrong number:

```{.pascal .run .differs}
var
   n: integer;
begin
   n := 200;
   writeln(n * 100:1);
   writeln(n * 200:1)
end.
```

```{.output}
20000
crun: line 6: integer overflow
```

To calculate with larger ones use reals, which have whole numbers up to 9007199254740992 exactly: `200.0 * n`.

-32768 is a number that can be calculated, though the standard has only those down to `-maxint`. It cannot be written in a program, only as `-maxint - 1`, and `-32768 div (-1)` is not noticed as an error.

An integer can stand wherever a real is wanted; a real becomes an integer only with `trunc` or `round`.

```{.pascal .run}
var
   n: integer;
begin
   n := 2.0
end.
```

```{.output}
p7: line 4: types do not match
```

## Truth {#boolean}

`and`, `or`, `not`
:   With booleans, and nothing else.

Both sides of `and` and `or` are not always worked out: if the first one decides, the second is left. The standard leaves this open, so a program that is to run elsewhere must not need it.

```{.pascal .run}
var
   a: array [1..3] of integer;
   i: integer;
begin
   for i := 1 to 3 do a[i] := i * i;
   i := 1;
   while (i <= 3) and (a[i] <> 7) do i := i + 1;
   writeln(i:1)
end.
```

```{.output}
4
```

## Comparing {#comparing}

`=`, `<>`, `<`, `>`, `<=`, `>=`
:   For two simple values of the same type, an integer and a real, or two strings of the same length. Sets have all but `<` and `>`, and pointers only `=` and `<>`. Arrays, records and files cannot be compared. The result is a `boolean`.

```{.pascal .run}
begin
   writeln('a' < 'b', 1 = 1.0, 'abc' >= 'abd', true > false)
end.
```

```{.output}
 True TrueFalse True
```

## The order {#order}

What is worked out first in an expression is the left side of an operator, and the first of several arguments. The standard leaves that open as well.

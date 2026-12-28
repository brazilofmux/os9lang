# The text of a program {#text}

## Names and words {#names}

A source is a file of lines, as NitrOS-9's editors write them. Blanks, tabs and ends of lines separate words, and there may be any number of them. Capitals and small letters are the same, but in strings.

A name is made of letters and digits, and begins with a letter. It can have 63 characters, and all of them count. `_` is not allowed.

```{.pascal .run}
var
   total1, Total2: integer;
BEGIN
   TOTAL1 := 5;
   total2 := 6;
   WriteLn(Total1 + total2:1)
END.
```

```{.output}
11
```

```{.pascal .run .differs}
var
   my_total: integer;
begin
end.
```

```{.output}
p7: line 2: character not allowed here
```

These words belong to the language, and cannot be names:

```
and        array      begin      case       const      div
do         downto     else       end        file       for
function   goto       if         in         label      mod
nil        not        of         or         packed     procedure
program    record     repeat     set        then       to
type       until      var        while      with
```

Names such as `integer` and `writeln` are known at the start, but a program can declare them as something else, which then hides them.

## Numbers {#numbers}

A number with digits only is an integer, up to 32767, `maxint`. One with a point or an exponent is a real. There must be digits on both sides of the point; `e` stands for "times ten to the power of".

```{.pascal .run}
begin
   writeln(007:1, ' ', 1.5:1:1, ' ', 1e3:1:1, ' ', 25E-1:1:1)
end.
```

```{.output}
7 1.5 1000.0 2.5
```

```{.pascal .run .differs}
begin
   writeln(32768)
end.
```

```{.output}
p7: line 2: integer too large
```

A larger one is still possible as a real, `32768.0`. A number must not touch a letter behind it: `10mod 3` is refused.

## Characters and strings {#strings-text}

One character between `'` is of the type `char`; two or more are a string, whose type is `packed array [1..n] of char` (section 6.2). A `'` itself is written twice. A string must end on its line, has at least one character, and at most 255.

```{.pascal .run}
begin
   writeln('it''s ', 'x', '''')
end.
```

```{.output}
it's x'
```

## Comments {#comments}

What stands between `{` and `}`, or between `(*` and `*)`, counts as a blank. A comment ends at the first of `}` or `*)`, whichever began it, so none can be inside another.

```{.pascal .run .differs}
begin
   { one *) writeln(1:1); (* two }
   writeln(2:1)
end.
```

```{.output}
1
2
```

A comment whose first character is `$` holds directives (chapter 13).

## Other ways to write {#alternatives}

For keyboards without all characters: `(.` and `.)` for `[` and `]`, and `@` for `^`.

```{.pascal .run .differs}
var
   a: array (.1..2.) of integer;
   p: @integer;
begin
   a(.1.) := 7;
   new(p);
   p@ := a[1];
   writeln(p^:1)
end.
```

```{.output}
7
```

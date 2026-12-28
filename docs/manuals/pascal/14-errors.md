# Errors while a program runs {#errors}

## Messages {#run-messages}

`crun: line 7: ` and one of these. The number is that of the line in the source.

| Message | |
|-----------------------------|-----------------------------|
| index out of range | also of `pack` and `unpack` |
| value out of range | for a subrange, `chr`, `succ`, `pred` |
| set element out of range | below 0, above 255, or not in the type of the set |
| integer overflow | above 32767 or below -32768 |
| division by zero | `/` and `div` |
| mod by a divisor that is not positive | |
| this number is too large | a real result |
| trunc of a number too large, round of a number too large | |
| ln of a number not greater than zero, sqrt of a negative number | |
| no case constant matches the selector | `case` |
| nil pointer dereferenced, dispose of nil | |
| file not open for reading, file not open for writing | before `reset`, before `rewrite` |
| read past the end of a file | also `eoln` there |
| put with the file buffer undefined | *f*`^` has got no value |
| reset of a file never written | |
| cannot open the file | not there, or not allowed |
| a digit was expected, integer too large, real too large | when reading a number |
| field width less than 1, fraction digits less than 1 | in `write` |
| out of memory | `new`, or `crun` finds no room for a page of code |
| stack overflow | too many calls in one another, or too large variables in procedures |

The status is 2, so a procedure of the shell can notice it. A few messages come before a program begins: `not a program for a 6309` (or `6809`), `needs a 6309`, `needs a newer crun`, `needs its crunlib`.

```{.pascal .run .differs}
procedure deeper(n: integer);
var
   a: array [1..500] of integer;
begin
   a[1] := n;
   deeper(n + 1)
end;

begin
   deeper(1)
end.
```

```{.output}
crun: line 5: stack overflow
```

## The standard's list {#error-list}

The standard lists 60 errors, and wants to know which of them a compiler treats and how. All not named below are found: while the program runs, or by the compiler if the value is a constant there.

These are **not found**:

| | |
|------|-----------------------------------------------|
| D.2 | a field of a variant that is not the one of the tag |
| D.4 | a pointer without a value; one that is `nil` by chance is found, as global ones are at first |
| D.5, D.6 | `dispose` of a variable that a `var` parameter or a `with` still uses, and `get` or `put` of a file whose *f*`^` is one |
| D.19 to D.22, D.25 | another variant than the one that was given to `new` or `dispose`; it does no harm here |
| D.24 | `dispose` of a pointer without a value, or twice of the same variable |
| D.27, D.30 | elements without a value in `pack` and `unpack` |
| D.43 | a variable without a value in an expression |
| D.47 | only `-32768 div (-1)` |
| D.48 | a function that ends without a result |

## Variables without a value {#undefined}

This is the one of these that happens most. The variables of the program are 0, `false`, or the character 0 at the start, but one should not rely on that. Those of a procedure have whatever was in that memory before:

```{.pascal}
procedure wrong;
var
   n: integer;
begin
   n := n + 1;
   writeln(n)
end;
```

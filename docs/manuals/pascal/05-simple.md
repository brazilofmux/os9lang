# Simple types {#simple}

## Numbers, characters, truth {#basic-types}

| Type | Values | Bytes |
|------|--------------------|----|
| `integer` | -32767 to 32767 (but see section 7.2) | 2 |
| `real` | 0, and about 2.2e-308 to 1.8e308 with 15 digits, with either sign | 8 |
| `char` | 256 characters, 0 to 255 | 2, packed 1 |
| `boolean` | `false`, `true` | 2, packed 1 |

`integer`, `real`, `char`, `boolean`
:   The names of these types.

`true`, `false`
:   The two values of `boolean`.

`maxint`
:   32767, the largest integer.

```{.pascal .run .differs}
var
   x: real;
begin
   writeln(maxint);
   x := 1 / 3;
   writeln(x);
   writeln(ord('A'):1, ' ', false < true)
end.
```

```{.output}
      32767
 3.333333333333333e-01
65  True
```

Reals have the form of IEEE 754 with 64 bits. A result of `+ - * /` is the nearest real. There is no infinity: a result that is too large is an error. One that is too small becomes less exact, and then 0.

The characters are those of the CoCo's text screen; 32 to 126 are ASCII's. The letters follow one another without a gap, and so do the digits.

All these but `real` are *ordinal types*: each value has a number, its next and the one before (section 12.3).

## Enumerations {#enumerations}

`(`*name*`,` ...`)`
:   A type whose values are these names, in this order. The first has the number 0.

```{.pascal .run}
type
   colour = (red, green, blue);
var
   c: colour;
begin
   for c := red to blue do write(ord(c):2);
   writeln;
   c := green;
   if c < blue then writeln('green comes before blue')
end.
```

```{.output}
 0 1 2
green comes before blue
```

A value of an enumeration cannot be written or read, only its number. The names are known in the block of the type, so another type cannot have the same ones.

## Subranges {#subranges}

*first*`..`*last*
:   A part of an ordinal type, with constants as bounds. Whatever is assigned must be in it, or it is an error:

```{.pascal .run}
type
   month = 1..12;
var
   m: month;
   k: integer;
begin
   k := 12;
   m := k;
   writeln(m:1, ' ', m + 1:1);
   m := k + 1
end.
```

```{.output}
12 13
crun: line 10: value out of range
```

In an expression a value of a subrange is one of the whole type, so `m + 1` is no error yet. A subrange takes 2 bytes, but in a packed array 1 if its bounds are from 0 to 255. If the value is a constant the compiler notices:

```{.pascal .run}
var
   m: 1..12;
begin
   m := 13
end.
```

```{.output}
p7: line 4: value out of range
```

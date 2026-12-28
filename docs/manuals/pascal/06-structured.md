# Structured types {#structured}

## Arrays {#arrays}

`array` `[`*index*`,` ...`] of` *type*
:   An element for each value of the index, which is an ordinal type: a subrange, an enumeration, `char` or `boolean`, but not all of `integer`. With several indexes it is an array of arrays: `a[i, j]` and `a[i][j]` are the same.

```{.pascal .run}
type
   day = (mon, tue, wed);
var
   hours: array [day, 1..2] of integer;
   d: day;
   count: array [char] of integer;
begin
   for d := mon to wed do begin
      hours[d, 1] := 4;
      hours[d][2] := ord(d)
   end;
   count['x'] := 3;
   writeln(hours[tue, 1] + hours[wed, 2] + count['x']:1)
end.
```

```{.output}
9
```

An index outside is an error:

```{.pascal .run}
var
   a: array [1..3] of integer;
   i: integer;
begin
   for i := 1 to 4 do a[i] := i
end.
```

```{.output}
crun: line 5: index out of range
```

A whole array can be assigned to another of the same type: the types must have the same name, or the variables must have been declared together. Two types that only look alike are different.

```{.pascal .run}
type
   row = array [1..3] of integer;
var
   a, b: row;
begin
   a[1] := 5; a[2] := 6; a[3] := 7;
   b := a;
   writeln(b[3]:1)
end.
```

```{.output}
7
```

```{.pascal .run .differs}
var
   a: array [1..3] of integer;
   b: array [1..3] of integer;
begin
   b := a
end.
```

```{.output}
p7: line 5: types do not match
```

## packed, and strings {#packed}

`packed`
:   Before `array`, `record`, `set` or `file`: it is to take little room. An array of `char`, `boolean`, a small enumeration or a subrange within 0..255 then has one byte for each element instead of two. For all others it changes nothing.

An element of something packed cannot be given to a `var` parameter:

```{.pascal .run .differs}
var
   s: packed array [1..3] of char;

procedure change(var c: char);
begin
   c := 'x'
end;

begin
   change(s[1])
end.
```

```{.output}
p7: line 10: an element of a packed structure cannot be a variable parameter
```

A `packed array [1..`*n*`] of char` with *n* above 1 is a *string type*. Only these can be written as a whole, compared with `<` and the like, and be given a string, which must have just as many characters:

```{.pascal .run}
type
   name = packed array [1..5] of char;
var
   a, b: name;
begin
   a := 'Moe  ';
   b := 'Larry';
   if b < a then writeln(b, ' comes before ', a, '!');
   writeln(a = 'Moe  ')
end.
```

```{.output}
Larry comes before Moe  !
 True
```

```{.pascal .run .differs}
var
   s: packed array [1..5] of char;
begin
   s := 'Moe'
end.
```

```{.output}
p7: line 4: types do not match
```

Strings are compared by the numbers of their characters, from the left: all capitals come before all small letters. A string cannot be read as a whole; its characters must be read one by one.

`pack(`*a*`,` *i*`,` *z*`)`
:   Fills the packed array *z* from the array *a*, whose elements have the same type, beginning with `a[i]`.

`unpack(`*z*`,` *a*`,` *i*`)`
:   The other way: all of *z* goes into *a*, from `a[i]` on.

```{.pascal .run}
var
   a: array [0..9] of char;
   z: packed array [1..4] of char;
   i: integer;
begin
   for i := 0 to 9 do a[i] := chr(ord('0') + i);
   pack(a, 3, z);
   writeln(z);
   z := 'wxyz';
   unpack(z, a, 6);
   for i := 0 to 9 do write(a[i]);
   writeln
end.
```

```{.output}
3456
012345wxyz
```

## Records {#records}

`record` *name* `,` ... `:` *type* `;` ... `end`
:   Several fields, each with its own type. `r.name` is a field. A record can be assigned as a whole, but not compared.

```{.pascal .run}
type
   point = record
              x, y: integer
           end;
var
   p, q: point;
begin
   p.x := 3;
   p.y := 4;
   q := p;
   q.y := q.y + 1;
   writeln(p.y:1, ' ', q.x:1, ' ', q.y:1)
end.
```

```{.output}
4 3 5
```

`case` [*tag* `:`] *type* `of` *constants* `: (`*fields*`)` `;` ... 
:   As the last part of a record: *variants*, of which only one is there at a time. They share the same memory. The *tag* is a field that says which one; without it nothing does. All values of the tag's type must be there, each once; brackets with nothing between them are for a variant without fields.

```{.pascal .run}
type
   kind = (circle, box, dot);
   shape = record
              n: integer;
              case k: kind of
                 circle: (r: integer);
                 box: (w, h: integer);
                 dot: ()
           end;
var
   s: shape;

function area(s: shape): integer;
begin
   case s.k of
      circle: area := 3 * sqr(s.r);
      box: area := s.w * s.h;
      dot: area := 0
   end
end;

begin
   s.k := box;
   s.w := 4;
   s.h := 5;
   writeln(area(s):1);
   s.k := circle;
   s.r := 2;
   writeln(area(s):1)
end.
```

```{.output}
20
12
```

```{.pascal .run .differs}
type
   shape = record
              case big: boolean of
                 true: (size: integer)
           end;
begin
end.
```

```{.output}
p7: line 5: the tag constants must cover the tag type, once each
```

That a field of the wrong variant is used is not noticed.

## Sets {#sets}

`set` `of` *type*
:   Any number of values of an ordinal type whose numbers are from 0 to 255: `char`, `boolean`, an enumeration, a subrange such as `1..100`. A set takes 32 bytes, whatever its type.

`[`*value*`,` *first*`..`*last*`,` ...`]`
:   A set with these values. `[]` is the empty one, and `5..3` has nothing in it.

| Operator | |
|-----|--------------------------------|
| `+` `*` `-` | what is in one of the two; in both; in the first but not in the second |
| `=` `<>` | the same; not the same |
| `<=` `>=` | all of the first is in the second; the other way |
| *x* `in` *s* | is *x* in the set? |

`in`
:   See the table. *x* may be any value of the type, also one that no such set can have; then it is `false`.

```{.pascal .run}
var
   vowels, word, all: set of char;
   c: char;
begin
   vowels := ['a', 'e', 'i', 'o', 'u'];
   word := ['p', 'a', 's', 'c', 'l'];
   all := vowels + word;
   for c := 'a' to 'z' do if c in all then write(c);
   writeln;
   writeln(word * vowels = ['a'], ['p'..'s'] <= word, 'z' in word)
end.
```

```{.output}
aceilopsu
 TrueFalseFalse
```

```{.pascal .run}
type
   s = set of 0..300;
begin
end.
```

```{.output}
p7: line 2: set elements must lie in 0..255
```

# Pointers {#pointers}

## new and dispose {#new}

`^`*type*
:   A pointer to a variable of this type, whose name may be declared later in the same `type` part. That is how a record can point to another of its kind.

*p*`^`
:   The variable to which *p* points.

`nil`
:   A pointer to nothing, for every pointer type.

`new(`*p*`)`
:   Makes a variable, and lets *p* point to it. If there is no memory left it is an error.

`dispose(`*p*`)`
:   Gives the variable back. Nothing may point to it any more, also no `var` parameter and no `with`.

```{.pascal .run}
type
   link = ^node;
   node = record
             value: integer;
             next: link
          end;
var
   list, p: link;
   i: integer;
begin
   list := nil;
   for i := 1 to 5 do begin
      new(p);
      p^.value := i * i;
      p^.next := list;
      list := p
   end;
   while list <> nil do begin
      write(list^.value:1, ' ');
      p := list;
      list := list^.next;
      dispose(p)
   end;
   writeln
end.
```

```{.output}
25 16 9 4 1 
```

`p^` with `nil` is an error:

```{.pascal .run}
var
   p: ^integer;
begin
   p := nil;
   p^ := 5
end.
```

```{.output}
crun: line 5: nil pointer dereferenced
```

But a pointer that has no value yet, or whose variable was given back, is not noticed: a program that uses one can ruin its memory. A pointer can only be assigned and compared with `=` and `<>`; there is no way to get the address of a variable that was declared.

## Records with variants {#new-variants}

`new(`*p*`,` *constant*`,` ...`)`, `dispose(`*p*`,` *constant*`,` ...`)`
:   For a record with variants: only this one is to be used. The constants are those of the tags, from the outside in. This does not set the tag. Here it makes room for all variants just the same, so that nothing goes wrong with a wrong one, and nothing is saved either.

```{.pascal .run}
type
   item = record
             case number: boolean of
                true: (n: integer);
                false: (c: char)
          end;
var
   p: ^item;
begin
   new(p, true);
   p^.number := true;
   p^.n := 42;
   writeln(p^.n:1);
   dispose(p, true)
end.
```

```{.output}
42
```

A variable takes 2 bytes more than its type, and is always even. Section 2.2 says how much there is. What was given back is used again.

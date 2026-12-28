# Directives and extensions {#extensions}

## Directives {#directives}

A comment that begins with `$` holds letters, each with `+` for on or `-` for off, and commas between them. These two mean something; others are passed over.

`{$E+}`
:   Allows the extensions of the next section. It must stand before the word `program`, or at least before the first one is used.

`{$L+}`
:   `pc` writes each line of the source with its number, until `{$L-}`.

```{.pascal file="listed.pas"}
{$L+}
program listed(output);
begin
   writeln('hey')
end.
```

```{.pascal .run .shell}
pc listed
```

```{.output}
     1  {$L+}
     2  program listed(output);
     3  begin
     4     writeln('hey')
     5  end.
```

## With {$E+} {#e-plus}

These are not of the standard. They are as in Pascal/VS and Stanford Pascal.

`reset(`*f*`,` *name*`)`, `rewrite(`*f*`,` *name*`)`
:   Opens the file with this name, a string or a variable of a string type. Blanks at its end do not count. It stays on the disk.

`otherwise` *statement* `;` ...
:   In a `case`, as its last part: what is done if no constant is the value.

`halt` [`(`*n*`)`]
:   Ends the program, from anywhere, with the status *n*, or 0.

```{.pascal .run .differs}
{$E+}
program extras(output);
type
   name = packed array [1..8] of char;
var
   f: text;
   n: name;
   i: integer;
begin
   n := 'notes   ';
   rewrite(f, n);
   writeln(f, 'from the disk');
   reset(f, 'notes');
   while not eoln(f) do begin
      write(f^);
      get(f)
   end;
   writeln;
   for i := 1 to 3 do
      case i of
         2: writeln('two')
         otherwise write(i:1, ' is '); writeln('not two')
      end;
   halt(0);
   writeln('never')
end.
```

```{.output}
from the disk
1 is not two
two
3 is not two
```

Without the directive these words are names like others:

```{.pascal .run .differs}
begin
   halt
end.
```

```{.output}
p7: line 2: identifier not declared: halt
```

If the program declares something of its own with one of these names, that is taken, also with `{$E+}`.

The word `external` in the place of a procedure's block is accepted with `{$E+}`, too, but there is nothing yet that it could be linked with: `c3: not defined`.

# Files {#files}

## File types {#file-types}

`file` `of` *type*
:   Any number of elements of this type, one after the other, on a disk or another device. The type has no file in it.

`text`
:   A file of characters in lines. It is more than a `file of char`, which has no lines.

A file is written from the beginning to the end, or read so. A variable of a file type can only be a `var` parameter; it cannot be assigned.

`rewrite(`*f*`)`
:   Makes the file empty, to be written.

`reset(`*f*`)`
:   Goes to its beginning, to read it. A file must have been written, or be one that is on the disk.

`eof(`*f*`)`
:   Is there nothing more to read? Without *f*: `input`.

`read(`*f*`,` *variable*`,` ...`)`, `write(`*f*`,` *expression*`,` ...`)`
:   The next elements. (More for `text` in the sections 11.4 and 11.5.)

```{.pascal .run}
type
   part = record
             number: integer;
             price: real
          end;
var
   f: file of part;
   p: part;
   i: integer;
   sum: real;
begin
   rewrite(f);
   for i := 1 to 3 do begin
      p.number := i;
      p.price := i * 1.25;
      write(f, p)
   end;
   reset(f);
   sum := 0;
   while not eof(f) do begin
      read(f, p);
      sum := sum + p.price
   end;
   writeln(sum:1:2)
end.
```

```{.output}
7.50
```

13 files can be open at the same time, besides `input` and `output`.

## Files on the disk {#files-names}

A file that is not named in the program's heading is temporary: it is in the data directory while the program runs, or, if it is small, only in memory, and is gone at its end.

One that is named in the heading is that whose name stands on the command line: the first name for the first such file, and so on. `input` and `output` do not count: they are what the shell gives.

This is `copy.pas`:

```{.pascal file="copy.pas"}
program copy(source, copied, output);
var
   source, copied: text;
   c: char;
   n: integer;
begin
   reset(source);
   rewrite(copied);
   n := 0;
   while not eof(source) do begin
      while not eoln(source) do begin
         read(source, c);
         write(copied, c)
      end;
      readln(source);
      writeln(copied);
      n := n + 1
   end;
   writeln(n:1, ' lines')
end.
```

With a file `poem`:

```{.pascal file="poem"}
Roses are red,
this one is not.
```

```{.pascal .run .shell}
pc copy
crun copy poem again
crun copy again third
```

```{.output}
2 lines
2 lines
```

`rewrite` deletes what was there. If no name was given on the command line the file is a temporary one. A device can be a file, too: `crun copy poem /p` prints it.

```{.pascal file="show.pas"}
program show(f, output);
var
   f: text;
begin
   reset(f);
   writeln(f^)
end.
```

```{.pascal .run .shell}
pc show
crun show nothere
```

```{.output}
crun: line 5: cannot open the file
```

How to give a file a name in the program is in section 13.2.

Other names in the heading, of variables that are not files, are allowed and mean nothing.

## The buffer: f^, get, put {#buffer}

*f*`^`
:   When reading, the element that comes next, which can be looked at before it is read. When writing, a variable for the next one.

`get(`*f*`)`
:   Goes on to the next element.

`put(`*f*`)`
:   Writes *f*`^`, which has no value then.

`read(f, x)` is the same as `x := f^; get(f)`, and `write(f, x)` as `f^ := x; put(f)`.

```{.pascal .run}
var
   f: file of integer;
   i: integer;
begin
   rewrite(f);
   for i := 1 to 5 do begin
      f^ := i * 11;
      put(f)
   end;
   reset(f);
   while f^ < 30 do get(f);
   writeln(f^:1)
end.
```

```{.output}
33
```

When something is read from the disk or typed, the program waits only when it uses *f*`^`, `eof` or `eoln`, not at the `reset` or `readln` before. So a question can be written before its answer is wanted.

## Reading text {#read}

`eoln(`*f*`)`
:   Is this the end of a line? Without *f*: `input`. At the end of the file it is an error.

`read(`*f*`,` *variable*`,` ...`)`
:   For each variable: a `char` gets the next character. An `integer` or `real` gets a number: blanks and ends of lines before it are skipped, and it ends before the first character that does not belong to it. No other types. Without *f*: `input`.

`readln(`*f*`,` *variable*`,` ...`)`
:   The same, and then goes to the beginning of the next line.

`input`
:   What is typed, or what the shell sends. It is open from the beginning.

The end of a line is read as a blank, never as a character of its own: `eoln` must be asked before.

```{.pascal .run input="3 apples; 12.5 1e2x"}
var
   n: integer;
   c: char;
   x, y: real;
begin
   read(n);
   write(n:1, ':');
   while not eoln do begin
      read(c);
      write(c)
   end;
   writeln;
   readln;
   read(x, y);
   writeln(x:1:1, ' ', y:1:1, ' ', input^)
end.
```

```{.output}
3: apples
12.5 100.0 x
```

(The first line that is typed here is `3 apples`, the second one `12.5 1e2x`.) If there is no number it is an error:

```{.pascal .run input="apples"}
var
   n: integer;
begin
   read(n)
end.
```

```{.output}
crun: line 4: a digit was expected
```

At a terminal the Escape key at the beginning of a line is the end of the file.

## Writing text {#write}

`write(`*f*`,` *expression* [`:` *width* [`:` *digits*]]`,` ...`)`
:   Writes each: an integer, a real, a `char`, a `boolean` or a string. Without *f*: `output`.

`writeln(`*f*`,` ...`)`
:   The same, and then ends the line.

`page(`*f*`)`
:   Writes a form feed, the character 12, after the end of the line if one is not yet ended. A printer begins a new page, and the screen is cleared. Without *f*: `output`.

`output`
:   The screen, or where the shell sends it. It is open from the beginning. What is written waits until a line has ended or something is typed.

The *width* is the least number of characters; blanks come at the left. Without it:

| Type | Width | |
|------|----|-------------------------|
| `integer` | 11 | |
| `real` | 22 | ` 1.234500000000000e+01` |
| `boolean` | 5 | ` True`, `False` |
| `char`, string | as many as it has | |

- A number takes more room if it needs that.
- A string or `boolean` that is longer than the width is cut off.
- A real with *digits* is written with a point and so many digits behind it.
- A real without *digits* has an exponent, and as many digits as fit in the width: 1 before the point, and at least 1 behind it. If the exponent needs three digits, there is one digit less.
- *width* and *digits* must be at least 1. So `x:1:0` is an error; `round(x)` does it.

```{.pascal .run .differs}
begin
   writeln(42, 42:5, 42:1, -12345:3);
   writeln('Moe', 'Moe':5, 'Moe':2, 'x':3, true:3, false:7);
   writeln(12.345);
   writeln(12.345:10, 12.345:1);
   writeln(12.345:8:2, 12.345:1:1, -0.5:1:3);
   writeln(1e-100)
end.
```

```{.output}
         42   4242-12345
Moe  MoeMo  xTru  False
 1.234500000000000e+01
 1.235e+01 1.2e+01
   12.3512.3-0.500
 1.00000000000000e-100
```

Reals are rounded from all their digits, and a half goes away from 0: `0.25:1:1` is `0.3`. But 12.345 has no exact value in binary; the nearest one is just above.

```{.pascal .run .differs}
var
   n: integer;
begin
   n := 0;
   writeln(5:n)
end.
```

```{.output}
crun: line 5: field width less than 1
```

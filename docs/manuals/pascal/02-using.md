# Using it {#using}

## The compiler {#pc}

```
pc [options] prog [-o name]
```

compiles `prog.pas` into `prog`. The ending can be left out. A program is one file.

`-o` *name*
:   The program's name, if it is not to be that of the source.

`-f` *list*
:   Only the procedures and functions whose names are in the file *list* become machine code, and the others P-code, which is smaller but slower.

`-p` *list*
:   Which procedures and functions are to share a page (section 15.3).

`-c`
:   Makes only *prog*`.o`, not yet a program.

`c89 prog.pas` does the same, but makes only P-code: the smallest program (section 15.1).

```{.pascal file="six.pas"}
program six(output);
begin
   writeln(6 * 7:1)
end.
```

```{.pascal .run .shell}
pc six
crun six
pc six.pas -o answer
crun answer
c89 six.pas
crun six
```

```{.output}
42
42
42
```

## Running a program {#crun}

```
crun prog [name ...]
crun #40k prog [name ...]
```

*prog* is looked for in the data directory. `crun` does not know where commands are; a program that is to be a command can be called with its full name, `crun /dd/progs/six`.

The *name*s are those of the files that the program's heading names (section 11.2).

The memory for variables, `new` and the calls of procedures is 24K, less some of `crun`'s own, or more if the variables need it. `#40k` gives all that there is without a loss; up to `#48k` is possible, but
then only one page of code is there at a time, and a program with more than one becomes slow. This one says how much `new` can give:

```{.pascal file="much.pas"}
program much(output);
type
   block = packed array [1..1000] of char;
var
   p: ^block;
   n: integer;
begin
   for n := 1 to 100 do begin
      new(p);
      writeln(n:1)
   end
end.
```

```{.pascal .run .shell .hidden}
pc much
crun much
```

```{.output}
1
2
3
4
5
6
7
8
9
10
11
12
13
14
15
16
17
18
19
20
21
22
crun: line 9: out of memory
```

It writes the numbers up to 22 and then `crun: line 9: out of memory`; with `crun #40k much` up to 38.

What is typed and written can be sent elsewhere by the shell, with `<` and `>`; `>>` is for errors. The Break key ends a program.

## Errors while it runs {#errors-run}

An error ends the program. It names the line, on the path for errors, and the command ends with the status 2:

```{.pascal .run}
var
   i, n: integer;
begin
   n := 3;
   for i := 1 to 5 do begin
      n := n - 1;
      writeln(6 div n:1)
   end
end.
```

```{.output}
3
6
crun: line 7: division by zero
```

What was written before is there. Chapter 14 has all errors.

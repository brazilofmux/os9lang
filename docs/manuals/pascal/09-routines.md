# Procedures and functions {#routines}

## Procedures {#procedures}

`procedure` *name* [`(`*parameters*`)`] `;` *block* `;`
:   Declares a procedure; its block is as a program's. It is called by its name, with an argument for each parameter.

The parameters are groups, with `;` between them:

*name* `,` ... `:` *type*
:   Value parameters. Each is a variable of the procedure, with the argument as its first value. *type* must be a name.

`var` *name* `,` ... `:` *type*
:   Variable parameters. Each is another name for the argument, which must be a variable of just that type.

```{.pascal .run}
var
   a, b: integer;

procedure swap(var x, y: integer);
var
   t: integer;
begin
   t := x; x := y; y := t
end;

procedure stars(n: integer);
begin
   while n > 0 do begin
      write('*');
      n := n - 1
   end;
   writeln
end;

begin
   a := 3;
   b := 5;
   swap(a, b);
   stars(a);
   stars(b);
   writeln(a:1, b:1)
end.
```

```{.output}
*****
***
53
```

An array or a record as a value parameter is copied; with `var` it is not, which is faster. A file must always be `var`.

## Functions {#functions}

`function` *name* [`(`*parameters*`)`] `:` *type* `;` *block* `;`
:   Declares a function. Its type is the name of a simple type or of a pointer. Somewhere in the block its name must be given a value, which is the result when it ends.

```{.pascal .run}
function power(base: real; n: integer): real;
begin
   if n = 0 then power := 1
   else if odd(n) then power := base * power(base, n - 1)
   else power := sqr(power(base, n div 2))
end;

begin
   writeln(power(2, 20):1:1)
end.
```

```{.output}
1048576.0
```

In an expression the name is a call, so a result cannot be added to in the name itself; that needs a variable:

```{.pascal .run}
function sum(n: integer): integer;
var
   s: integer;
begin
   s := 0;
   while n > 0 do begin
      s := s + n;
      n := n - 1
   end;
   sum := s
end;

begin
   writeln(sum(100):1)
end.
```

```{.output}
5050
```

A function without any assignment to its name is refused. That it ends without having come to one is not noticed. A function cannot be called as a procedure.

## Calling one that comes later {#forward}

`forward`
:   In the place of the block: it follows later. There only the name is given, without the parameters.

```{.pascal .run}
function odd2(n: integer): boolean; forward;

function even2(n: integer): boolean;
begin
   if n = 0 then even2 := true else even2 := odd2(n - 1)
end;

function odd2;
begin
   if n = 0 then odd2 := false else odd2 := even2(n - 1)
end;

begin
   writeln(even2(10), odd2(10))
end.
```

```{.output}
 TrueFalse
```

## Procedures inside of others {#nested}

A block can have procedures of its own. They can use the variables of those around them, each call those of the call that it belongs to. 14 can be within one another.

```{.pascal .run}
procedure count(n: integer);
var
   total: integer;

   procedure add(k: integer);
   begin
      total := total + k;
      if k > 1 then add(k - 1)
   end;

begin
   total := 0;
   add(n);
   writeln(total:1)
end;

begin
   count(4);
   count(10)
end.
```

```{.output}
10
55
```

## Procedures as parameters {#procedural}

`procedure` *name* [`(`*parameters*`)`], `function` *name* [`(`*parameters*`)`] `:` *type*
:   As a parameter: the argument is the name of a procedure or function with the same kind of parameters.

```{.pascal .run}
function cube(x: real): real;
begin
   cube := x * x * x
end;

function area(function f(x: real): real; a, b: real): real;
const
   steps = 100;
var
   i: integer;
   s, h: real;
begin
   h := (b - a) / steps;
   s := 0;
   for i := 1 to steps do s := s + f(a + (i - 0.5) * h);
   area := s * h
end;

begin
   writeln(area(cube, 0, 2):1:3)
end.
```

```{.output}
4.000
```

One that is there already, such as `sin`, cannot be an argument: write a function that calls it.

## Arrays of any size {#conformant}

`array [`*low*`..`*high*`:` *type* `;` ...`] of` *type*
:   As a parameter: a *conformant array*. The argument is an array whose elements have this type and whose index is within the first *type*. *low* and *high* are names that have the bounds of the argument. Elements and index must have types with names.

```{.pascal .run .differs}
var
   a: array [1..3] of integer;
   b: array [0..9] of integer;
   i: integer;

function sum(var v: array [lo..hi: integer] of integer): integer;
var
   i, s: integer;
begin
   s := 0;
   for i := lo to hi do s := s + v[i];
   sum := s
end;

begin
   for i := 1 to 3 do a[i] := 10;
   for i := 0 to 9 do b[i] := i;
   writeln(sum(a):1, ' ', sum(b):1)
end.
```

```{.output}
30 45
```

It can have several indexes, with `;` between them, and be a value parameter, without `var`; `packed` is possible with one index. With `packed array [low..high: integer] of char` a string can be the argument:

```{.pascal .run .differs}
procedure spaced(s: packed array [lo..hi: integer] of char);
var
   i: integer;
begin
   for i := lo to hi do write(s[i], ' ');
   writeln(hi:1)
end;

procedure size(var m: array [a..b: integer; c..d: char] of real);
begin
   writeln(b - a + 1:1, ' by ', ord(d) - ord(c) + 1:1)
end;

procedure try;
var
   t: array [5..6, 'a'..'e'] of real;
begin
   t[5, 'a'] := 0;
   size(t)
end;

begin
   spaced('Pascal');
   spaced('CoCo');
   try
end.
```

```{.output}
P a s c a l 6
C o C o 4
2 by 5
```

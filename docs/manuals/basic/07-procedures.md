# Procedures {#procedures}

## SUB {#sub}

`SUB` *name* [(*parameter* [, ...])] [`STATIC`]
:   Begins a procedure, which goes up to `END SUB`. A parameter is a name, `AS` a type if you like, and
    with `()` behind it a whole array. Procedures stand by themselves, usually behind the main
    program, and not within one another.

[`CALL`] *name* [*argument* [, ...]]
:   Calls it. After `CALL` the arguments are in parentheses, and without it they are not.

`EXIT` `SUB`
:   Goes back to the caller at once.

`DECLARE` ...
:   Is passed over. QBasic's editor writes such lines; the compiler here finds all procedures by itself, wherever
    they are.

```{.basic .run}
greet "Ada", 2
CALL greet("Grace", 1)
SUB greet (who$, times)
  FOR i = 1 TO times: PRINT "Hello, "; who$; ". "; : NEXT
  PRINT
END SUB
```

```{.output}
Hello, Ada. Hello, Ada.
Hello, Grace.
```

## FUNCTION {#function}

`FUNCTION` *name* [(*parameter* [, ...])] [`STATIC`]
:   Begins a procedure that has a value, up to `END FUNCTION`. The value is what was last given to its name. Until
    then it is 0, or the empty string. The name's last character, or the `DEF...` statements, say
    what type it has.

`EXIT` `FUNCTION`
:   Goes back at once.

A function is used in an expression, with parentheses if it has arguments. It may call itself:

```{.basic .run}
PRINT fact#(5); fact#(17); shout$("hey")
FUNCTION fact# (n)
  IF n < 2 THEN fact# = 1: EXIT FUNCTION
  fact# = n * fact#(n - 1)
END FUNCTION
FUNCTION shout$ (s$)
  shout$ = UCASE$(s$) + "!"
END FUNCTION
```

```{.output}
 120  355687428096000 HEY!
```

How deep that may go depends on the parameters: with one INTEGER about 135 calls. Then it is error 28, `Out of stack
space`. The name of a `SUB` or `FUNCTION` cannot also be a variable.

## Variables in procedures {#scope}

The variables of a procedure are its own, new at each call, and 0 or empty at its start. The main program's are
not seen there, unless:

`SHARED` *name* [`AS` *type*] [, ...]
:   In a procedure: these are the main program's. An array is written with `()`, and must have its `DIM` further up
    in the text.

`DIM` `SHARED`, `REDIM` `SHARED`
:   In the main program: all procedures see it.

`STATIC` *name* [`AS` *type*] [, ...]
:   In a procedure: these keep their values from one call to the next. `STATIC` behind the
    parameters makes all its variables so.

Constants are seen everywhere.

```{.basic .run}
DIM SHARED total
c = 9: d = 9
FOR i = 1 TO 3: account i * 10: NEXT
PRINT total; c; d
SUB account (n)
  SHARED d
  STATIC times
  times = times + 1: total = total + n: c = 5: d = 5
  PRINT "call"; times
END SUB
```

```{.output}
call 1
call 2
call 3
 60  9  5
```

## Arguments {#arguments}

An argument that is a variable *is* the parameter: what the procedure stores there is in the variable
afterwards. Any other expression is a value, and so is a variable in parentheses. The types must be the same for a variable;
a value is converted.

```{.basic .run}
v = 5
inc v: PRINT v
inc (v): PRINT v
SUB inc (n)
  n = n + 1
END SUB
```

```{.output}
 6
 6
```

```{.basic .run}
v% = 5
inc v%
SUB inc (n)
END SUB
```

```{.output}
bc: line 2: parameter type mismatch
bc: 1 error(s)
```

An array, a record, or an element can be an argument, too:

```{.basic .run}
TYPE place
  x AS INTEGER
END TYPE
DIM a(1 TO 4), p AS place
fill a(), p
PRINT a(1); a(4); p.x
SUB fill (b(), q AS place)
  FOR i = LBOUND(b) TO UBOUND(b): b(i) = i * i: NEXT
  q.x = UBOUND(b)
END SUB
```

```{.output}
 1  16  4
```

An element of an array, and a field of one, are copied for the call and copied back after it.

## DEF FN {#def-fn}

`DEF` `FN`*name* [(*parameter* [, ...])] = *expression*
:   A function in one line, as old programs have it. Its name begins with `FN`. It sees the variables of the main program, and
    must stand before its first use.

`DEF` `FN`*name* [(*parameter* [, ...])]
:   The same with several lines, up to `END DEF`. `EXIT` `DEF` leaves it.

```{.basic .run}
DEF FNarea (r) = 3.14 * r * r + extra
DEF FNsign$ (x)
  IF x < 0 THEN FNsign$ = "minus" ELSE FNsign$ = "plus"
END DEF
extra = 1: PRINT FNarea(2); FNsign$(-5)
```

```{.output}
 13.56 minus
```

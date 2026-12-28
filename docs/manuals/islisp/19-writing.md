# How objects are written {#writing}

`~S`, `print` and the prompt write an object so that `read` makes the same of it again, if there is a notation at all. `~A` and `princ` write strings, characters and symbols without anything around them.

| Object | `~S` | `~A` |
|---------------|--------------------|---------------|
| integer | `-12` | the same |
| float | `1.5`, `1.0e20` | the same |
| character | `#\a`, `#\space`, `#\newline` | `a` |
| string | `"a \"b\""` | `a "b"` |
| symbol | `abc`; two words between bars | `abc`, `two words` |
| symbol without a name | `#:g1234` | the same |
| list | `(a b)`, `(a . b)` | the same, with what is in it as `~A` |
| vector | `#(1 2)` | so, too |
| array | `#2a((1 2) (3 4))` | so, too |

These cannot be read again:

| Object | |
|---------------|--------------------|
| function | `#<function car>`, or without a name `#<function>` |
| generic function | `#<generic-function move>` |
| class | `#<class <integer>>` |
| object of a class | `#<a <box>>` |
| condition | `#<domain-error>` |
| stream | `#<stream>` |

**Floats** have as many figures as are needed to get the same float again, at most 17, and always a point. From 1e15 on, and below 0.0001, they are written with an exponent.

**Symbols** have bars, as in `|two words|`, if they would be something else otherwise: with blanks, parentheses, quotes or large letters in the name, if it looks like a number, or if it has no characters.

**Lists** are always written as lists: `'x` as `(quote x)`, `#'f` as `(function f)`, and a backquote with `quasiquote`, `unquote` and `unquote-splicing`.

```{.islisp .run .noqb}
(defun both (x) (format (standard-output) "~S~30T~A~%" x x))
(mapc #'both
  (list "a \"b\"" #\a #\space 'abc '|two words| '|ABC| '|12| '||
        '(a "b" #\c) #(1 "2") (create-array '(2 2) 0)
        ''x '#'car 100000000000000.0 1000000000000000.0 0.0001 0.00001))
```

```{.output}
"a \"b\""                     a "b"
#\a                           a
#\space
abc                           abc
|two words|                   two words
|ABC|                         ABC
|12|                          12
||
(a "b" #\c)                   (a b c)
#(1 "2")                      #(1 2)
#2a((0 0) (0 0))              #2a((0 0) (0 0))
(quote x)                     (quote x)
(function car)                (function car)
100000000000000.0             100000000000000.0
1.0e15                        1.0e15
0.0001                        0.0001
1.0e-5                        1.0e-5
```

```{.islisp .run .noqb}
(defclass <box> () ())
(defun area (r) (* r r))
(mapc #'print
  (list #'car #'area (lambda (x) x) #'create (class <integer>)
        (class <box>) (create (class <box>)) (standard-output)))
```

```{.output}
#<function car>
#<function area>
#<function>
#<function create>
#<class <integer>>
#<class <box>>
#<a <box>>
#<stream>
```

A list that is part of itself is written without end; Break stops it.

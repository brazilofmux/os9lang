# Using it {#using}

## The command {#command}

```
islisp
islisp file ...
islisp -i image [file ...]
```

Without a *file* there is the prompt. With one or several, these are run one after the other, in the same world: what the first defines
the second can use. That ends with the last file, or with the first error.

`-i` begins with an image that `save-image` has written, instead of `islisp.img` (section 2.6).

```{.islisp file="shapes.lsp"}
(defun area (r) (* *pi* r r))
```

```{.islisp file="use.lsp"}
(print (area 2))
```

```{.islisp .run .shell}
islisp shapes.lsp use.lsp
islisp use.lsp
```

```{.output}
12.566370614359172
error: there is no function: area
```

A program that needs an answer reads it from the keyboard, or from a file: `islisp prog.lsp <answers`. The prompt can have its forms from a file in the same way.

## The prompt {#prompt}

At the prompt each value is written as `~S` does it: strings with their quotes, characters with `#\` (chapter 19). The value of a defining form is the
name that it defines, a symbol.

`print` and `princ` are for looking at something on the way. They are not in the standard; `format` is what it has.

`(print` *object*`)`
:   Writes the object as the prompt does, and begins a new line after it. Returns the object.

`(princ` *object*`)`
:   Writes it as `~A` does: strings and characters only as they are; and no new line. Returns it.

```{.islisp .run .noqb}
(print "a \"b\"")
(princ "a \"b\"")
(princ #\!)
(print #\!)
```

```{.output}
"a \"b\""
a "b"!#\!
```

## Errors and the Break key {#errors}

An error that nothing handles writes a message to the screen, `error: ` and what is wrong; chapter 24 has them all. At the prompt the next form can be typed then. A program ends, and
the shell is told so: its next command is not run if the two are in a file of commands, except after `-x`.

The Break key stops what runs, with `error: Break`. No handler can hold that back, but `unwind-protect` does its work (section 7.4), so that files are closed.

## Loading {#loading}

`(load` *name*`)`
:   Reads the file *name*, a string, and evaluates its forms one after the other, at the prompt or in a program. It returns `t`. An error in the file ends the `load`, too.
    A file that is not there is a `<stream-error>`. A file of `compile-file` can be loaded as well.

```{.islisp file="twice.lsp"}
(defun twice (x) (+ x x))
```

```{.islisp .run .values also="twice.lsp"}
(load "twice.lsp")               ⇒ t
(twice 21)                       ⇒ 42
(load "none.lsp")                ⇒ error: cannot open: "none.lsp"
```

`(eval` *form*`)`
:   Evaluates a form that the program has made or read: what it returns is the value. It sees all global definitions, but no local variables of the place where it stands.

```{.islisp .run .values}
(eval (list '+ 1 2))             ⇒ 3
```

```{.islisp .run .values .differs}
(let ((x 5)) (eval 'x))          ⇒ error: there is no variable: x
```

`(exit` [*n*]`)`
:   Ends `islisp`. The shell gets the number *n*, or 0, which means that all went well. What was written to files is in them, whether they were closed or not.

## Compiled files {#compiled}

A large program takes a while to be read and compiled. This can be done once:

`(compile-file` *source* *target*`)`
:   Runs the program in the file *source*, form by form as `load` does, and writes what it was compiled to into the file *target*. Both are strings. It returns `t`.

The two must be different files. `islisp` *target* or `(load` *target*`)` then runs the same program, and starts much sooner.

```{.islisp file="guests.lsp" .hidden}
(defglobal *guests* '((ada . bread) (grace . cheese) (konrad . wine)))
(defun brings (who)
  (let ((entry (assoc who *guests*)))
    (if entry (cdr entry) 'nothing)))
(format (standard-output) "Grace brings ~A, Hedy ~A.~%"
        (brings 'grace) (brings 'hedy))
```

```{.islisp file="make.lsp"}
(compile-file "guests.lsp" "guests.o")
```

```{.islisp .run .shell also="guests.lsp"}
islisp make.lsp
islisp guests.o
```

```{.output}
Grace brings cheese, Hedy nothing.
Grace brings cheese, Hedy nothing.
```

The program runs while it is compiled, as a form can need what the ones before it have defined: a macro, or a class. So `make.lsp` writes the line, too. A program that reads
from the keyboard or works on files does that as well. To avoid it, put what is to run into a function, and call that from a second, small file.

A compiled file is only for the `islisp` that wrote it. Another version says so:
`error: this file is of another islisp`. A form can have a constant in it that no file can keep, such as a stream or an object of a class of yours, which a macro has put there: that is
`this cannot be in a compiled file`.

## Images {#images}

`(save-image` *name* [*function*]`)`
:   Writes everything that there is, all functions, variables and objects, into the file *name*. `islisp -i` *name* goes on from there. With *function*, one without arguments,
    it calls that and ends when it returns; without, it runs the files that are named, or shows the prompt. It returns `t`.

It must not be within a `catch`, a `block` that a function leaves, a `dynamic-let`, a handler or a `with-...` form: that is a `<control-error>`. Streams to files are closed in the new image.

`(command-line)`
:   A list of strings: what stands behind the image's name, if the image has a function. Else it is `nil`.

```{.islisp file="save.lsp"}
(defun main ()
  (format (standard-output) "~S~%" (command-line)))
(save-image "args.img" (function main))
```

```{.islisp .run .shell}
islisp save.lsp
islisp -i args.img one "two"
```

```{.output}
("one" "two")
```

An image starts at once, however long the program is. It has everything in it that `islisp.img` has, too: that is 17K, and yours is added. It is only for the `islisp` that wrote it.

## Memory {#memory}

`(gc)`
:   Collects what nobody can reach any more, and returns how often that has been done. It happens by itself when room is needed, so a program hardly ever needs this. It can
    be of use before something where a pause would be bad, such as a tune.

When there is no more room after that either, there is a `<storage-exhausted>`. Section 23.2 says how much there is.

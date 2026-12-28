# Introduction {#introduction}

## What it is {#what}

ISLISP is a small Lisp. It has what one expects of a Lisp: lists, functions as values, macros, integers without a limit to speak of; and classes with
generic functions, conditions and handlers, and streams. It is much smaller than Common Lisp, and most of what it has works there in the same way.

`islisp` compiles each form as it reads it, into codes for a small machine, and runs these at once. There is no interpreter beside that, so a function runs
at the same speed whether it is typed or comes from a file. Lists and all other things are in memory outside of the program's 64K, and
what nobody can reach any more is collected.

It needs a CoCo 3 with 512K and NitrOS-9 Level 2, version 3. There are two disks, one for a 6309 and one for a 6809.

## The first session {#first}

With the disk in drive 1, on a screen of 80 columns:

```
chd /d1
chx /d1/cmds
islisp
```

After some seconds there is the prompt, `> `. What is typed there is evaluated, and its value is written:

```
> (+ 1 2)
3
> (defun square (x) (* x x))
square
> (square 123456789)
15241578750190521
> (mapcar #'square '(1 2 3))
(1 4 9)
```

A form may go over several lines. It is evaluated when its last parenthesis is there and the Enter key is hit. After an error the prompt is there again, and all that
was defined before:

```{.islisp .run .prompt .hidden}
(+ 1 2)
(defun square (x) (* x x))
(square 123456789)
(mapcar #'square '(1 2 3))
(square 'a)
```

```{.output}
3
square
15241578750190521
(1 4 9)
error: not a number: a
```

```
> (square 'a)
error: not a number: a
```

Ctrl and Break together, which is the end of a file, or `(exit)` leave it.

## The first program {#program}

A program is a file with forms. Any editor will do, such as NitrOS-9's `edit`. This is `guests.lsp`:

```{.islisp file="guests.lsp"}
; who comes, and what they bring
(defglobal *guests* '((ada . bread) (grace . cheese) (konrad . wine)))

(defun brings (who)
  (let ((entry (assoc who *guests*)))
    (if entry (cdr entry) 'nothing)))

(format (standard-output) "Grace brings ~A, Hedy ~A.~%"
        (brings 'grace) (brings 'hedy))
```

```{.islisp .run .shell}
islisp guests.lsp
```

```{.output}
Grace brings cheese, Hedy nothing.
```

If something is wrong, there is a message, and the program ends there.

## On your own disk {#install}

The commands `islisp`, `islisp0`, `islisp.img`, `crun` and `crunlib` of the folder `CMDS` go to where your commands are. `islisp` runs `islisp0` with
`crun`, and that reads `islisp.img`, which has all that is built in.

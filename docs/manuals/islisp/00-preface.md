# Preface {-}

This is the manual of the ISLISP in os9lang, a set of languages for NitrOS-9 Level 2 on the Tandy
Color Computer 3. It says what each function and each form does, what happens at the edges, and what is
decided here because the standard leaves it open. It is for someone who has programmed before. It does not teach Lisp, but it has an
example for nearly everything.

## What decides {-}

ISLISP is the Lisp of the standard ISO/IEC 13816. Its text as Working Draft 23.0 is in the public domain
(`http://islisp.info`), and that text decides what is right here. All of its functions and forms are there.

It wants each implementation to have two documents: one that says how it has decided what the
standard leaves to it, and one that describes all extensions. Chapter 21 is the first, and chapter 20 the second. A difference that is
not named is a defect: please report it at `github.com/brazilofmux/os9lang`.

## How this manual is checked {-}

All examples that have a result are run under NitrOS-9 in an emulator, once on a 6309 and once on a 6809, and must give exactly
that (`tools/manual.py check islisp`).

They are also given to Easy-ISLisp, another implementation, on another computer (`tools/manual.py referee islisp`). Where it does something
else, that was looked up in the standard. Nothing here has been tried on a real CoCo yet.

## Conventions {-}

Most examples are forms, as they are typed at the prompt, with an arrow and the value behind them:

```{.islisp .run .values}
(+ 1 2)                          ⇒ 3
(car '(a b c))                   ⇒ a
(car 5)                          ⇒ error: not a pair: 5
```

The arrow and what follows it are not typed. A form without an arrow is only there for the ones after it. Other examples are
programs, files that `islisp` runs. What they write has a bar at its side:

```{.islisp .run}
(defun greet (name)
  (format (standard-output) "Hello, ~A!~%" name))
(greet "world")
```

```{.output}
Hello, world!
```

A function or a form is described like this:

`(elt` *sequence* *n*`)`
:   A function. Its arguments are evaluated first, as those of all functions are.

`(while` *test* *form* ...`)` special form
:   Not a function: it decides itself what is evaluated. It cannot be given to `mapcar` or `apply`.

`(defun` *name* `(`*variable* ...`)` *form* ...`)` defining form
:   A special form that defines something.

| Written | Is |
|-----|------------------------|
| `while` | to be typed as it is |
| *name* | to be replaced with something of yours |
| [ ... ] | may be left out |
| ... | what is before it may be repeated, or be missing |

Where the text says that something is an error, a condition is signaled, whose class it names in the
form `<domain-error>`. A program can handle it (chapter 16); if it does not, a message is written.

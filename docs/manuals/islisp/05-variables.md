# Variables {#variables}

## Local variables {#let}

`(let ((`*variable* *form*`)` ...`)` *form* ...`)` special form
:   Evaluates the first forms, then makes the variables with these values, for the other forms. The value of the last one is returned, or `nil` if there is none.

`(let* ((`*variable* *form*`)` ...`)` *form* ...`)` special form
:   The same, but each variable is there already for the ones after it.

```{.islisp .run .values}
(let ((x 2) (y 3)) (* x y))      ⇒ 6
(let ((x 2))
  (let ((x 7) (y (+ x 1)))
    (* x y)))                    ⇒ 21
(let ((x 2))
  (let* ((x 7) (y (+ x 1)))
    (* x y)))                    ⇒ 56
(let ((x 1) (y 2))
  (let ((x y) (y x)) (list x y)))   ⇒ (2 1)
```

Each variable must have a form; `(let (x) ...)`, as in other Lisps, is an error here:

```{.islisp .run .values .noqb}
(let (x) 1)           ⇒ error: not a variable and a form in: (let (x) 1)
(let ((x 1) (x 2)) x)
                      ⇒ error: the same name twice in: (let ((x 1) (x 2)) x)
```

A variable is seen by the forms within the `let`, and by the functions that are made there, also when these are called later from elsewhere (section 4.3). It is not seen by a function that is only called from there: that is what dynamic variables are for.

## Global variables and constants {#global}

`(defglobal` *name* *form*`)` defining form
:   Makes a variable that is seen everywhere, unless a local one has the same name. Returns the name.

`(defconstant` *name* *form*`)` defining form
:   The same, but it cannot be set. A local variable can still have the name.

```{.islisp .run .values}
(defglobal total 10)             ⇒ total
(setq total (+ total 1))         ⇒ 11
(let ((total 1)) (setq total 5)) ⇒ 5
total                            ⇒ 11
(defconstant limit 100)          ⇒ limit
(let ((limit 3)) limit)          ⇒ 3
```

```{.islisp .run .values .noqb}
(defconstant e 2.718281828459045)
(setq e 3)           ⇒ error: a constant cannot be set: (setq e 3)
(defglobal e 3)      ⇒ error: this is a constant: (defglobal e 3)
```

A second `defglobal` for the same name gives the variable its new value, and so does a second `defconstant` for a constant. The standard allows only one of these for a name; at the prompt a second one is useful. `*pi*` and the two of section 10.2 are constants, too.

## Assignment {#setq}

`(setq` *variable* *form*`)` special form
:   Gives a variable a new value, and returns that. The variable must be there.

`(setf` *place* *form*`)` special form
:   Puts the value of the form into a place, and returns it. A place is a variable, or a form that would read what is there:

| Place | The same as |
|-----------------|-----------------|
| *variable* | `(setq` *variable* *value*`)` |
| `(car` *cons*`)`, `(cdr` *cons*`)` | `(set-car` *value* *cons*`)`, `(set-cdr` ... |
| `(elt` *sequence* *n*`)` | `(set-elt` *value* *sequence* *n*`)` |
| `(aref` *array* *n* ...`)`, `(garef` ... | `(set-aref` *value* *array* *n* ...`)`, `(set-garef` ... |
| `(property` *symbol* *name*`)` | `(set-property` *value* *symbol* *name*`)` |
| `(dynamic` *variable*`)` | `(set-dynamic` *value* *variable*`)` |
| `(`*accessor* *object*`)` | the function that `:accessor` made (section 15.1) |

Any `(`*name* *argument* ...`)` can be a place if there is a generic function with the name `(setf` *name*`)`: it is called with the value and the arguments (section 15.5). A macro can be one, if what it makes is a place.

```{.islisp .run .values}
(defglobal x (list 1 2 3))
(setf (car x) 'one)              ⇒ one
(setf (elt x 2) 'three)          ⇒ three
x                                ⇒ (one 2 three)
(defmacro second (l) `(car (cdr ,l)))
(setf (second x) 'two)           ⇒ two
x                                ⇒ (one two three)
```

The form is evaluated first, and then what is in the place. Neither `setq` nor `setf` makes a variable that is not there:

```{.islisp .run .values}
(setq new 5)                     ⇒ error: there is no variable: new
```

## Dynamic variables {#dynamic}

A dynamic variable has its value from the last form around that has bound it and has not ended yet, wherever that is written: it reaches into all functions that are called. It has a name of its own
kind, and is only read with `dynamic`, so it cannot be mixed up with another variable.

`(defdynamic` *name* *form*`)` defining form
:   Makes one, with its value for when nobody binds it. Returns the name.

`(dynamic` *name*`)` special form
:   Its value.

`(dynamic-let ((`*name* *form*`)` ...`)` *form* ...`)` special form
:   Gives dynamic variables other values while the forms are evaluated. Then the old values are back, also if an error or a `throw` leaves it. There need not be a `defdynamic`.

`(set-dynamic` *form* *name*`)` special form
:   Gives it a new value, where it is bound now. The same as `(setf (dynamic` *name*`)` *form*`)`.

```{.islisp .run .values}
(defdynamic *indent* 0)          ⇒ *indent*
(defun show () (dynamic *indent*))
(show)                           ⇒ 0
(dynamic-let ((*indent* 4)) (show))              ⇒ 4
(dynamic-let ((*indent* 4))
  (set-dynamic 8 *indent*)
  (show))                        ⇒ 8
(show)                           ⇒ 0
(dynamic nothing)     ⇒ error: there is no dynamic variable: nothing
```

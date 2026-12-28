# Forms and functions {#functions}

## Evaluation {#evaluation}

A program is a sequence of forms, and each of them is first compiled and then evaluated before the next is looked at. What a form gives depends on what it is:

- a symbol: the value of the variable with this name (chapter 5). `t` and `nil` are constants, their own values.
- a list that begins with the name of a special form: what this form says.
- a list that begins with the name of a macro: the macro makes another form of it, and that is evaluated (chapter 8).
- any other list: a call. All of its elements but the first are evaluated, from left to right, and then the function gets the values. The first is a function's name or a `lambda` form.
- anything else, a number, a string, a character, a vector: itself.

```{.islisp .run .values}
(defglobal x 5)
x                                ⇒ 5
(* x (+ x 1))                    ⇒ 30
"text"                           ⇒ "text"
((lambda (a b) (- a b)) 7 4)     ⇒ 3
y                                ⇒ error: there is no variable: y
(y 1)                            ⇒ error: there is no function: y
```

```{.islisp .run .values .differs}
(3 4)            ⇒ error: not a function's name begins: (3 4)
(car 1 2)        ⇒ error: a wrong number of arguments for: #<function car>
```

A name can be a variable, a dynamic variable, a function, a class, a block and a tag, all at the same time; the place where it stands says which one is meant.

```{.islisp .run .values}
(defun double (list) (append list list))
(double (list 1 2))              ⇒ (1 2 1 2)
```

`(quote` *object*`)` special form
:   The object itself, not evaluated: `'`*object* is short for this. An object that stands in a program so must not be changed.

```{.islisp .run .values}
(quote (+ 1 2))                  ⇒ (+ 1 2)
'x                               ⇒ x
```

## Defining functions {#defun}

`(defun` *name* *variables* *form* ...`)` defining form
:   Defines the function *name* and returns the name. When it is called, its variables get the arguments' values, and the forms are evaluated; the value of the last one is returned. Without a form
    it is `nil`.

*variables* is a list of names. One of these two can stand before the last one:

`:rest` *name*, `&rest` *name*
:   The last variable gets a list of all arguments that are left. It can be `nil`.

```{.islisp .run .values}
(defun mean (a b) (quotient (+ a b) 2))    ⇒ mean
(mean 3 9)                                 ⇒ 6
(defun show (first :rest others) (list first others))
(show 1)                                   ⇒ (1 nil)
(show 1 2 3)                               ⇒ (1 (2 3))
(show)            ⇒ error: too few arguments for: #<function show>
(mean 1)          ⇒ error: a wrong number of arguments for: #<function mean>
```

A function can be used in another before it is defined; it must only be there when it is called. A function that is defined a second time replaces the first one, also for all
functions that call it. The standard forbids this; at the prompt it is needed. A function that is built in cannot be replaced, and a special form not at all:

```{.islisp .run .values}
(defun f () 1)
(defun g () (f))
(defun f () 2)
(g)                   ⇒ 2
```

```{.islisp .run .values .noqb}
(defun car (x) x)     ⇒ error: this function is built in: car
(defun if ())    ⇒ error: this is the name of a special form: (defun if nil)
```

There is no block around a function's body that has its name: `return-from` needs one that is written there (section 7.1).

A defining form should stand at the top level of the program, not inside of another form but `progn`; the standard demands it. Here it can be anywhere, and defines something global at the moment when it is evaluated.

## Functions as values {#funvalues}

`(function` *name*`)` special form
:   The function with this name, as an object: `#'`*name* is short for it. It sees `flet` and `labels`. Special forms and macros have none: there is an error.

`(lambda` *variables* *form* ...`)` special form
:   A function without a name. It keeps the variables that it sees where it is made, for as long as it is there itself:

```{.islisp .run .values}
(defun adder (n) (lambda (x) (+ x n)))
(defglobal add5 (adder 5))
(funcall add5 10)                ⇒ 15
(mapcar (adder 100) '(1 2 3))    ⇒ (101 102 103)
(defun counter ()
  (let ((n 0)) (lambda () (setq n (+ n 1)))))
(defglobal c (counter))
(funcall c)                      ⇒ 1
(funcall c)                      ⇒ 2
(funcall (counter))              ⇒ 1
```

`(funcall` *function* *argument* ...`)`
:   Calls the function with these arguments. It must be an object that is a function; a symbol will not do.

`(apply` *function* *argument* ... *list*`)`
:   The same, but the last argument is a list, and its elements are the arguments that come last. If it is not a list that ends with `nil`, that is a `<program-error>`.

```{.islisp .run .values}
(funcall #'+ 1 2 3)              ⇒ 6
(apply #'+ 1 2 '(3 4))           ⇒ 10
(apply #'max '(4 9 2))           ⇒ 9
(funcall 'car '(1 2))            ⇒ error: not a function: car
(apply #'list 1 '(2 . 3))   ⇒ error: the arguments are not a list: (2 . 3)
#'nofun                          ⇒ error: there is no function: nofun
```

`(functionp` *object*`)`
:   `t` if it is a function, a generic one, too.

`(identity` *object*`)`
:   The object: for where a function is needed that changes nothing.

```{.islisp .run .values}
(list (functionp #'car) (functionp 'car))     ⇒ (t nil)
(mapcar #'identity '(1 2))                    ⇒ (1 2)
```

## Local functions {#flet}

`(labels ((`*name* *variables* *form* ...`)` ...`)` *form* ...`)` special form
:   Functions that are only there in the forms, whose last value is returned. They see each other and themselves.

`(flet ((`*name* *variables* *form* ...`)` ...`)` *form* ...`)` special form
:   The same, but the functions do not see each other, nor themselves: the names in them mean what they mean outside.

```{.islisp .run .values}
(labels ((even (n) (if (= n 0) t (odd (- n 1))))
         (odd (n) (if (= n 0) nil (even (- n 1)))))
  (even 88))                     ⇒ t
(flet ((f (x) (+ x 3)))
  (flet ((f (x) (+ x (f x))))
    (f 7)))                      ⇒ 17
```

## Calls at the end {#tailcalls}

If the last thing that a function does is to call another one, or itself, it takes no more room on the stack than one call. A loop can be written as a function that calls itself, and may go on for ever:

```{.islisp .run .values}
(defun down (n) (if (= n 0) 'there (down (- n 1))))
(down 10000)                     ⇒ there
```

That holds for `if`, `cond`, `case`, `and`, `or`, `let` and `progn` at the end, too; not within `catch`, `dynamic-let`, `unwind-protect`, a handler, or a `block` that is left from inside of another function. All other
calls need stack: section 23.2.

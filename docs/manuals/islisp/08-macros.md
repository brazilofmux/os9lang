# Macros {#macros}

## Defining macros {#defmacro}

`(defmacro` *name* *variables* *form* ...`)` defining form
:   Defines a macro and returns its name. The variables are as those of a function, with `:rest` too.

A form that begins with a macro's name is replaced before it is compiled: the macro gets the arguments as they are written, not evaluated, and what it returns is taken instead of the form. If that is a macro form
again, it goes on.

```{.islisp .run .values}
(defmacro unless (test :rest forms)
  (list 'if test nil (cons 'progn forms)))       ⇒ unless
(unless (> 1 2) 'first 'second)                  ⇒ second
```

A macro must be defined before it is used, as a function that uses it has the result in it. If the macro is defined again, that function stays as it is.

The arguments are lists and symbols, and a macro can do with them what any function can. The standard asks that it changes nothing else and does not read or write; here it can call all functions, also those of the program,
if they are defined already.

An error in a macro happens when the form is compiled. A macro is not a function: `#'unless` is an error.

## Templates {#quasiquote}

`(quasiquote` *form*`)` special form
:   `` ` ``*form* is short for it. The form itself, like `quote`, but every `,`*form* in it is replaced with the value of that form, and every `,@`*form* with the elements of the list that is its value.

```{.islisp .run .values}
(defglobal n 5)
(defglobal l '(a b))
`(n is ,n)                       ⇒ (n is 5)
`(,l ,@l ,(car l))               ⇒ ((a b) a b a)
`(x . ,(+ n 1))                  ⇒ (x . 6)
```

So `unless` is easier to read as

```{.islisp .run .values}
(defmacro unless (test :rest forms) `(if ,test nil (progn ,@forms)))
(unless nil 1 2)                 ⇒ 2
```

`,` and `,@` also work in a vector:

```{.islisp .run .values}
(defglobal l '(a b))
`#(1 ,(+ 1 1) ,@l)               ⇒ #(1 2 a b)
```

Within a second `` ` `` nothing is replaced but what has two commas:

```{.islisp .run .values .differs}
(defglobal n 5)
`(a `(b ,(c ,n)))
          ⇒ (a (quasiquote (b (unquote (c 5)))))
```

What comes out can share parts with the template and with the lists that were put in. Do not change it.

## Names in macros {#gensym}

`(gensym)`
:   A new symbol without a name, which no other can be `eq` to.

A macro that needs a variable for itself should not call it by a name that its user could have, too:

```{.islisp .run .values}
(defmacro swap (a b)
  (let ((old (gensym)))
    `(let ((,old ,a)) (setf ,a ,b) (setf ,b ,old))))
(let ((old 1) (new 2)) (swap old new) (list old new))    ⇒ (2 1)
(eq (gensym) (gensym))           ⇒ nil
```

It is written with `#:g` and a number. That is only to tell one from the other, and cannot be read.

# Exits {#exits}

There are three ways out of the middle of something: to a block, to a `catch`, to a tag. All of them do on the way what `unwind-protect` asks for, and give dynamic variables, the standard streams and the handlers the
values back that they had. An error that nothing handles goes out in the same way.

## Blocks {#block}

`(block` *name* *form* ...`)` special form
:   Evaluates the forms and returns the value of the last one, or what a `return-from` in it says. The name is not evaluated.

`(return-from` *name* *form*`)` special form
:   Leaves the innermost block with this name around it, with the value of the form.

The block must be around the `return-from` in the text. A function in between is no obstacle, even if it is called from far away; but the block must not have been left:

```{.islisp .run .values}
(defun first-negative (numbers)
  (block found
    (mapc (lambda (n) (if (< n 0) (return-from found n))) numbers)
    'none))
(first-negative '(3 -4 -5))      ⇒ -4
(first-negative '(3 4))          ⇒ none
```

```{.islisp .run .values .differs}
(defglobal later nil)
(block b (setq later (lambda () (return-from b 1))))
(funcall later)      ⇒ error: the block or tagbody was left before
(return-from c 1)
        ⇒ error: there is no such block around: (return-from c 1)
```

That is how a loop is left, or a function; there is no block unless one is written:

```{.islisp .run .values}
(block nil
  (for ((n 2 (+ n 1))) (nil)
    (if (= (mod 91 n) 0) (return-from nil n))))   ⇒ 7
```

## Catch and throw {#catch}

`(catch` *tag* *form* ...`)` special form
:   Evaluates *tag*, then the forms, and returns the value of the last one, or what a `throw` to the tag brings.

`(throw` *tag* *form*`)` special form
:   Goes to the last `catch` still running whose tag is `eq` to this one, wherever that is, and returns the value of the form from there. If there is none, that is a `<control-error>`.

```{.islisp .run .values}
(defun check (n) (if (< n 0) (throw 'negative n) (sqrt n)))
(catch 'negative (list (check 4) (check 9)))     ⇒ (2 3)
(catch 'negative (list (check 4) (check -9)))    ⇒ -9
```

```{.islisp .run .values .noqb}
(throw 'negative 5)         ⇒ error: nothing catches: negative
```

Tags are usually symbols. Any object will do, but numbers and strings should not be used, as `eq` compares.

## Tags {#tagbody}

`(tagbody` *tag* | *form* ...`)` special form
:   Evaluates the forms one after the other. A symbol among them is a tag. The value is `nil`.

`(go` *tag*`)` special form
:   Goes on behind the tag, which must be in a `tagbody` around it. That can be in a function, too.

```{.islisp .run .values}
(let ((n 0))
  (tagbody
   again
    (setq n (+ n 1))
    (if (< n 5) (go again)))
  n)                             ⇒ 5
```

```{.islisp .run .values .differs}
(go nowhere)       ⇒ error: there is no such tag around: (go nowhere)
```

It is made for macros that have loops of another kind. In a program `for` and `while` are easier to read.

## Cleaning up {#protect}

`(unwind-protect` *form* *cleanup* ...`)` special form
:   Evaluates the form, and after it the cleanup forms, whatever happens: also if there was an error or a `throw`, or if the Break key was hit. The value is that of the form.

```{.islisp .run .differs}
(defun risky (n)
  (unwind-protect (quotient 10 n)
    (format (standard-output) "done with ~D~%" n)))
(format (standard-output) "~D~%" (risky 5))
(risky 0)
```

```{.output}
done with 5
2
error: division by zero
done with 0
```

(The message of an error that nothing handles is written before anything is left.) A cleanup form can leave by an exit of its own. But while an exit is on its way, it must not go to a place that would be left by that one: this is a `<control-error>`.

```{.islisp .run .values .noqb}
(catch 'outer
  (block inner
    (unwind-protect (throw 'outer 1)
      (return-from inner 2))))
                 ⇒ error: the block or tagbody was left before
```

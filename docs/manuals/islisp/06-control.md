# Tests and loops {#control}

## True and false {#truth}

`nil`
:   False. It is also the empty list, and a symbol, the only object of the class `<null>`.

`t`
:   True, a symbol; but everything that is not `nil` counts as true, also `0` and `""`.

`(not` *object*`)`
:   `t` for `nil`, else `nil`. `null` (section 12.1) is the same.

`(and` *form* ...`)` special form
:   Evaluates the forms until one is `nil`, and returns `nil` then; else the value of the last. `(and)` is `t`.

`(or` *form* ...`)` special form
:   Evaluates the forms until one is not `nil`, and returns its value; else `nil`.

```{.islisp .run .values}
(list (not nil) (not 0))         ⇒ (t nil)
(and 1 2 3)                      ⇒ 3
(and 1 nil (car 5))              ⇒ nil
(or nil 2 (car 5))               ⇒ 2
(list (and) (or))                ⇒ (t nil)
```

## The same or alike {#equality}

`(eq` *a* *b*`)`
:   `t` if both are the same object. For numbers and characters the standard leaves open what comes out: here `eq` is right for characters and for integers from -16384 to 16383, and `nil` for other numbers that were made twice.

`(eql` *a* *b*`)`
:   The same, but numbers of the same class with the same value are alike, too. `case`, `member` and `assoc` compare with it.

`(equal` *a* *b*`)`
:   Lists, strings, vectors and arrays are alike if all in them is, by `equal`; everything else as with `eql`.

```{.islisp .run .values}
(list (eq 'a 'a) (eq '(a) '(a)) (eq "" ""))   ⇒ (t nil nil)
(list (eql 100000 100000) (eql 1.5 1.5))      ⇒ (t t)
(eql 2 2.0)                                   ⇒ nil
(equal '(1 (2 "x")) (list 1 (list 2 "x")))    ⇒ t
(equal #(1 2) #(1 2))                         ⇒ t
(list (equal 2 2.0) (equal "a" "A"))          ⇒ (nil nil)
```

```{.islisp .run .values .noqb}
(eql "a" "a")                                 ⇒ nil
(list (eq 100 100) (eq #\a #\a))              ⇒ (t t)
(list (eq 100000 100000) (eq 1.5 1.5))        ⇒ (nil nil)
```

`=` compares numbers of different classes, `(= 2 2.0)` is `t` (section 10.3).

## Conditions {#if}

`(if` *test* *then* [*else*]`)` special form
:   Evaluates *then* if the test is not `nil`, or else *else*, which is `nil` if it is missing.

`(cond (`*test* *form* ...`)` ...`)` special form
:   Tries the tests one after the other. At the first that is not `nil` it evaluates the forms that belong to it, and returns the value of the last one, or that of the test if there are none. If no test is true, that is
    `nil`. The last test is often `t`.

`(case` *key* `((`*object* ...`)` *form* ...`)` ... [`(t` *form* ...`)`]`)` special form
:   Evaluates *key*, and then the forms of the clause whose list has an object that is `eql` to it. The objects are not evaluated. The clause with `t`, which must be the last, is for all others; without it, that is `nil`.

`(case-using` *function* *key* `((`*object* ...`)` *form* ...`)` ... [`(t` *form* ...`)`]`)` special form
:   The same, but the function compares: it gets the key and an object.

```{.islisp .run .values}
(if (> 1 2) 'yes)                ⇒ nil
(defun kind (n)
  (cond ((< n 0) 'negative) ((= n 0) 'zero) (t 'positive)))
(list (kind -5) (kind 0) (kind 7))   ⇒ (negative zero positive)
(defun days (month)
  (case month
    ((april june september november) 30)
    ((february) 28)
    (t 31)))
(list (days 'may) (days 'june))      ⇒ (31 30)
(case-using #'string= "two" (("one") 1) (("two") 2))   ⇒ 2
```

```{.islisp .run .values .differs}
(cond ((assoc 'b '((a 1) (b 2)))))   ⇒ (b 2)
```

A list with one object needs its parentheses, too:

```{.islisp .run .values .noqb}
(case 1 (1 2))
        ⇒ error: not a list of keys, or t in the middle, in: (case 1 (1 2))
```

## One after the other {#progn}

`(progn` *form* ...`)` special form
:   Evaluates the forms and returns the value of the last one, or `nil`. It is for where only one form can stand; `let`, `cond`, functions and most others take several anyway.

```{.islisp .run}
(defun check (n)
  (if (< n 0)
      (progn (format (standard-output) "~D is negative~%" n) nil)
    t))
(format (standard-output) "~A ~A~%" (check 3) (check -3))
```

```{.output}
-3 is negative
t nil
```

## Loops {#loops}

`(while` *test* *form* ...`)` special form
:   Evaluates the forms again and again as long as the test is not `nil`. The value is always `nil`.

`(for ((`*variable* *start* [*step*]`)` ...`) (`*end* *result* ...`)` *form* ...`)` special form
:   Makes the variables with their first values. Then it evaluates *end*; if that is not `nil`, the loop ends, and the value is that of the last *result*, or `nil`. Else the forms are evaluated, then all the *step*s, and
    after that the variables get these values. A variable without *step* stays as it is.

```{.islisp .run .values}
(let ((l nil) (i 5))
  (while (> i 0) (setq l (cons i l)) (setq i (- i 1)))
  l)                             ⇒ (1 2 3 4 5)
(for ((i 1 (+ i 1)) (sum 0 (+ sum i)))
     ((> i 100) sum))            ⇒ 5050
(for ((a 0 b) (b 1 (+ a b)) (n 0 (+ n 1)))
     ((= n 10) a))               ⇒ 55
```

The last one shows that all the steps are evaluated before the first variable changes. To leave a loop from its middle, put a `block` around it (section 7.1).

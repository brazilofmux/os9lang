# Lists {#lists}

## Pairs {#pairs}

A list is made of pairs, objects of the class `<cons>`. A pair has two parts, the `car` and the `cdr`; in a list the `car` is the first element, and the `cdr` the list of all others. The last `cdr` is `nil`.

`(cons` *a* *b*`)`
:   A new pair.

`(car` *pair*`)`, `(cdr` *pair*`)`
:   Its first and its second part. `nil` is no pair: this is a `<domain-error>`, unlike in Common Lisp.

`(set-car` *value* *pair*`)`, `(set-cdr` *value* *pair*`)`
:   Put another object there, and return it. `(setf (car` *pair*`)` *value*`)` is the same.

```{.islisp .run .values}
(cons 1 (cons 2 nil))            ⇒ (1 2)
(cons 1 2)                       ⇒ (1 . 2)
(car '(a b c))                   ⇒ a
(cdr '(a b c))                   ⇒ (b c)
(cdr '(a))                       ⇒ nil
(car nil)                        ⇒ error: not a pair: nil
(let ((l (list 1 2))) (set-car 9 l) l)    ⇒ (9 2)
```

`(consp` *object*`)`
:   `t` if it is a pair.

`(null` *object*`)`
:   `t` if it is `nil`.

`(listp` *object*`)`
:   `t` if it is a pair or `nil`. It does not look whether there is `nil` at the end.

```{.islisp .run .values}
(list (consp nil) (null nil) (listp nil) (listp '(1 . 2)))   ⇒ (nil t t t)
```

## Making lists {#makelists}

`(list` *object* ...`)`
:   A new list of these.

`(create-list` *n* [*object*]`)`
:   A new list with *n* elements, all of them *object*, or `nil`.

`(append` *list* ...`)`
:   A list with the elements of all of these. All but the last are copied; the last one is the end of the result itself. The last can be any list, those before it must end with `nil`.

`(reverse` *list*`)`
:   A new list with the elements in the other direction.

`(nreverse` *list*`)`
:   The same, but the pairs of the list are used for it: it needs no memory, and the old list is gone. Only for lists that nobody else has.

```{.islisp .run .values}
(create-list 3 'x)               ⇒ (x x x)
(append '(1 2) nil '(3) '(4))    ⇒ (1 2 3 4)
(append)                         ⇒ nil
(append '(1) 2)                  ⇒ error: not a list: 2
(reverse '(1 (2 3) 4))           ⇒ (4 (2 3) 1)
(nreverse (list 1 2 3))          ⇒ (3 2 1)
```

```{.islisp .run .values .differs}
(create-list 2)                  ⇒ (nil nil)
(reverse '(1 2 . 3))             ⇒ error: not a pair: 3
```

`length`, `elt` and `subseq` are for all sequences: chapter 14.

## Looking for something {#member}

`(member` *object* *list*`)`
:   The part of the list that begins with the object, or `nil`. It compares with `eql`.

`(assoc` *object* *list*`)`
:   For a list of pairs: the first pair whose `car` is `eql` to the object, or `nil`.

```{.islisp .run .values}
(member 'b '(a b c))             ⇒ (b c)
(member 'x '(a b c))             ⇒ nil
(assoc 'two '((one . 1) (two . 2)))      ⇒ (two . 2)
```

```{.islisp .run .values .differs}
(member "a" '("a" "b"))          ⇒ nil
(assoc 'x '((one . 1) two))      ⇒ error: not a pair: two
```

An element that is not a pair is noticed by `assoc` only if the search gets there.

## A function for each element {#map}

All of these call the function for the first elements of all the lists, then for the second ones, and so on, until the shortest list ends. The function needs as many arguments as there are lists.

`(mapcar` *function* *list* ...`)`
:   A list of the results.

`(mapc` *function* *list* ...`)`
:   Not the results, but the first of the lists: for functions that do something.

`(mapcan` *function* *list* ...`)`
:   The results must be lists, and are joined to one, by changing them. A result `nil` leaves nothing.

`(maplist` *function* *list* ...`)`, `(mapl` ..., `(mapcon` ...
:   The same three, but the function does not get the elements but what is left of the lists: first the whole lists, then the lists without the first element, and so on.

```{.islisp .run .values}
(mapcar #'+ '(1 2 3) '(10 20 30))        ⇒ (11 22 33)
(mapcar (lambda (x) (* x x)) '(1 2 3))   ⇒ (1 4 9)
(let ((sum 0))
  (mapc (lambda (x) (setq sum (+ sum x))) '(3 5))
  sum)                           ⇒ 8
(mapcan (lambda (x) (if (> x 0) (list x))) '(-3 4 0 5))      ⇒ (4 5)
(maplist (lambda (l) l) '(1 2 3))        ⇒ ((1 2 3) (2 3) (3))
(mapcon (lambda (l) (and (member (car l) (cdr l)) (list (car l))))
        '(a b a c b))            ⇒ (a b)
```

`mapcan` with a test is how elements are picked; there is no `remove` and no `sort`. A sort that joins sorted halves is short:

```{.islisp .run}
(defun merge (a b less)
  (cond ((null a) b)
        ((null b) a)
        ((funcall less (car b) (car a))
         (cons (car b) (merge a (cdr b) less)))
        (t (cons (car a) (merge (cdr a) b less)))))
(defun sort (l less)
  (let ((n (length l)))
    (if (< n 2) l
      (let ((half (div n 2)))
        (merge (sort (subseq l 0 half) less)
               (sort (subseq l half n) less) less)))))
(format (standard-output) "~S~%~S~%"
        (sort '(3 1 4 1 5 9 2 6) #'<)
        (sort '("pear" "apple" "fig") #'string<))
```

```{.output}
(1 1 2 3 4 5 6 9)
("apple" "fig" "pear")
```


# Vectors and arrays {#arrays}

A vector has its elements side by side, so any of them is found at once, while a list has to be gone through. It cannot grow. An array has several numbers for an element, or none. All together an array or a vector can have up to
59,999 elements, if there is memory for them: two bytes each.

| Class | Has |
|-------------|----------------------------|
| `<general-vector>` | any objects, with one number: `#(1 2 3)` |
| `<string>` | characters, with one number |
| `<general-array*>` | any objects, with two numbers or more, or with none: `#2a((1 2) (3 4))` |

The first two are together `<basic-vector>`, and all three `<basic-array>`. `<basic-array*>` has no other objects than those of `<general-array*>`.

## Making them {#makearray}

`(vector` *object* ...`)`
:   A new vector with these elements.

`(create-vector` *n* [*object*]`)`
:   A new vector with *n* elements, all of them *object*, or `nil`.

`(create-array` *dimensions* [*object*]`)`
:   A new array. *dimensions* is a list: how many elements it has in each direction. With one number in the list it is a vector.

```{.islisp .run .values}
(vector 1 "two" 'three)          ⇒ #(1 "two" three)
(create-vector 3 0)              ⇒ #(0 0 0)
(create-array '(2 3) 0)          ⇒ #2a((0 0 0) (0 0 0))
(create-array '(2) 'a)           ⇒ #(a a)
(create-vector -1)               ⇒ error: this must not be below 0: -1
```

All elements are the same object then, not copies of it: with a list that matters.

```{.islisp .run .values .differs}
(create-vector 2)                ⇒ #(nil nil)
```

## The elements {#aref}

`(aref` *array* *n* ...`)`
:   The element with these numbers, as many as the array has dimensions. They begin with 0.

`(set-aref` *value* *array* *n* ...`)`
:   Puts another object there, and returns it. `(setf (aref` *array* *n* ...`)` *value*`)` is the same.

`(garef` *array* *n* ...`)`, `(set-garef` *value* *array* *n* ...`)`
:   The same, but a string is an error.

`(array-dimensions` *array*`)`
:   The list of the dimensions.

```{.islisp .run .values}
(defglobal board (create-array '(3 3) '-))
(setf (aref board 1 1) 'x)       ⇒ x
board                            ⇒ #2a((- - -) (- x -) (- - -))
(aref board 1 1)                 ⇒ x
(aref board 1 3)                 ⇒ error: there is no element: 3
(aref board 1)
    ⇒ error: a wrong number of indices for: #2a((- - -) (- x -) (- - -))
(aref "abc" 1)                   ⇒ #\b
(array-dimensions board)         ⇒ (3 3)
(array-dimensions #(1 2))        ⇒ (2)
```

```{.islisp .run .values .differs}
(garef "abc" 1)                  ⇒ error: not a general array: "abc"
```

A number that is too large is a `<program-error>`, one below 0 a `<domain-error>`.

An array without dimensions has one element, and no number for it:

```{.islisp .run .values}
(defglobal box (create-array '() 5))
box                              ⇒ #0a5
(aref box)                       ⇒ 5
```

## What it is {#arraytests}

`(basic-array-p` *object*`)`
:   `t` if it is an array of any kind: a vector and a string, too.

`(basic-vector-p` *object*`)`
:   `t` if it is a vector or a string.

`(general-vector-p` *object*`)`
:   `t` if it is a vector, but no string.

`(basic-array*-p` *object*`)`, `(general-array*-p` *object*`)`
:   `t` if it is an array that is not a vector nor a string.

```{.islisp .run .values}
(mapcar #'basic-vector-p (list #(1) "a" #2a((1)) '(1)))      ⇒ (t t nil nil)
(mapcar #'general-array*-p (list #(1) "a" #2a((1)) '(1)))
                                 ⇒ (nil nil t nil)
```

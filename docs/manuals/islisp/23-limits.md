# Limits {#limits}

## Sizes {#sizes}

| What | At most |
|------------------------------|--------------------|
| an integer | some 3,853 figures |
| the name of a symbol | 127 characters |
| a string | 8,188 characters |
| a string that stands in a program, or is read by `read` | 2,000 characters |
| the text of a float, for `parse-number`, `convert` and `read` | 127 characters |
| the elements of an array | 59,999 |
| parameters of a function | 50 |
| arguments that are written in one call | 50; for `+`, `-` and `*` more |
| arguments that `apply` gives | some 120 |
| the codes of a function | 2,000 bytes: some 200 calls with two arguments |
| constants in a function, such as quoted lists and strings | some 125 |
| the name of a file | 63 characters |
| open files | 7 |
| a line for `read-line` | 8,188 characters |

A function that is too large for one of these is an error when it is compiled (`too large`): make two of it.

```{.islisp .run .values .noqb}
(integerp (parse-number (create-string 3853 #\9)))       ⇒ t
(parse-number (create-string 3854 #\9))
          ⇒ error: this integer is too long
```

```{.islisp .run .values .noqb}
(length (create-string 8188))    ⇒ 8188
(create-string 8189)             ⇒ error: there is no room for this
```

```{.islisp .run .values .noqb}
(length (create-vector 59999 0)) ⇒ 59999
(create-vector 60000 0)          ⇒ error: there is no room for this
```

```{.islisp .run .values .noqb}
(length (convert (convert (create-string 127 #\a) <symbol>) <string>)) ⇒ 127
(ignore-errors (convert (create-string 128 #\a) <symbol>))             ⇒ nil
(apply #'+ (create-list 100 1))  ⇒ 100
```

```{.islisp .run .values .noqb}
(defun names (n)
  (let ((l nil))
    (for ((i 0 (+ i 1))) ((= i n) l) (setq l (cons (gensym) l)))))
(functionp (eval (list 'lambda (names 50) 1)))   ⇒ t
(ignore-errors (eval (list 'lambda (names 51) 1)))       ⇒ nil
(length (eval (cons 'list (create-list 50 1))))          ⇒ 50
(ignore-errors (eval (cons 'list (create-list 51 1))))   ⇒ nil
```

## Memory {#storage}

What a program makes is kept outside of the program's own 64K. `islisp` needs 512K. There is room for one of these at a time, or for some of each:

| What | How many |
|------------------------------|--------------------|
| pairs, that is elements of lists | 24,000 |
| floats that are in a list | 9,000 |
| symbols that are in a list | 5,300 |
| strings of 100 characters that are in a list | 7,700 |
| strings of 8,000 characters | 99 with 2 MB, 22 with 512K |

Integers above 16383, closures, objects and small strings need a cell or two each, as floats do. A string or a vector has its elements in other memory, of which there is more: two bytes for each element of a vector, one for each character. When all is in use, that is a `<storage-exhausted>`; a handler
or the prompt can go on then, once the program lets go of something.

**The stack** is for calls that wait for others. A function that calls itself, not at the end, can do so some 300 times, or 180 times with five parameters; within `catch` or `unwind-protect` 170 times; by way of `mapcar` 120. More is a `<storage-exhausted>`, `the stack is full`.

```{.islisp .run .values .noqb}
(defun sum-to (n) (if (= n 0) 0 (+ n (sum-to (- n 1)))))
(sum-to 300)                     ⇒ 45150
(sum-to 320)                     ⇒ error: the stack is full
(defun sum (n so-far) (if (= n 0) so-far (sum (- n 1) (+ n so-far))))
(sum 1000 0)                     ⇒ 500500
```

**Lists in lists** that are deep can be read some 85 levels deep, written 40, compared with `equal` 140, and compiled 40 to 55. More is `this goes too deep`, a `<storage-exhausted>` as well. Each open file makes that less: with seven, writing goes 12 levels deep. `eval` can be called from within `eval` 25 times. This is only for the first part of a list, not for how long
it is: a list can have as many elements as there are pairs.

```{.islisp .run .values .noqb}
(defun nest (n)
  (let ((l nil)) (while (> n 0) (setq l (list l)) (setq n (- n 1))) l))
(defun write-out (x)
  (let ((s (create-string-output-stream)))
    (format s "~S" x)
    (length (get-output-stream-string s))))
(write-out (nest 30))            ⇒ 63
(ignore-errors (write-out (nest 1000)))
          ⇒ error: this goes too deep
```

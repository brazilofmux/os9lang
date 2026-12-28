# Streams {#streams}

What is read comes from a stream, and what is written goes to one: the keyboard and the screen, a file, or a string.

## The standard streams {#standardstreams}

`(standard-input)`
:   The stream that is read if none is named: the keyboard, or what the shell's `<` says.

`(standard-output)`
:   The screen, or what the shell's `>` says.

`(error-output)`
:   The path for errors, or what `>>` says. The messages of errors that nothing handles are written to the standard output that was there at the beginning, not to this one.

`(with-standard-input` *stream* *form* ...`)`, `(with-standard-output` *stream* *form* ...`)`, `(with-error-output` *stream* *form* ...`)` special forms
:   Evaluate the forms, while this stream is the one that these functions return. Afterwards it is as before, however the forms were left.

```{.islisp .run .values}
(with-standard-input (create-string-input-stream "(1 2) three")
  (list (read) (read)))          ⇒ ((1 2) three)
```

`(streamp` *object*`)`
:   `t` if it is a stream.

`(input-stream-p` *object*`)`, `(output-stream-p` *object*`)`
:   `t` if it is one that can be read, or one that can be written to.

`(open-stream-p` *object*`)`
:   `t` if it is a stream that is not closed.

`(close` *stream*`)`
:   Closes it, and returns `nil`. For a file that is written it matters: only then all is on the disk. To close one again does no harm. The three of the beginning stay open.

`(finish-output` *stream*`)`
:   Sends to its place what was written so far. Returns `nil`.

```{.islisp .run .values}
(let ((s (create-string-input-stream "abc")))
  (list (streamp s) (input-stream-p s) (output-stream-p s) (streamp 5)))
          ⇒ (t t nil nil)
(let ((s (create-string-input-stream "abc")))
  (close s)
  (read-char s))                 ⇒ error: this stream is closed
```

## Reading {#reading}

All of these have the same three arguments, and all can be left out: the stream; whether the end of it is an error, `t` or `nil`; and what is returned at the end if that is `nil`. Without the second the end is an error, `<end-of-stream>`. Without the third it is `nil`.

`(read` [*stream* [*error* [*end*]]]`)`
:   Reads the next object (chapter 3), and returns it. It does not evaluate it. An end within an object is always an `<end-of-stream>`; what cannot be read is a `<parse-error>`.

`(read-char` [*stream* [*error* [*end*]]]`)`
:   The next character.

`(preview-char` [*stream* [*error* [*end*]]]`)`
:   The same, but it stays there: the next `read-char` gives it again.

`(read-line` [*stream* [*error* [*end*]]]`)`
:   A string: the rest of the line, without its end. The last line of a file does not need an end. A line can have 8,188 characters.

`(stream-ready-p` *stream*`)`
:   `t` if something can be read without waiting. For the keyboard: if a key was hit. At the end of a file or a string it is `nil`.

```{.islisp .run .values}
(let ((s (create-string-input-stream "(a b) 12 \"c\"")))
  (list (read s) (read s) (read s) (read s nil 'end)))
          ⇒ ((a b) 12 "c" end)
(let ((s (create-string-input-stream "xy")))
  (list (preview-char s) (read-char s) (read-char s) (read-char s nil)))
          ⇒ (#\x #\x #\y nil)
(read (create-string-input-stream ""))
          ⇒ error: this is the end of the stream
```

```{.islisp .run .values .differs}
(read (create-string-input-stream "(a b"))
          ⇒ error: the file ends within a list
```

A program that asks, with its answers from the keyboard:

```{.islisp .run .noqb input="Ada; 36"}
(format (standard-output) "Your name? ")
(let ((name (read-line)))
  (format (standard-output) "And your age, ~A? " name)
  (let ((age (read)))
    (format (standard-output) "In ten years: ~D.~%" (+ age 10))))
```

```{.output}
Your name? And your age, Ada? In ten years: 46.
```

## Writing: format {#format}

`(format` *stream* *string* *object* ...`)`
:   Writes the string to the stream. What begins with `~` in it is a directive, and most of them write the next one of the objects. Returns `nil`.

| Directive | Writes |
|-----|------------------------------|
| `~A` | the object, strings and characters as they are |
| `~S` | the object so that it can be read again (chapter 19) |
| `~D` | an integer |
| `~B` `~O` `~X` | an integer with the radix 2, 8, 16 |
| `~`*n*`R` | an integer with the radix *n*, 2 to 36 |
| `~G` | a number as a float |
| `~C` | a character |
| `~%` | a new line |
| `~&` | a new line, but not if it is at the beginning of one |
| `~`*n*`T` | blanks up to column *n*, counted from 0; at least one |
| `~~` | a `~` |

The letters can be small ones, too. If there are too few objects, or the directive is not one of these, that is a `<program-error>`. Too many objects do no harm.

```{.islisp .run .noqb}
(defglobal out (standard-output))
(format out "~A and ~S~%" "text" "text")
(format out "~D ~B ~O ~X ~36R ~X~%" 255 255 255 255 255 -255)
(format out "~G ~G ~C~%" 1.5 2 #\!)
(format out "one~10Ttwo~20Tthree~%")
(format out "1~10T2~20T3~%")
(format out "a line~%~&another~&and one more ~~~%")
```

```{.output}
text and "text"
255 11111111 377 FF 73 -FF
1.5 2.0 !
one       two       three
1         2         3
a line
another
and one more ~
```

```{.islisp .run .values .noqb}
(format (standard-output) "~A")
          ⇒ error: too little for the directives of: "~A"
(format (standard-output) "~5A" 1)
          ⇒ error: format does not know a directive in: "~5A"
```

A function for each directive does the same, a bit faster:

`(format-object` *stream* *object* *escape*`)`
:   `~S`, or `~A` if *escape* is `nil`.

`(format-integer` *stream* *integer* *radix*`)`
:   `~D` and those like it.

`(format-float` *stream* *number*`)`
:   `~G`.

`(format-char` *stream* *character*`)`
:   `~C`.

`(format-fresh-line` *stream*`)`
:   `~&`.

`(format-tab` *stream* *column*`)`
:   `~T`.

```{.islisp .run .differs}
(let ((out (standard-output)))
  (format-object out "a" t) (format-object out "a" nil)
  (format-tab out 8) (format-integer out 255 16)
  (format-tab out 12) (format-float out 2)
  (format-char out #\!)
  (format-fresh-line out) (format-fresh-line out)
  (format-char out #\b) (format-fresh-line out))
```

```{.output}
"a"a    FF  2.0!
b
```

## Strings as streams {#stringstreams}

`(create-string-input-stream` *string*`)`
:   A stream that reads the characters of the string.

`(create-string-output-stream)`
:   A stream that keeps what is written to it.

`(get-output-stream-string` *stream*`)`
:   A string of all that was written to it since the last time. It can be 8,188 characters long; if it is more, that is a `<storage-exhausted>`.

```{.islisp .run .values}
(let ((s (create-string-output-stream)))
  (format s "~A is ~D" 'x 5)
  (list (get-output-stream-string s) (get-output-stream-string s)))
          ⇒ ("x is 5" "")
(defun to-string (object)
  (let ((s (create-string-output-stream)))
    (format s "~S" object)
    (get-output-stream-string s)))
(to-string '(1 2.5 x))           ⇒ "(1 2.5 x)"
```

# Files and time {#files}

## Opening files {#openfile}

A file's name is a string, up to 63 characters, as NitrOS-9 has them: `"words"` in the data directory, or `"/d1/data/words"` with the whole way.

`(open-input-file` *name* [*class*]`)`
:   Opens a file that is there, and returns a stream that reads it.

`(open-output-file` *name* [*class*]`)`
:   Opens a file for writing. If there is one with this name, all that was in it is gone.

`(open-io-file` *name* [*class*]`)`
:   For both. A file that is there keeps what it has, and reading and writing begin at its start. Otherwise it is made.

*class* is `(class <character>)`, as without it, or 8: then the file has bytes, which are integers from 0 to 255.

A file that cannot be opened is a `<stream-error>`. Up to 7 can be open at once. One that the program has lost, because no variable has its stream any more, is closed when memory is collected; and all others at the end.

`(with-open-input-file (`*variable* *name* [*class*]`)` *form* ...`)`, `(with-open-output-file` ..., `(with-open-io-file` ... special forms
:   Open the file, evaluate the forms with its stream in the variable, and close it, however the forms were left.

```{.islisp .run}
(with-open-output-file (f "colors")
  (format f "red~%green~%blue~%"))
(with-open-input-file (f "colors")
  (let ((line nil) (n 0))
    (while (setq line (read-line f nil))
      (setq n (+ n 1))
      (format (standard-output) "~D: ~A~%" n line))))
```

```{.output}
1: red
2: green
3: blue
```

```{.islisp .run .values}
(open-input-file "nothing.here")
          ⇒ error: cannot open: "nothing.here"
```

The end of a line is one character, `#\newline`. As everywhere in NitrOS-9 its code is 13, not 10 as in Unix:

```{.islisp .run .values .noqb}
(with-open-output-file (f "line") (format f "ab~%"))
(with-open-input-file (f "line" 8)
  (list (read-byte f) (read-byte f) (read-byte f)))     ⇒ (97 98 13)
```

## Bytes {#bytes}

`(read-byte` *stream* [*error* [*end*]]`)`
:   The next byte, an integer. The other arguments are as in section 17.2.

`(write-byte` *byte* *stream*`)`
:   Writes one, and returns it.

These are only for files that were opened with 8, and the functions for characters only for the others.

```{.islisp .run .values}
(with-open-output-file (f "data" 8)
  (write-byte 65 f) (write-byte 255 f))          ⇒ 255
(with-open-input-file (f "data" 8)
  (list (read-byte f) (read-byte f) (read-byte f nil 'end)))
                                 ⇒ (65 255 end)
(with-open-input-file (f "data") (read-byte f))
          ⇒ error: this stream has characters, not bytes
```

## Asking about a file, and moving in it {#fileposition}

`(probe-file` *name*`)`
:   `t` if there is such a file that can be read.

`(file-length` *name* *class*`)`
:   How long it is, in characters or bytes, which is the same; the second argument is 8 or `(class <character>)`. `nil` if there is no such file.

`(file-position` *stream*`)`
:   How many bytes are before the next one that is read or written.

`(set-file-position` *stream* *n*`)`
:   Goes on from there, and returns *n*.

The last two are only for files, not for the standard streams nor for strings: a `<domain-error>`.

```{.islisp .run .values .differs}
(probe-file "nothing.here")              ⇒ nil
(file-length "nothing.here" 8)           ⇒ nil
(with-open-output-file (f "letters") (format f "abcdef"))
(list (probe-file "letters") (file-length "letters" 8))  ⇒ (t 6)
(with-open-io-file (f "letters")
  (set-file-position f 2)
  (format f "X")
  (set-file-position f 0)
  (let ((line (read-line f)))
    (list line (file-position f))))      ⇒ ("abXdef" 6)
(file-position (standard-output))        ⇒ error: this stream has no file
```

## Time {#time}

`(get-universal-time)`
:   The seconds since the beginning of 1900, by the clock of NitrOS-9. It takes this clock for Greenwich time, since NitrOS-9 has no time zones.

`(get-internal-real-time)`
:   The time since `islisp` was started, in units of which `(internal-time-units-per-second)` says how many are a second.

`(get-internal-run-time)`
:   The same number: NitrOS-9 does not count what time each program got.

`(internal-time-units-per-second)`
:   60.

```{.islisp .run .noqb}
(defun seconds (f)
  (let ((start (get-internal-real-time)))
    (funcall f)
    (quotient (- (get-internal-real-time) start)
              (internal-time-units-per-second))))
(defun count-to (n) (for ((i 0 (+ i 1))) ((= i n))))
(print (internal-time-units-per-second))
(print (< (seconds (lambda () (count-to 100)))
          (seconds (lambda () (count-to 3000)))))
```

```{.output}
60
t
```

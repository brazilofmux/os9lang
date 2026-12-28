# What the standard leaves open {#decisions}

The standard wants each implementation to say how it has decided these points. They are in the order of its text.

| The standard leaves open | Here |
|----------------------------|----------------------------------|
| More characters | all 256 codes; section 3.4 |
| More separators | blank, tab, the end of a line, a new line, a new page |
| Is it written `nil` or `()`? | `nil` |
| How is a symbol without a name written? | `#:g` and a number |
| An error that nothing handles | section 2.3 |
| Is `<standard-generic-function>` below `<standard-object>`? | no |
| In which order are arguments evaluated? | from left to right |
| More special operators | none |
| Does the list of a `&rest` share pairs with the last argument of `apply`? | no |
| `eq` of numbers | `t` for the same integer from -16384 to 16383; otherwise only for the same object |
| `eq` of characters | `t` for the same character |
| `eq` and `eql` of strings and lists that stand at two places | `nil` |
| Options of `defgeneric` | none more |
| `convert` where the standard says "I" | section 14.4 |
| More characters in the names of symbols | section 3.2 |
| `:` and `&` in names | allowed; `:rest` and `&rest` are symbols |
| The case of symbols | small letters: `ABC` is `abc` |
| `(max 2 2.0)` and the like | the first one |
| `(exp 0)`, `(log 1)`, `(sin 0)` and the like | always a float |
| `(atan2 0 0)` | a `<domain-error>` |
| The largest floats | those of IEEE 754 with 64 bits |
| How large can integers be? | 3,853 figures |
| Order of the characters | by their codes, which are ASCII |
| Elements that `create-list`, `create-array`, `create-vector` do not get | `nil` |
| Characters that `create-string` does not get | blanks |
| When do `append` and `string-append` share? | `append` its last argument; `string-append` never |
| What do string comparisons return for true? | `t` |
| The first standard streams | the shell's three paths |
| Names of files | those of NitrOS-9 |
| Files that are there, or not | section 18.1 |
| What does `close` return? | `nil` |
| `~T` if the column has been reached | one blank |
| The position in a file of characters | one for each character |
| The first element of a file | 0 |
| `set-file-position` to where nothing is | possible behind the end; the file grows when something is written there |
| The text for continuing if it is `t` | `Continue with no special action.` |
| What a handler returns to | it must not return: section 16.2 |
| `(internal-time-units-per-second)` | 60 |
| `(get-universal-time)` | the clock of NitrOS-9, taken for Greenwich time |

```{.islisp .run .values .differs}
(list (eq 16383 16383) (eq 16384 16384) (eq 1.5 1.5))    ⇒ (t nil nil)
(list (eq #\a #\a) (eq "" "") (eql "a" "a"))             ⇒ (t nil nil)
(let ((l (list 1 2)))
  (list (eq l (append '(0) l))
        (eq l (cdr (append '(0) l)))
        (eq l (apply (lambda (&rest r) r) l))))          ⇒ (nil t nil)
(let ((l nil))
  (list (setq l (cons 1 l)) (setq l (cons 2 l)))
  l)                             ⇒ (2 1)
```

## What is different {#differences}

- Nothing is known that the standard demands and that is missing, or done in another way.
- The standard calls some things errors that need not be noticed ("the consequences are undefined"). Some of these are noticed here, others do something. A constant list or string can be changed, for example; and `the` does not check.
- Memory is small. What the standard allows without a limit has limits here: chapter 23.

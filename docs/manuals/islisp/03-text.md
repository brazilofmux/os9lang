# The text of a program {#text}

What the reader makes of a text is an object: a list, a symbol, a number. A program is a sequence of such objects, and `read` (section 17.2) does the
same with any other text. The other direction, how objects are written, is chapter 19; what the prompt and `~S` write can be read again, if there is any notation for it.

## Blanks and comments {#comments}

Blanks, tabs and line ends stand between things, and it does not matter how many. A comment counts as a blank:

`;`
:   Up to the end of the line.

`#|` ... `|#`
:   Over any number of lines. One can be inside of another.

```{.islisp .run .values .differs}
(+ 1 ; one
   #| and #| within it |# this |# 2)   ⇒ 3
```

These characters end a symbol or a number that stands before them, so nothing needs to be between: `(` `)` `"` `'` `` ` `` `,` `;`

## Symbols {#symbolnames}

A symbol is written as its name. All of what is not a number and has no other meaning is one, up to 127 characters:

```{.islisp .run .values}
(list 'a 'list->vector '*top* '1+ '<=)  ⇒ (a list->vector *top* 1+ <=)
```

Large letters are the same as small ones, and it is the small ones that are in the name. Between bars all characters mean themselves; so does a single one after `\`:

```{.islisp .run .values}
(eq 'Total 'TOTAL)               ⇒ t
```

```{.islisp .run .values .differs}
(eq 'total '|TOTAL|)             ⇒ nil
'|two words|                     ⇒ |two words|
(eq 'a\ b '|a b|)                ⇒ t
'|a\|b|                          ⇒ |a\|b|
'|12|                            ⇒ |12|
(symbolp '|12|)                  ⇒ t
```

The bars are written only where they are needed.

A name that begins with `:` or has a `&` is reserved by the standard: `:rest`, `&rest`, `:initarg` and such are symbols here, but a variable cannot have a name that begins with one of the two:

```{.islisp .run .values .noqb}
(symbolp ':rest)                 ⇒ t
(let ((:x 1)) 2)   ⇒ error: not a variable's name in: (let ((:x 1)) 2)
:x                               ⇒ error: there is no variable: :x
```

`()` is another way to write the symbol `nil`.

## Numbers {#numbertext}

An integer is a sequence of figures, with a sign or without. After `#b`, `#o` or `#x` it is binary, octal or hexadecimal:

```{.islisp .run .values}
(list 12 -12 +12)                ⇒ (12 -12 12)
(list #b101 #o777 #xFF #x-ff)    ⇒ (5 511 255 -255)
123456789012345678901234567890   ⇒ 123456789012345678901234567890
```

A float has a point, with at least one figure on each side, or an exponent, or both:

```{.islisp .run .values}
(list 1.5 -0.25 1.5e3 2E10)      ⇒ (1.5 -0.25 1500.0 20000000000.0)
```

What looks like a number but is none of these is a symbol: `1.`, `.5`, `1+`, `1.e5`. One that is too large for a float is an error, and one that is too small is `0.0` (section 10.2).

```{.islisp .run .values .noqb}
(list (symbolp '1.) (symbolp '.5) (symbolp '1.e5))  ⇒ (t t t)
'1e400                           ⇒ error: this float is too large
```

## Characters {#chartext}

`#\` and the character itself: `#\a`, `#\A`, `#\(`. Two have names, `#\newline` and `#\space`, in letters of any size. There are no others.

```{.islisp .run .values}
(list #\a #\A #\( #\space)       ⇒ (#\a #\A #\( #\space)
(eql #\Newline #\newline)        ⇒ t
```

```{.islisp .run .values .noqb}
'#\tab      ⇒ error: there is no character with this name
```

## Strings {#stringtext}

Characters between quotes. A quote or a `\` in it has a `\` before it. A `\` before anything else is left out, so `\n` is only an `n`; a line end can stand in a string as it is. In a program a string
can have 2,000 characters, one that is made up to 8,188.

```{.islisp .run .values}
"say \"yes\""                    ⇒ "say \"yes\""
(length "two
lines")                          ⇒ 9
```

```{.islisp .run .values .differs}
(length "a\\b")                  ⇒ 3
```

```{.islisp .run .values .noqb}
"a\nb"                           ⇒ "anb"
```

## Lists, vectors, arrays {#listtext}

`(` *object* ... `)`
:   A list. `()` is `nil`.

`(` *object* ... `.` *object* `)`
:   One that does not end with `nil`, but with the last object (section 12.1). The point needs a blank on each side.

`#(` *object* ... `)`
:   A vector.

`#`*n*`a` *object*
:   An array with *n* dimensions. The object is a list of lists: the rows, in each of these the columns, and so on. All must be of the same length. `#1a(1 2)` is the vector `#(1 2)`.

```{.islisp .run .values}
'(a (b c) () d)                  ⇒ (a (b c) nil d)
'(a . (b . (c)))                 ⇒ (a b c)
'(a b . c)                       ⇒ (a b . c)
#(1 "two" three)                 ⇒ #(1 "two" three)
#2a((1 2 3) (4 5 6))             ⇒ #2a((1 2 3) (4 5 6))
```

```{.islisp .run .values .noqb}
'#2a((1 2) (3))         ⇒ error: the parts of this array are not alike
'(a . b c)              ⇒ error: there is too much after a .
```

## Abbreviations {#prefixes}

| Written | Is |
|-------|----------------------|
| `'`*form* | `(quote` *form*`)` |
| `#'`*name* | `(function` *name*`)` |
| `` ` ``*form* | `(quasiquote` *form*`)` |
| `,`*form* | `(unquote` *form*`)` |
| `,@`*form* | `(unquote-splicing` *form*`)` |

The last three are for macros: section 8.2. The writer does not use them:

```{.islisp .run .values .differs}
''a                              ⇒ (quote a)
'(f #'g)                         ⇒ (f (function g))
'`(a ,b)                         ⇒ (quasiquote (a (unquote b)))
```

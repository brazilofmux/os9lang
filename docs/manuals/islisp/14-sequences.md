# Sequences and classes of objects {#sequences}

Lists, vectors and strings are sequences. These functions take any of them. Arrays with other dimensions are none.

## Functions for sequences {#sequencefunctions}

`(length` *sequence*`)`
:   How many elements it has. Of a list that does not end with `nil` it counts the pairs.

`(elt` *sequence* *n*`)`
:   The element number *n*, from 0 on.

`(set-elt` *value* *sequence* *n*`)`
:   Puts another object there, and returns it. `(setf (elt` *sequence* *n*`)` *value*`)` is the same.

`(subseq` *sequence* *from* *to*`)`
:   A new sequence of the same kind: the elements from number *from* to the one before number *to*. *to* can be the length, and must be given.

```{.islisp .run .values}
(list (length '(a b c)) (length #(1 2)) (length "four"))     ⇒ (3 2 4)
(length '(1 2 . 3))              ⇒ 2
(elt '(a b c) 2)                 ⇒ c
(elt '(a b c) 3)                 ⇒ error: there is no element: 3
(elt "abc" -1)                   ⇒ error: this must not be below 0: -1
(subseq '(a b c d) 1 3)          ⇒ (b c)
(subseq #(1 2 3) 0 2)            ⇒ #(1 2)
(subseq "abc" 1 4)               ⇒ error: there is no element: 4
```

`(map-into` *target* *function* *sequence* ...`)`
:   Calls the function for the first elements of all the sequences, then for the second ones and so on, and puts the results into the *target*, which it returns. It ends with the shortest, also if that is the target; what is behind that stays.
    The target can be one of the sequences.

```{.islisp .run .values}
(map-into (list 0 0 0) #'+ '(1 2 3) #(10 20 30))     ⇒ (11 22 33)
(let ((v (vector 1 2 3))) (map-into v #'- v))        ⇒ #(-1 -2 -3)
(map-into (list 'a 'b 'c) #'identity '(1 2))         ⇒ (1 2 c)
(let ((n 0))
  (map-into (create-vector 4) (lambda () (setq n (+ n 2)))))   ⇒ #(2 4 6 8)
```

## The class of an object {#classof}

Each object belongs to one class, and to all classes above that one. The names of classes are in angle brackets, by custom.

`(class-of` *object*`)`
:   Its class, an object, too.

`(class` *name*`)` special form
:   The class with this name. The name is not evaluated.

`(instancep` *object* *class*`)`
:   `t` if the object belongs to the class, or to one below it.

`(subclassp` *a* *b*`)`
:   `t` if class *a* is below class *b*. A class is not below itself.

```{.islisp .run .values .differs}
(mapcar #'class-of '(1 1.5 a))
          ⇒ (#<class <integer>> #<class <float>> #<class <symbol>>)
(instancep 1 (class <number>))   ⇒ t
(instancep nil (class <symbol>)) ⇒ t
(subclassp (class <integer>) (class <number>))       ⇒ t
(subclassp (class <number>) (class <number>))        ⇒ nil
(class <nothing>)                ⇒ error: there is no class: <nothing>
```

These are the classes that are there at the start, and what they are for. Each is below the one that is less far to the right:

```
<object>                          everything
   <basic-array>                  chapter 13
      <basic-array*>
         <general-array*>
      <basic-vector>
         <general-vector>
         <string>                 chapter 11
   <built-in-class>               the class of the classes that are here
   <character>                    chapter 11
   <function>                     chapter 4
      <generic-function>
         <standard-generic-function>
   <list>                         chapter 12
      <cons>
      <null>                      of nil, which is also below <symbol>
   <symbol>                       chapter 9
   <number>                       chapter 10
      <float>
      <integer>
   <serious-condition>            section 16.1 has those below
   <standard-class>               the class of the classes of defclass
   <standard-object>              all objects of such classes: chapter 15
   <stream>                       chapter 17
```

`<object>`
:   Everything belongs to it.

`<basic-array>`, `<basic-array*>`, `<general-array*>`, `<basic-vector>`, `<general-vector>`, `<string>`
:   Arrays, vectors and strings.

`<character>`, `<symbol>`, `<number>`, `<integer>`, `<float>`
:   Each what its name says.

`<list>`, `<cons>`, `<null>`
:   Lists: a pair, or `nil`.

`<function>`, `<generic-function>`, `<standard-generic-function>`
:   Functions; the last two those of `defgeneric`.

`<stream>`
:   Streams.

`<built-in-class>`, `<standard-class>`, `<standard-object>`
:   Classes themselves, and the objects of a program's own classes. Conditions can be created, so their classes are of `<standard-class>`, too.

## Saying what class it is {#assure}

`(the` *class* *form*`)` special form
:   The value of the form. It tells the reader of the program that the value belongs to this class. Nothing is checked, and it does not make the program faster here.

`(assure` *class* *form*`)` special form
:   The same, but it is checked: if the value does not belong to the class, that is a `<domain-error>`.

```{.islisp .run .values}
(assure <integer> (+ 1 2))       ⇒ 3
(assure <integer> 1.5)
          ⇒ error: not of the class that it should have: 1.5
```

## From one class to another {#convert}

`(convert` *object* *class*`)` special form
:   Makes an object of the class that corresponds to this one. The class is only a name. If the object belongs to the class already, it is the result itself.

| From | To | |
|--------------|---------------|----------------------------|
| `<character>` | `<integer>` | its code |
| `<character>` | `<symbol>` | the one with this name |
| `<integer>` | `<character>` | the one with this code, 0 to 255 |
| `<integer>` | `<float>` | as `float` |
| `<integer>`, `<float>` | `<string>` | how it is written |
| `<symbol>` | `<string>` | its name |
| `<string>` | `<symbol>` | the symbol with this name, at most 127 characters |
| `<string>` | `<integer>`, `<float>` | the number that is written there; it must be of this class |
| `<string>` | `<general-vector>`, `<list>` | its characters |
| `<general-vector>` | `<list>` | its elements |
| `<list>` | `<general-vector>` | its elements; it must end with `nil` |

Everything else is a `<domain-error>`, also a string that has no such number. For a float that is to become an integer there are `floor`, `ceiling`, `truncate` and `round`.

```{.islisp .run .values}
(convert #\A <integer>)          ⇒ 65
(convert 65 <character>)         ⇒ #\A
(convert 3 <float>)              ⇒ 3.0
(convert 1.5 <string>)           ⇒ "1.5"
(convert "42" <integer>)         ⇒ 42
(convert 'abc <string>)          ⇒ "abc"
(convert "abc" <symbol>)         ⇒ abc
(convert "abc" <list>)           ⇒ (#\a #\b #\c)
(convert '(1 2 3) <general-vector>)  ⇒ #(1 2 3)
(convert 1.5 <integer>)
          ⇒ error: this cannot be converted to that class: 1.5
(convert "1.5" <integer>)
          ⇒ error: this cannot be converted to that class: "1.5"
```

`nil` is a symbol and a list: `(convert nil <string>)` is `"nil"`, and `(convert nil <general-vector>)` a vector without elements.

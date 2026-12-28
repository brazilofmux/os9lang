# Classes and generic functions {#classes}

A program can have classes of its own. Their objects have slots, places for values with names. What can be done with them is not in the class but in generic functions, and these choose by the classes of all their arguments.

## A class {#defclass}

`(defclass` *name* `(`*class* ...`)` `(`*slot* ...`)` *option* ...`)` defining form
:   A new class, below these ones, or below `<standard-object>` if there are none. It returns the name.

A slot is a name, or `(`*name* *option* ...`)`. The options, each with something behind it:

`:initarg` *name*
:   The value can be given to `create` behind this name. There can be more than one.

`:initform` *form*
:   If it is not given, the form is evaluated for each new object, where `defclass` stands. There can be only one.

`:reader` *name*
:   A generic function that returns the value.

`:writer` *name*
:   One that sets it: `(`*name* *value* *object*`)`.

`:accessor` *name*
:   One that returns it, and with `(setf (`*name* *object*`)` *value*`)` it is set.

`:boundp` *name*
:   One that returns `t` if there is a value.

And for the class itself:

`(:abstractp t)`
:   Nothing can be created from this class, only from others below it. `(:abstractp nil)` is as without it.

`(:metaclass <standard-class>)`
:   Changes nothing: this is the only one there is.

```{.islisp .run .values .wide .differs}
(defclass <shape> ()
  ((name :initarg name :initform "a shape" :accessor name))
  (:abstractp t))
(defclass <box> (<shape>)
  ((width :initarg width :reader width :boundp width-p)
   (height :initarg height :reader height)))
(defglobal b (create (class <box>) 'width 4 'height 3))
(list (width b) (height b) (name b))     ⇒ (4 3 "a shape")
(setf (name b) "my box")         ⇒ "my box"
(name b)                         ⇒ "my box"
(width-p b)                      ⇒ t
(width-p (create (class <box>))) ⇒ nil
(width (create (class <box>)))   ⇒ error: this slot has no value: width
(width 5)
 ⇒ error: there is no method for these arguments of: #<generic-function width>
```

The object has all slots of the classes above. If a slot with the same name is there twice, it is one slot: it has all `:initarg` names, and the `:initform` of the lower class. The functions belong to the class, so two classes may have readers with the same name.

There can be several classes above, if they have none in common but `<standard-object>` and `<object>`. Of the built-in classes only `<standard-object>` and those of conditions (section 16.1) can be there.

```{.islisp .run .values}
(defclass <a> () ())
(defclass <b> (<a>) ())
(defclass <c> (<a>) ())
(defclass <d> (<b> <c>) ())
          ⇒ error: the classes above it have one in common, for: <d>
(defclass <even> (<integer>) ())
          ⇒ error: there can be no class below this one: <integer>
```

A class with the name of an older one replaces it, but objects and classes that are there keep the old one.

## Creating objects {#create}

`(create` *class* [*name* *value*] ...`)`
:   A new object of the class. The first argument is the class itself, so it is mostly `(create (class` *name*`)` ...`)`. The names are those of `:initarg`; one that no slot has does no harm.

`create` makes the object, still without values, and gives it to `initialize-object`:

`(initialize-object` *object* *arguments*`)`
:   A generic function that gives the slots their values, and returns the object. *arguments* is the list of names and values. Slots that have a value already are left alone.

A program can have methods for it. An `:after` method finds the slots with their values:

```{.islisp .run .values}
(defclass <square> ()
  ((side :initarg side :accessor side) (area :accessor area)))
(defmethod initialize-object :after ((s <square>) arguments)
  (setf (area s) (* (side s) (side s))))
(area (create (class <square>) 'side 5))         ⇒ 25
```

## Generic functions {#defgeneric}

`(defgeneric` *name* *parameters* *option* ...`)` defining form
:   A generic function, still without methods. Of the parameters only the number matters, and whether there is a `&rest` or `:rest`. If there was one with this name, its methods are gone. It returns the name.

`(defmethod` *name* [*qualifier*] *parameters* *form* ...`)` defining form
:   One more method for it. A parameter is a name, or `(`*name* *class*`)`: then the method is only for arguments of this class. A method for the same classes with the same qualifier is replaced. It returns the name.

```{.islisp .run .values .wide .differs}
(defgeneric kind (x))
(defmethod kind ((x <integer>)) 'integer)
(defmethod kind ((x <number>)) 'number)
(defmethod kind ((x <list>)) 'list)
(defmethod kind ((x <null>)) 'nothing)
(mapcar #'kind '(1 1.5 (1) nil))         ⇒ (integer number list nothing)
(kind "a")
 ⇒ error: there is no method for these arguments of: #<generic-function kind>
```

All needed arguments count, the first one most:

```{.islisp .run .values}
(defgeneric meet (a b))
(defmethod meet (a b) 'any)
(defmethod meet ((a <integer>) b) 'integer-any)
(defmethod meet (a (b <integer>)) 'any-integer)
(defmethod meet ((a <integer>) (b <integer>)) 'integers)
(list (meet 1 2) (meet 1 'x) (meet 'x 1) (meet 'x 'y))
          ⇒ (integers integer-any any-integer any)
```

A method must have as many parameters as the generic function, and `&rest` if that has it. There must be a `defgeneric` before the first `defmethod`. Methods for built-in functions, such as `car`, are not possible; `initialize-object` and `report-condition` are the two generic functions that are there.

The options of `defgeneric`:

`(:method` [*qualifier*] *parameters* *form* ...`)`
:   The same as a `defmethod` after it.

`(:method-combination` *name*`)`
:   `standard`, as without it; or `nil`, then methods can have no qualifiers.

`(:generic-function-class <standard-generic-function>)`
:   Changes nothing.

`(generic-function-p` *object*`)`
:   `t` if it is a generic function, also one that `defclass` made.

```{.islisp .run .values}
(defgeneric double (x)
  (:method ((x <number>)) (* x 2))
  (:method ((x <string>)) (string-append x x)))
(list (double 4) (double "ab"))  ⇒ (8 "abab")
(list (generic-function-p #'double) (generic-function-p #'car))  ⇒ (t nil)
(defmethod nothing (x) x)        ⇒ error: there is no function: nothing
(defmethod double (x y) x)
          ⇒ error: these are not the arguments of: double
```

## Methods that work together {#combination}

A method without a qualifier is a primary method. Only the one that is nearest to the arguments' classes runs, but it can call the next one.

`(call-next-method)`
:   Calls the next method with the same arguments, and returns its value. If there is none that is an error, a `<program-error>`. It has no arguments itself.

`(next-method-p)`
:   `t` if there is a next one.

These two are only within a method. The qualifiers are for methods that run besides:

`:before`
:   Before the primary method; the nearest class first. The values are not used.

`:after`
:   After it; the nearest class last. The values are not used either.

`:around`
:   Instead of all others, the nearest class first. With `call-next-method` it can have them run: first the next `:around` method, then all `:before` ones, the primary one, and the `:after` ones.

```{.islisp .run .differs}
(defclass <animal> () ())
(defclass <bird> (<animal>) ())
(defun say (x) (format (standard-output) "~A " x))

(defgeneric move (a))
(defmethod move ((a <animal>)) (say "walks") 'done)
(defmethod move ((a <bird>)) (say "flies") (call-next-method))
(defmethod move :before ((a <animal>)) (say "before-animal"))
(defmethod move :before ((a <bird>)) (say "before-bird"))
(defmethod move :after ((a <animal>)) (say "after-animal"))
(defmethod move :after ((a <bird>)) (say "after-bird"))
(defmethod move :around ((a <bird>))
  (say "[") (let ((v (call-next-method))) (say "]") (list v)))

(print (move (create (class <animal>))))
(print (move (create (class <bird>))))
```

```{.output}
before-animal walks after-animal done
[ before-bird before-animal flies walks after-animal after-bird ] (done)
```

## Accessors by hand {#setfgeneric}

The name of a generic function can be `(setf` *name*`)`. `(setf (`*name* *argument* ...`)` *value*`)` calls it, with the value before the arguments. This is also what `:accessor` makes.

```{.islisp .run .values}
(defgeneric first (l))
(defgeneric (setf first) (value l))
(defmethod first ((l <cons>)) (car l))
(defmethod (setf first) (value (l <cons>)) (set-car value l))
(let ((l (list 1 2 3))) (setf (first l) 'one) l)         ⇒ (one 2 3)
```

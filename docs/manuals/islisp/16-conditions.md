# Conditions {#conditions}

If something goes wrong, an object is made that says what, a condition, and it is signaled: a function is called that can do something about it, a handler. If there is none, the message is written, and the program ends, or at the prompt the form.

## The classes of conditions {#conditionclasses}

```
<serious-condition>
   <error>
      <arithmetic-error>
         <division-by-zero>
         <floating-point-overflow>
         <floating-point-underflow>
      <control-error>
      <parse-error>
      <program-error>
         <domain-error>
         <undefined-entity>
            <unbound-variable>
            <undefined-function>
      <simple-error>
      <stream-error>
         <end-of-stream>
   <storage-exhausted>
```

`<serious-condition>`, `<error>`
:   All conditions that are signaled here belong to the first. All but `<storage-exhausted>` belong to the second.

`<arithmetic-error>`, `<division-by-zero>`, `<floating-point-overflow>`, `<floating-point-underflow>`
:   Numbers. The last one is never signaled here: a float that is too small becomes 0.

`<control-error>`
:   An exit to where nothing is: `throw` without a `catch`, or a block that was left.

`<parse-error>`
:   A text that `read` or `parse-number` cannot read.

`<program-error>`
:   The program is not right: a wrong number of arguments, an element that is not there.

`<domain-error>`
:   An argument of the wrong class, or with a value that is not possible.

`<undefined-entity>`, `<unbound-variable>`, `<undefined-function>`
:   A name that nothing has: of a class; a variable; a function.

`<simple-error>`
:   What `error` and `cerror` signal.

`<stream-error>`, `<end-of-stream>`
:   Files: one that cannot be opened, a full disk; and the end of an input.

`<storage-exhausted>`
:   There is no more memory, or the stack is full, or something is too large.

Chapter 24 says for each message which class it has.

## Handlers {#withhandler}

`(with-handler` *function* *form* ...`)` special form
:   Evaluates the forms and returns the value of the last. If a condition is signaled meanwhile, the function is called with it as its argument.

The function runs where the condition was signaled; nothing has been left yet. While it runs, the handlers around this one are in use, not this one itself.

It must not return: it goes elsewhere with `return-from`, `throw` or `go`, or on with `continue-condition`. If it does return, the message is written as without a handler, with `; and its handler returned`.

`(ignore-errors` *form* ...`)` special form
:   As `progn`, but if there is an `<error>`, it returns `nil`. A `<storage-exhausted>` is no `<error>`.

```{.islisp .run .values}
(defun safely (f)
  (block b
    (with-handler
      (lambda (c) (return-from b (list 'failed (class-of c))))
      (funcall f))))
(safely (lambda () (+ 1 2)))     ⇒ 3
(safely (lambda () (car 5)))     ⇒ (failed #<class <domain-error>>)
(ignore-errors (car 5))          ⇒ nil
(ignore-errors 1 2)              ⇒ 2
```

```{.islisp .run .values .differs}
(with-handler (lambda (c) 'nothing) (car 5))
          ⇒ error: not a pair: 5; and its handler returned
```

Handlers one in the other:

```{.islisp .run .values}
(catch 'out
  (with-handler (lambda (c) (throw 'out 'outer))
    (with-handler (lambda (c) (car 1))      ; an error in the handler itself
      (car 5))))                 ⇒ outer
```

A handler gets every condition. If it wants only some, it looks at the class, and gives the others on:

```{.islisp .run .values}
(defun divide (a b)
  (block b
    (with-handler
      (lambda (c)
        (if (instancep c (class <division-by-zero>))
            (return-from b 'infinite)
          (signal-condition c nil)))
      (quotient a b))))
(divide 6 3)                     ⇒ 2
(divide 6 0)                     ⇒ infinite
(divide 6 'x)                    ⇒ error: not a number: x
```

## Signaling {#error}

`(error` *string* *object* ...`)`
:   Signals a `<simple-error>`. Its message is what `format` makes of these. `error` never returns.

`(cerror` *continue* *string* *object* ...`)`
:   The same, but a handler can continue: then `cerror` returns. *continue* is a text that says what happens in this case; it can have directives, too, for the same objects.

`(signal-condition` *condition* *continue*`)`
:   Signals any condition. If *continue* is `nil`, it cannot be continued. Otherwise it is a string that says what happens then, or any other object, which stands for a usual text.

`(continue-condition` *condition* [*value*]`)`
:   In a handler: goes back to the `cerror` or `signal-condition`, which returns the value, or `nil`. If the condition cannot be continued, that is a `<control-error>`.

`(condition-continuable` *condition*`)`
:   The text that was given for continuing, or `nil` if that is not possible.

```{.islisp .run .values .differs}
(error "~A is not ~A" 'this 'that)       ⇒ error: this is not that
(defun half (n)
  (if (= (mod n 2) 0) (div n 2)
    (cerror "Take what is given." "~D is odd" n)))
(with-handler (lambda (c) (continue-condition c 0))
  (list (half 8) (half 7)))      ⇒ (4 0)
(half 7)                         ⇒ error: 7 is odd
(with-handler (lambda (c) (continue-condition c 0)) (error "no"))
          ⇒ error: this cannot be continued: #<simple-error>
```

```{.islisp .run .values .noqb}
(let ((text nil))
  (with-handler (lambda (c)
                  (setq text (condition-continuable c))
                  (continue-condition c))
    (cerror "Go on with ~A." "~A is bad" 5))
  text)                          ⇒ "Go on with 5."
```

At the prompt there is no question whether to continue: an error that nothing handles ends the form.

## What a condition has {#conditionparts}

`(report-condition` *condition* *stream*`)`
:   Writes the message to the stream, and returns the condition. A generic function.

`(domain-error-object` *condition*`)`, `(domain-error-expected-class` *condition*`)`
:   Of a `<domain-error>`: the object that was wrong, and the class that it should have had.

`(undefined-entity-name` *condition*`)`, `(undefined-entity-namespace` *condition*`)`
:   Of an `<undefined-entity>`: its name, and one of the symbols `variable`, `dynamic-variable`, `function` and `class`.

`(arithmetic-error-operation` *condition*`)`, `(arithmetic-error-operands` *condition*`)`
:   Of an `<arithmetic-error>`: the function, and the list of its arguments.

`(parse-error-string` *condition*`)`, `(parse-error-expected-class` *condition*`)`
:   Of a `<parse-error>`: the text, or what is known of it, and the class of what it should have been.

`(simple-error-format-string` *condition*`)`, `(simple-error-format-arguments` *condition*`)`
:   Of a `<simple-error>`: the string that `error` had, and the list of its objects.

`(stream-error-stream` *condition*`)`
:   Of a `<stream-error>`: the stream.

Each is a `<domain-error>` for a condition of another class.

```{.islisp .run .values .noqb}
(defmacro caught (form)
  `(block b (with-handler (lambda (c) (return-from b c)) ,form)))
(let ((c (caught (car 5))))
  (list (domain-error-object c) (domain-error-expected-class c)))
          ⇒ (5 #<class <cons>>)
(let ((c (caught (nothing 5))))
  (list (undefined-entity-name c) (undefined-entity-namespace c)))
          ⇒ (nothing function)
(let ((c (caught (quotient 5 0))))
  (list (arithmetic-error-operation c) (arithmetic-error-operands c)))
          ⇒ (#<function quotient> (5 0))
(let ((s (create-string-output-stream)))
  (report-condition (caught (elt "abc" 7)) s)
  (get-output-stream-string s))
          ⇒ "there is no element: 7"
(domain-error-object (caught (error "a")))
          ⇒ error: this has nothing of that name: #<simple-error>
```

## Conditions of a program's own {#ownconditions}

A class below `<serious-condition>` or any other class of conditions is made with `defclass`. `create` makes a condition of it, and `signal-condition` signals it. A method for `report-condition` writes its message.

```{.islisp .run .noqb}
(defclass <too-heavy> (<error>)
  ((weight :initarg weight :reader weight)))
(defmethod report-condition ((c <too-heavy>) stream)
  (format stream "~D kg is too heavy" (weight c)))

(defun load-it (kg)
  (if (> kg 100)
      (signal-condition (create (class <too-heavy>) 'weight kg) nil)
    kg))

(print (load-it 80))
(print (block b
  (with-handler (lambda (c) (return-from b (list 'only (weight c) 'kg)))
    (load-it 200))))
(load-it 120)
```

```{.output}
80
(only 200 kg)
error: 120 kg is too heavy
```

Conditions of the built-in classes can be created, too. The names of their slots, for `create`, are `object` and `expected-class`; `name` and `namespace`; `operation` and `operands`; `string` and `expected-class`; `format-string` and `format-arguments`; `stream`.

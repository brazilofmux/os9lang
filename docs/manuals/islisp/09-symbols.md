# Symbols and their properties {#symbols}

Two symbols with the same name are the same object. So `eq` compares them, which is much faster than to compare strings.

`(symbolp` *object*`)`
:   `t` if it is a symbol. `nil` is one, too.

```{.islisp .run .values}
(list (symbolp 'a) (symbolp nil) (symbolp "a"))    ⇒ (t t nil)
```

`(convert` *symbol* `<string>)` gives its name, and `(convert` *string* `<symbol>)` the symbol with a name: section 14.4.

## Properties {#properties}

Each symbol has a list of properties: names, which are symbols, too, with any object as a value.

`(property` *symbol* *name* [*other*]`)`
:   The value of the property *name*. If there is none, that is *other*, or `nil`.

`(set-property` *value* *symbol* *name*`)`
:   Gives the symbol this property, or gives it a new value, and returns the value. `(setf (property` *symbol* *name*`)` *value*`)` is the same.

`(remove-property` *symbol* *name*`)`
:   Takes the property away, and returns the value that it had, or `nil`.

```{.islisp .run .values}
(set-property 1815 'ada 'born)   ⇒ 1815
(setf (property 'ada 'city) "London")    ⇒ "London"
(property 'ada 'born)            ⇒ 1815
(property 'ada 'died 'unknown)   ⇒ unknown
(remove-property 'ada 'born)     ⇒ 1815
(property 'ada 'born)            ⇒ nil
(property "ada" 'born)           ⇒ error: not a symbol: "ada"
```

Properties are found by looking through them one after the other: for a table with many names it is good that each name has its own.

# Messages {#messages}

`error: ` and one of these texts. Most have a colon behind them and then what is wrong, written as `~S` does it. The class is that of the condition.

## Wrong arguments: domain-error {#msg-domain}

| Message | |
|------------------------|--------------------------|
| not a pair, not a list, not a sequence | a list is wanted, or a vector or string, too |
| not a number, not an integer, this must not be below 0 | |
| not a character, not a string, not a symbol | |
| not a function | also a name with a quote where a function is wanted: `#'car`, not `'car` |
| not an array, not a general array | the second: `garef` with a string |
| not a class, not a condition, not a stream | |
| not of the class that it should have | from `assure` |
| there is no result for | a function of numbers, such as `(sqrt -1)` |
| this cannot be converted to that class | section 14.4 |
| this has nothing of that name | a reader for another class |
| this stream is not for input, this stream is not for output | |
| this stream has characters, not bytes; this stream has bytes, not characters | section 18.2 |
| this stream does not make a string, this stream has no file | |
| not a byte, not a radix from 2 to 36 | |
| there is no such column, there is no such place in the file | |
| not a file's name, neither 8 nor the class `<character>` | when opening a file |
| too small or too large, not a piece of a picture like this | chapter 20 |

## Mistakes in the program: program-error {#msg-program}

| Message | |
|------------------------|--------------------------|
| a wrong number of arguments for, too few arguments for | in a call |
| too many arguments, the arguments are not a list | for `apply` |
| there is no element, a wrong number of indices for | `elt`, `aref` |
| too little for the directives of, format does not know a directive in | section 17.3 |
| this function is built in, this class is built in | it cannot be defined anew |
| this class cannot be created from | an abstract class, or a built-in one |
| there can be no class below this one | |
| the classes above it have one in common, for | section 15.1 |
| this is not a generic function | `defmethod` for a usual function |
| these are not the arguments of | a method with another number of them |
| this method cannot have a qualifier | `:method-combination nil` |
| there is no method for these arguments of, there is no next method | section 15.3 |
| this slot has no value | |
| there is no value after | the last name for `create` |
| an option is not right in | `defclass`, `defgeneric`, `defmethod` |

These come when a form is compiled, before anything of it runs:

| Message | |
|------------------------|--------------------------|
| something is missing in, this form is not right | |
| not a variable and a form in, not a variable and forms in | `let` and the like; `for` |
| not a variable's name in, not a name in | |
| the same name twice in | |
| one variable must come after &rest in | |
| not a place in | `setf` |
| not a list of keys, or t in the middle, in | `case` |
| not a function in, not a function's name begins | `flet`, `labels`; what a call begins with |
| a constant cannot be set, this is a constant | |
| this is the name of a special form | |
| too large, too many arguments in, too many variables in | section 23.1 |

## Names: undefined-entity {#msg-names}

| Message | Class |
|------------------------|--------------------------|
| there is no variable, there is no dynamic variable | `<unbound-variable>` |
| there is no function | `<undefined-function>` |
| there is no class | `<undefined-entity>` |

## Exits and conditions: control-error {#msg-control}

| Message | |
|------------------------|--------------------------|
| nothing catches | `throw` |
| the block or tagbody was left before | section 7.1 |
| there is no such block around, there is no such tag around | when it is compiled |
| this cannot be continued | section 16.3 |
| not inside of a catch, a handler or a binding | `save-image` |
| there is no picture: gopen makes one | |

If a handler returned, `; and its handler returned` stands behind the message.

## Numbers {#msg-numbers}

| Message | Class |
|------------------------|--------------------------|
| division by zero | `<division-by-zero>` |
| a float is too large | `<floating-point-overflow>` |

## Files and streams {#msg-streams}

| Message | Class |
|------------------------|--------------------------|
| cannot open, this stream is closed | `<stream-error>` |
| this cannot be written to the file | `<stream-error>`: the disk is full, mostly |
| this is the end of the stream | `<end-of-stream>` |
| the file ends within a form, the file ends within a list, the file ends within a string, the file ends within bars | `<end-of-stream>`: a parenthesis or a quote is missing |

## Reading: parse-error {#msg-read}

| Message | |
|------------------------|--------------------------|
| there is a . or ) too many | |
| there is nothing before the ., there is too much after a . | |
| this # is not known, there is no character with this name | |
| not the text of a number | `parse-number` |
| this float is too large | |
| the parts of this array are not alike | |
| this is too large, this string is too long | section 23.1 |

## No more room: storage-exhausted {#msg-storage}

| Message | |
|------------------------|--------------------------|
| there is no room for more cells | pairs and all that is small: section 23.2 |
| there is no room for this | strings, vectors, code |
| this integer is too long | |
| the stack is full, this goes too deep | a function that calls itself for ever, perhaps |

## Others {#msg-others}

`Break`
:   The Break key. This is no condition.

`this file is of another islisp`, `this cannot be in a compiled file`
:   Compiled files: section 2.5. The class is `<error>`.

These have no `error:` before them. They come from the command itself:

`islisp: cannot open` *name*
:   There is no such file or image.

`islisp: the image` *name* `is broken`, `was made by another islisp`, `is too large for this computer`
:   For `islisp.img` too: then it must be copied again from the disk.

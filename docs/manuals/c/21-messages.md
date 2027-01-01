# The compiler's messages {#messages}

There is only one at a time: the compiler stops at the first mistake. It says which part it is from, and the line; in a header also that file's name:
`c1: my.h, line 4: missing: ';'`. The place is where the compiler was when it noticed, which may be a line later than the mistake.

## From c1, about the text {#messages-text}

| Message | Means |
|----------------------|----------------------|
| a quote is missing | `"` or `'` before the end of the line |
| a comment does not end | |
| a string is too long, a word is too long | section 20.1 |
| a bad digit in a number, a number's exponent is missing | |
| this number is too large, this number is too long | |
| this cannot be: ... | a character that C does not have |
| cannot open ... | an `#include`d file |
| a file's name is missing, a file's name does not end | after `#include` or `#line` |
| a number is missing | after `#line` |
| this is no directive: #..., a directive is missing after # | |
| #if is missing, #endif is missing | |
| #else is there twice, #elif after #else | |
| too many #if, one in the other | |
| #error ... | the program says so itself |
| defined before with another text: ... | a macro |
| not the right number of arguments: ..., too many arguments: ..., the arguments do not end: ... | a macro's |
| too many parameters: ..., this is not a parameter: ..., ## needs something on both sides | in a `#define` |
| a macro becomes too long | |
| too many files or macros, one in the other | perhaps a file that includes itself |
| this name is too long: ... | a file's |

## About declarations {#messages-declarations}

| Message | Means |
|----------------------|----------------------|
| a declaration is missing | something that is none, outside of functions |
| a name is missing, a name is not wanted here: ... | |
| a type is missing | in a list of parameters |
| these words cannot be together | such as `short float`, or `static extern` |
| declared twice: ..., defined twice: ... | |
| declared before with another type: ..., this is something else already: ... | |
| not declared: ... | a name that nobody has declared, or misspelt |
| this is a type: ... | a `typedef` name where a value belongs |
| the size is not known: ..., the size of this field is not known: ..., the size of an element is not known | an array without a size, or a struct that was not described |
| an array of 0 elements, this array is too large | |
| a variable cannot be void: ..., a function cannot have this as its result | |
| a constant is needed | |
| too many values, this string is too long | |
| a bit field must be an int, a bit field with too many bits, or none | |
| this is an enum: ..., this is a struct: ... | the tag belongs to the other kind |
| a parameter's name is missing, this is not a parameter: ... | |
| the variables are too large | |
| the program is too large | too many names for the compiler's memory (section 20.1) |

## About expressions {#messages-expressions}

| Message | Means |
|----------------------|----------------------|
| missing: ')', missing: '{' and the like | this must stand here |
| an expression is missing | |
| this cannot be changed | what is left of `=`, or at `++`, is no variable |
| this is const, this points to something const | section 5.9 |
| this has no address, a register has no address | |
| this does not point to anything | `*` with something that is no pointer |
| the size of what this points to is not known | |
| this is not an array, this is not a function, this is not a struct | |
| a field's name is missing, no such field: ... | |
| a number is needed, an integer is needed, a number or a pointer is needed | |
| a number is needed, not a pointer; a pointer is needed; a pointer and a number | a cast is missing, or a `*` |
| a pointer to another type is needed, pointers to different types | |
| another type is needed | a struct |
| this type cannot be converted | |
| this has no value | a `void` function's |
| this size is not known | with `sizeof` |
| too few arguments, too many arguments, the arguments are too large | |

## About statements {#messages-statements}

| Message | Means |
|----------------------|----------------------|
| case without switch, default is not wanted here | |
| this case is there twice, too many cases | |
| break without a loop, continue without a loop | |
| while is missing | after `do` |
| a label is missing, this label is there twice: ..., this label is not there: ... | |
| this function has no result | `return` with a value in a `void` function |
| { is missing, the end of the file in a function | |

## From c2, c3 and c89 {#messages-link}

| Message | Means |
|----------------------|----------------------|
| c2: this function is too large: it must be divided | more than a page (section 18.3) |
| c2: this function is too long: it must be divided | too many instructions for the memory |
| c2: too many strings in one place | |
| c2: there is not enough memory | |
| c3: not defined: ... | a function or variable that no file and no library has |
| c3: defined twice: ... | in two files |
| c3: in one file a function, in another a variable: ... | |
| c3: the variables are too large, c3: the program is too large, c3: too many files | |
| c3: a function does not fit in a page beside those that are in every page | with `-p` |
| c3: this is not from c2: ..., c3: this library is of an older c3: ..., c2: this file is not from c1 | the files are not from the same disk, or no `.o` at all |
| c3: a file ends too early, c2: this file is not complete, cannot write, cannot open | often a full disk |
| c89: there is no CC/clib on /dd, /d0 or /d1 | section 1.3 |
| c89: cannot start crun | it is not among the commands, or there is no memory |
| c89: the command line for one part is too long | section 2.1 |

What a finished program says is in section 2.3.

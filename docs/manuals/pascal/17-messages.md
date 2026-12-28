# What the compiler says {#messages}

`p7: line 7: ` and one of these; the line is where the compiler was when it noticed, which can be the one after. It stops at the first mistake.

## Something else is expected {#msg-expected}

| Message | |
|-----------------------------|-----------------------------|
| "`;`" expected, "`end`" expected, ... | What the language wants here. With "`end`" there is often a `;` missing at the end of the line before; with "`begin`" a word that cannot begin a declaration. |
| identifier expected, type identifier expected | a name; the name of a type |
| constant expected, expression expected, variable expected, statement expected, digit expected | |
| integer expression expected, boolean expression expected, ordinal expression expected, ordinal type expected, set expected | something else than that is there |
| array expected, packed array expected, unpacked array expected, record expected, pointer expected, file expected, a text file expected | the variable is something else |
| unexpected end of file | an `end` or the last `.` is missing |

## Names, numbers, strings {#msg-names}

| Message | |
|-----------------------------|-----------------------------|
| identifier not declared: *name* | |
| identifier declared twice in this block | also a name of an enumeration |
| identifier used here before its declaration in this block | section 4.4 |
| identifier used in its own definition | `const c = c` |
| field declared twice, no such field | |
| character not allowed here | |
| integer too large | above 32767 |
| a number runs into what follows it | section 3.2 |
| string not closed on its line, a string has at least one character | |
| comment not closed | |
| overflow in a constant expression, division by zero, value out of range | seen already in the source |

## Types {#msg-types}

| Message | |
|-----------------------------|-----------------------------|
| types do not match | in an assignment, a comparison, an argument |
| operator not allowed on this type | |
| cannot be assigned to | a constant, a function, a file, the bound of a conformant array |
| index or base type too large | `array [integer]`, `set of integer` |
| set elements must lie in 0..255 | |
| lower bound greater than upper bound | |
| type too large | more than 32767 bytes |
| a file cannot be part of a file | |
| the tag constants must cover the tag type, once each | section 6.3 |
| case constant repeated | |

## Procedures {#msg-routines}

| Message | |
|-----------------------------|-----------------------------|
| wrong number of parameters | |
| a file is passed as a variable parameter only | |
| an element of a packed structure cannot be a variable parameter | section 6.2 |
| procedure or function not congruent with the parameter | other parameters, or one that is there already |
| not conformable with the conformant array schema, the arrays of one conformant array specification must have one type, a conformant array is passed whole only to a variable parameter | section 9.6 |
| a function returns a simple type or a pointer | |
| the function result is never assigned | |
| forward procedure has no body, parameter list repeated for a forward procedure | section 9.3 |
| program parameter not declared as a variable, program parameter repeated | in the heading |
| not supported by this target | something of the compiler's other versions |

## Statements {#msg-statements}

| Message | |
|-----------------------------|-----------------------------|
| label not declared, label declared but not defined, label defined twice, label must be 0 to 9999 | |
| goto into a statement that does not contain it | |
| control variable must be local to the block | the variable of a `for` |
| the control variable of a for statement is threatened | something could change it |
| file name must be a string | |

## Too much {#msg-limits}

The limits are in section 16.1.

| Message | |
|-----------------------------|-----------------------------|
| too many identifiers, too many characters in names and constants | all names that are known |
| identifier too long, string too long | |
| too many types, too many record fields, too many labels, too many real constants, too many case constants | |
| too many parameters in one list, too many parameters or units | the latter also with too many files in the heading |
| too many pointer types naming types not yet declared | 20 |
| blocks nested too deeply, with statements nested too deeply | |
| routine too large for the code generator | more than 500 groups of statements in one procedure |

After `p7` come `c2` or `c2n`, which make the code, and `c3`, which joins it with the library. They say something only if there is too much of it:

| Message | |
|-----------------------------|-----------------------------|
| c2: this function is too large: it must be divided: *name* | `main` is the program's own statements |
| c2n: *name* stays P-code | no error (section 15.3) |
| c3: the program is too large, the variables are too large | |
| c3: not defined: p7_*name* | an `external` procedure |

# Messages {#messages}

The numbers are those of `ERROR()`. They are dBASE's own where it has such an error; from 201 on they are only xBase's.

`File does not exist.` (1)
:   of a file, a program or a folder.

`File is already open.` (3)
:   in this area or another one.

`Record is out of range.` (5)
:   there is no record with this number.

`Too many files are open.` (6)
:   more than 7 indexes, or more than 14 files together.

`Unbalanced parenthesis.` (8)
:   a bracket is missing.

`Data type mismatch.` (9)
:   a text was wanted and a number is there, or the like.

`Syntax error.` (10)
:   something is missing, or not as it must be. The `?` stands over the place.

`Invalid function argument.` (11)
:   a value of the wrong type, or one that the function cannot take.

`Variable not found.` (12)
:   there is neither a field nor a variable with this name.

`Alias not found.` (13)
:   no open table has this name.

`Not a dBASE database.` (15)
:   the file is no table, or a damaged one.

`Unrecognized command verb.` (16)
:   the line begins with a word that is no command. Statements for programs, `IF`, are none at the prompt.

`Line is too long.` (18)
:   more than 510 characters.

`Index file does not match database.` (19)
:   the index was made for a table with other fields.

`Out of memory variable slots.` (22)
:   more than 256 variables.

`Index expression is too big.` (23)
:   a key of more than 100 characters, or an expression of more than 220.

`ALIAS name already in use.` (24)
:   another table has it.

`Database is not indexed.` (26)
:   `SEEK`, `FIND` and `REINDEX` need an index; so does a relation, unless its expression is a number.

`Not a numeric expression.` (27)
:   as it says.

`File cannot be created.` (29)
:   the name is not good or is taken (`RENAME`), there is a folder that is called so, or the disk is protected.

`Position is off the screen.` (30)
:   section 11.1.

`Invalid function name.` (31)
:   there is no such function.

`Unterminated string.` (35)
:   the closing quotation mark is missing.

`Unrecognized phrase/keyword in command.` (36)
:   a word that the command does not know, or one too many. Also: a command that needs a window, without one.

`Not a logical expression.` (37)
:   `IF`, `FOR` and the like want a condition.

`Numeric overflow (data was lost).` (39)
:   the number does not fit into the field, which keeps its value; or it is too large for anything.

`.DBT file cannot be opened.` (41)
:   the file with the memos is missing.

`Cannot CONTINUE: use LOCATE first.` (42)
:   as it says.

`Insufficient memory.` (43)
:   see section 19.2.

`Cyclic relation.` (44)
:   section 8.3.

`Not a character expression.` (45)
:   as it says.

`Field not found.` (48)
:   the table has no such field.

`No database is in USE.` (52)
:   the command needs an open table.

`Not a report or label file.` (54)
:   as it says.

`Not a memory variable file.` (55)
:   `RESTORE` wants a file that `SAVE` has made.

`File cannot be written.` (56)
:   most often the disk is full.

`Wrong number of arguments.` (94)
:   too many values for this function, or too few.

`Not suspended.` (101)
:   `RESUME` without a program that waits.

`Character string too long.` (102)
:   a text of more than 254 characters.

`DOs nested too deep.` (103)
:   more than 24. Perhaps a procedure calls itself forever.

`No such index is open.` (106)
:   `SET ORDER TO` a number that is too high.

`File is in use by another.` (108)
:   section 17.1.

`The table must be yours alone: USE it EXCLUSIVE.` (110)
:   section 17.1.

`File may not be changed.` (111)
:   the file has not the attributes for it.

`Index is damaged. REINDEX should be done.` (114)
:   as it says.

`Printer is not ready.` (125)
:   NitrOS-9 has no device of this name, or the file cannot be made.

`Record is not locked.` (130)
:   section 17.3.

`Record is too large.` (136)
:   more than 4,000 characters.

`Division by zero.` (201)
:   as it says.

`Expression is too complex.` (202)
:   more than 23 brackets or functions inside of each other.

`File cannot be read.` (204)
:   the disk has an error.

`Bad list of fields.` (207)
:   in `CREATE`, `SORT` or `FIELDS`: a type, a width or a name that is not good, or too many.

`Not an array, or it has no such element.` (208)
:   as it says.

`IF, DO, FOR and their ends do not match.` (209)
:   found when the program is read. The line is the one where it was noticed.

`Program is too large.` (210)
:   as it says.

`BREAK without BEGIN SEQUENCE.` (211)
:   as it says.

`Table is needed by a command that is not done.` (212)
:   a function that is called in a command has closed the table of this command.

`RETRY without an error.` (213)
:   as it says.

`*** INTERRUPTED ***` (214)
:   `BREAK` was pressed.

`A program's function is not allowed here.` (216)
:   in `INDEX`, `SET FILTER` and `SET RELATION`.

`Text is too long to be changed here.` (217)
:   more than 5,000 characters, or less if there is little memory.

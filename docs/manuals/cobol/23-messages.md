# Messages {#messages}

## Of the compiler {#msg-compiler}

*file*`:`*line*`:` and one of these, often with the word where it was noticed. After 12 of them the compiler stops. One mistake can be the reason for several messages, so begin with the first one.

Many say what they mean: ... `is missing`, ... `cannot be here`, ... `needs` .... These need a word more:

| Message | |
|-----------------------------|-----------------------------|
| a period is missing, or this clause is not known | a word that is no clause; or a new item begins, and the last one did not end |
| this is no statement, or it cannot be here | often an `END-IF` too many, or a period too early |
| this name is not known | it is not declared, or in another program without `GLOBAL`. A reserved word cannot be a name either |
| there is more than one of this name; say in which group (OF) | section 5.1 |
| there is more than one paragraph of this name; say in which section (OF) | |
| this cannot be here | the word belongs to another division or clause, or is a reserved one |
| this statement is not known yet, this section is not known yet | section 20.1 |
| this group has nothing in it, or a picture is missing | an item without `PIC` and with nothing below it |
| an item with a picture cannot have others in it | a level is too high, or `PIC` is too much |
| this is no picture | section 5.2 |
| this VALUE does not fit into its item, this VALUE is longer than its item | |
| this VALUE must be a literal in quotes | the item is a text |
| this VALUE needs an item with S | |
| a subscript is missing | the name is that of an element |
| this table has no such element, this part is not in the field | seen already in the source |
| a number with decimals cannot be moved to a text | section 6.1; move it to an edited item |
| a number with decimals cannot be compared with text | section 8.2 |
| these fields do not go together | `CORRESPONDING` would have to do such a move |
| this must be text, or USAGE DISPLAY | `COMP` numbers have no characters |
| only what is text, or digits, has parts | the same |
| both must have the same length | `REPLACING`, `CONVERTING` |
| two constants cannot be compared | |
| this expression is too deep | chapter 22 |
| this statement is too long | make two of it |
| this file has no FD, there is no SELECT for this file | the names in the two must be the same |
| this must be a record, not a file | `WRITE` and `REWRITE` name the record |
| there is no program of this name | nothing that was compiled with it has this `PROGRAM-ID` |
| there is no room for so much data | section 21.3 |
| a record is longer than RECORD says | |
| this line cannot be there on the page | a line of a report, see `RD` |
| there is not enough memory | the CoCo has no block of memory left; end other programs |
| cannot open what COPY names | section 3.6 |
| cobol: cannot open *file* | there is none |
| cobol: *file* is no table of xBase | `-fd` |

## Of the program {#msg-program}

These come while it runs, and end it. The status is not 0 then.

| Message | |
|-----------------------------|-----------------------------|
| file status *nn*: *file* | section 15.8 |
| crun: *name* line *n*: index out of range | a subscript, or a part of an item. The line is that of the source |
| CALL *name*: there is no such program | |
| CALL *name*: it runs already | a program cannot call itself |
| *name* is EXTERNAL and has not the same length in all programs | |
| INITIATE: this report has begun already | |
| GENERATE, TERMINATE: this report has not begun: INITIATE is missing | |
| SORT: the disk is full, there is no memory, the work file cannot be made, an error of the disk | |
| SORT: there is too much to sort: a work file has too many pieces | NitrOS-9 lets a file have 48 pieces on the disk. Sort less at a time, or by shorter keys |
| SORT: another SORT is not finished | a `SORT` in the procedure of another one |
| RELEASE: this is not the INPUT PROCEDURE of a SORT | also `RETURN` and `OUTPUT` |
| RELEASE: the record's length is wrong | |
| ACCEPT: there is not enough memory | for the form |
| out of memory | section 21.3 |

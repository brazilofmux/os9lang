# Limits {#limits}

| | at most |
|----------------------------------------|--------------------|
| a line, in free form | 399 characters |
| a name | 60 characters |
| a literal, a picture | 250 characters |
| a number | 18 digits |
| levels in levels | 49 |
| tables in tables | 7 |
| elements of a table | 32767 |
| all data of a program, as the compiler sees it | 60,000 bytes; section 21.3 |
| items of a file with all its programs | about 2,040 |
| paragraphs and sections | about 2,040 |
| values of a level 88 | 62, or as many ranges |
| tables with `DEPENDING` | 20 |
| keys of all tables | 60 |
| results of `ADD`, `COMPUTE` and so on, and what is added | 99 |
| items of `INITIALIZE`, `STRING`, `UNSTRING` | 60 |
| arguments of a function | 60 |
| paragraphs of `GO TO ... DEPENDING` | 60 |
| subjects of `EVALUATE` | 10 |
| `AFTER` in a `PERFORM` | 6 |
| numbers that wait in an expression, as in `1 - (1 - (1 - ...` | 14 |
| programs in a file | 60 |
| programs in programs | 8 |
| arguments of a `CALL` | 39 |
| `EXTERNAL` items, `GLOBAL` items | 40, 60 |
| files | 15, 13 of them open |
| keys of an indexed file | 7 |
| an indexed or relative file | 128 fields, 4,000 characters with the mark for deleted records |
| a key | 100 characters |
| a table, its index, a work file of `SORT` | about 15 megabytes, if others grow at the same time |
| another file | about 390K, if others grow at the same time |
| keys of a `SORT` | 30, 700 characters together |
| reports | 12 |
| a line of a report | 256 characters |
| a field of a screen that is filled in | 80 characters |
| groups in groups of a screen | 12 |

The compiler says so if one is not enough. If the data has no room when the program is started, only the shell says it: `ERROR #207`.

```{.cobol .run .differs}
01 A PIC 9(19).
01 B PIC X(40000).
01 C PIC X(30000).
PROCEDURE DIVISION.
    STOP RUN.
```

```{.output}
prog.cob:1: a number can have 18 digits: 9(19)
prog.cob:4: there is no room for so much data
```

# SET {#set}

`SET` changes how other commands work, until it is changed again. In this chapter are those that belong to no other one; the table at the end has all of them.

## ON and OFF {#set-onoff}

`SET` *what* `ON` / `OFF` / `(` *condition* `)`
:   the condition is an extension that Clipper has, too: `SET DELETED (choice = 1)`.

```{.xbase .run as="clipper"}
hide = .t.
use members
delete record 1
set deleted (hide)
count to n
? n
```

```{.output}
         4
```

## What commands tell {#talk}

`SET TALK ON`
:   commands at the prompt tell what they did: `5 records copied`, the value of an assignment. In a program they are always silent.

`SET HEADING OFF`
:   no headings for `LIST` and `DISPLAY`.

`SET SAFETY OFF`
:   a command at the prompt does not ask before it writes over a file, and `ZAP` does not ask either.

```{.xbase .run .prompt}
x = 5
use members
copy to some for paid
set talk off
x = 6
copy to others
? x
```

```{.output}
         5
      2 records copied
         6
```

## Comparing and rounding {#exact}

`SET EXACT ON`
:   two texts are only equal if both are, blanks at the end not counted (section 3.1). `==` is always exact.

`SET DECIMALS TO` *number*
:   so many decimals for what a division, `SQRT()`, `EXP()` and `LOG()` give: 0 to 15, at the start 2. It changes only how the number is shown.

`SET FIXED ON`
:   all numbers are shown with so many decimals.

## Dates {#set-date}

`SET DATE` [ `TO` ] *form*
:   how dates are written and read:

| Form | |
|----------|-----------|
| `AMERICAN` | 12/26/86 |
| `ANSI` | 86.12.26 |
| `BRITISH`, `FRENCH` | 26/12/86 |
| `GERMAN` | 26.12.86 |
| `ITALIAN` | 26-12-86 |

`SET CENTURY ON`
:   four digits for the year.

`SET EPOCH TO` *year*
:   what a year of two digits means: with 1950, 50 is 1950 and 49 is 2049. At the start it is 1900.

```{.xbase .run as="clipper"}
set date german
set century on
? ctod("26.12.86")
set epoch to 1950
? ctod("26.12.49"), ctod("26.12.50"), ctod("1.2.2026")
```

```{.output}
26.12.1986
26.12.2049 26.12.1950 01.02.2026
```

## All of them {#all-set}

| `SET` | at the start | section |
|----------------------------|---------|-------|
| `ALTERNATE TO`, `ALTERNATE` | `OFF` | 14.2 |
| `BELL` | `ON` | 11.7 |
| `CENTURY` | `OFF` | 16.4 |
| `COLOR TO` | the window's | 11.7 |
| `CONFIRM` | `OFF` | 11.7 |
| `CONSOLE` | `ON` | 14.2 |
| `CURSOR` | `ON` | 11.7 |
| `DATE` | `AMERICAN` | 16.4 |
| `DECIMALS TO` | 2 | 16.3 |
| `DEFAULT TO` | | 1.5 |
| `DELETED` | `OFF` | 6.6 |
| `DELIMITERS TO`, `DELIMITERS` | `":"`, `OFF` | 11.7 |
| `DEVICE TO` | `SCREEN` | 14.1 |
| `EPOCH TO` | 1900 | 16.4 |
| `ESCAPE` | `ON` | 9.8 |
| `EXACT` | `OFF` | 16.3 |
| `EXCLUSIVE` | `ON` | 17.1 |
| `FILTER TO` | | 6.6 |
| `FIXED` | `OFF` | 16.3 |
| `FORMAT TO` | | 11.6 |
| `HEADING` | `ON` | 16.2 |
| `INDEX TO`, `ORDER TO` | | 8.1 |
| `INTENSITY` | `ON` | 11.7 |
| `MARGIN TO` | 0 | 14.1 |
| `MEMOWIDTH TO` | 50 | 13.2 |
| `MENU` | `ON` | 12 |
| `MESSAGE TO` | 0 | 11.5 |
| `PRINT`, `PRINTER TO` | `OFF`, `/p` | 14.1 |
| `PROCEDURE TO` | | 9.4 |
| `RELATION TO` | | 8.3 |
| `SAFETY` | `ON` | 16.2 |
| `SCOREBOARD` | `ON` | 11.7 |
| `SOFTSEEK` | `OFF` | 8.2 |
| `STATUS` | `OFF` | 11.7 |
| `TALK` | `ON` | 16.2 |
| `UNIQUE` | `OFF` | 8.1 |
| `WRAP` | `OFF` | 11.5 |

`SET ECHO`, `SET HELP`, `SET STEP`
:   are taken and do nothing.

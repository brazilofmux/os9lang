# Reports and labels {#reports}

A report is a list with a title, headings, groups and sums. How it looks is in a file, `.frm`, that is made once with a form on the screen. Labels, `.lbl`, are the same for stickers and envelopes. Both files are those of dBASE III PLUS.

## Making a report {#create-report}

`CREATE REPORT` *file* / `MODIFY REPORT` *file*
:   shows the form for it. The table must be open, as the expressions are tried. If the file is there it is changed.

The first page is for all of it, then there is one for each column. `SHIFT` and the arrows up and down turn the pages; after the last column comes a new one. `CTRL-W` writes the file, `BREAK` leaves it as it was.

| First page | |
|---------------|-----------------------------|
| Title | up to four lines, in the middle of each page |
| Page width, Lines per page | 80 and 58 |
| Left margin, Right margin | 8 and 0 |
| Double spaced | an empty line behind each record |
| Totals only | the records themselves are not shown |
| Plain pages | no page numbers and no date, the title only once |
| New page before, New page after | for the printer |
| Groups by, heading | an expression: when its value changes, a new group begins, and the old one gets its sums |
| New page after a group | |
| Subgroups by, heading | the same inside of a group |

| Column | |
|---------------|-----------------------------|
| Contents | an expression, most often a field |
| Header | up to four lines |
| Width | in characters; what is longer goes on in the next line |
| Decimals | for a number |
| Total | shall it be added up? Only for numbers |

When the contents are filled in, width, decimals and total get what suits them. `CTRL-O` puts a new column in front of this one, `CTRL-U` takes this one out. At the bottom one sees how the headings and columns will look. A report has at most 24 columns.

```{.xbase .run .screen keys="Members<enter>by city<pgdn>name<enter>Name<pgdn>dues<enter>Dues<pgdn><save>"}
use members
create report dues
clear
report form dues noeject plain
```

```{.output}

                                        Members
                                        by city

        Name       Dues


        Ada       25.00
        Grace     25.00
        Konrad    12.50
        Charles   40.00
        Hedy      12.50
       *** Total ***
                 115.00
```

## Printing it {#report-form}

`REPORT FORM` *file* [ *scope* ] [ `FOR` ... ] [ `WHILE` ... ] [ `HEADING` *text* ] [ `PLAIN` ] [ `SUMMARY` ] [ `NOEJECT` ] [ `TO PRINT` ] [ `TO FILE` *file* ]
:   writes the report.

`HEADING` puts a text next to the page number, `;` in it begins another line. `PLAIN` leaves out the number and the date, and shows the title only on the first page. `SUMMARY` is the same as `Totals only` in the form. `NOEJECT` leaves out the new page before the first one.

With groups the table must be in their order, by an index or sorted.

## Labels {#labels}

`CREATE LABEL` *file* / `MODIFY LABEL` *file*
:   shows the form: how many lines a label has, 1 to 16, how wide it is, 1 to 120, the left margin, what is between two of them, how many stand side by side, 1 to 15; and an expression for each line. Several with commas between them are written with a blank between them.

`LABEL FORM` *file* [ *scope* ] [ `FOR` ... ] [ `WHILE` ... ] [ `SAMPLE` ] [ `TO PRINT` ] [ `TO FILE` *file* ]
:   writes a label for each record. Lines without anything in them close up. `SAMPLE` first writes labels of stars, to see how the paper lies, and asks if there shall be more.

```{.xbase .run .screen keys="3<enter>20<enter>0<enter>1<enter>2<enter>2<enter>trim(name)<enter>city<enter>'Dues:',dues<save>"}
use members
create label tags
clear
label form tags for dues < 30
```

```{.output}

Ada                   Grace
London                New York
Dues:  25.00          Dues:  25.00

Konrad                Hedy
Berlin                Vienna
Dues:  12.50          Dues:  12.50
```

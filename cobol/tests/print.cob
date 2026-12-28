*> Printing: ADVANCING before and after, pages, over a line; LINAGE with its counter and END-OF-PAGE. The files are read again as single
*> characters: $ is a line's end, # a new page, < one character back
identification division.
program-id. print.
environment division.
configuration section.
special-names. c01 is new-page.
input-output section.
file-control.
    select prt assign to printer "print.txt".
    select pages assign to "pages.txt".
    select raw assign to raw-name.
data division.
file section.
fd  prt. 01 p-line pic x(20). 01 p-short pic x(4).
fd  pages linage is body-lines lines with footing at 5 lines at top 1 bottom 2.
01  page-line pic x(20).
fd  raw. 01 c pic x.
working-storage section.
01  raw-name pic x(12).
01  body-lines pic 99 value 6.
01  n pic 9 value 2.
01  i pic 99.
01  lc pic zz9.
01  ending pic x.
01  buffer.
    05 b pic x occurs 60.
01  k pic 99 comp.
procedure division.
main.
    open output prt.
    write p-line from "first".
    write p-line from "second".
    write p-line from "third" after advancing 2 lines.
    write p-line from "  over third" after advancing 0 lines.
    write p-line from "before" before advancing 1 line.
    write p-line from "next" before n.
    write p-line from "with a number" after advancing n lines.
    write p-line from "page 2" after advancing page.
    write p-line from "______" before advancing new-page.
    write p-short from "end" after advancing 1 line.
    write p-line from spaces.
    write p-line from spaces before 3 lines.
    close prt.
    move "print.txt" to raw-name. perform show.
    open output pages.
    move linage-counter to lc display "at the beginning" lc.
    perform varying i from 1 by 1 until i > 8
        move i to page-line
        write page-line after advancing 1 line
            at end-of-page move linage-counter to lc display i " end of page" lc
            not at end-of-page move linage-counter to lc display i lc
        end-write
    end-perform.
    move 5 to body-lines.
    write page-line from "page" after advancing page.
    write page-line from "before" before advancing 2 lines
        eop display "eop" not eop display "no eop".
    write page-line from "plain".
    move linage-counter of pages to lc display lc.
    close pages.
    move "pages.txt" to raw-name. perform show.
    stop run.
show.
    open input raw. move "n" to ending. move 0 to k. move spaces to buffer.
    perform until ending = "y"
        read raw at end move "y" to ending
        not at end
            add 1 to k
            evaluate c
                when x"0d" move "$" to b(k) perform line-out
                when x"0c" move "#" to b(k)
                when x"08" move "<" to b(k)
                when other move c to b(k)
            end-evaluate
        end-read
    end-perform.
    if k > 0 perform line-out.
    close raw.
line-out.
    display buffer. move 0 to k. move spaces to buffer.

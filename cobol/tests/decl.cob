*> DECLARATIVES: which section comes for which file, and what a statement that has a phrase of its own does
identification division.
program-id. decl.
environment division.
input-output section.
file-control.
    select a assign to "nosuch1".
    select b assign to "nosuch2" file status is st.
    select c assign to "decl.dat".
    select optional d assign to "nosuch3".
data division.
file section.
fd a. 01 a-rec pic x.
fd b. 01 b-rec pic x.
fd c. 01 c-rec pic x(4).
fd d. 01 d-rec pic x.
working-storage section.
01 st pic xx value "--".
01 n pic 99 value 0.
procedure division.
declaratives.
of-b section.
    use after standard exception procedure on b.
b1.
    display "  b's own: " st.
    perform b3.
    go to b4.
b2.
    display "  not here".
b3.
    add 1 to n.
b4.
    exit.
of-input section.
    use after error procedure on input.
i1. display "  an input file".
of-output section.
    use after error procedure on output.
o1. display "  an output file".
end declaratives.
main section.
begin.
    display "a". open input a.
    display "b". open input b. open extend b. read b.
    display "c". open output c. write c-rec from "one". read c. write c-rec from "two". close c.
    open input c. perform 2 times read c at end display "end?" not at end display c-rec end-read end-perform.
    read c at end display "its own phrase" end-read.
    read c.
    close c.
    display "d". open input d. read d. close d.
    display n.
    stop run.

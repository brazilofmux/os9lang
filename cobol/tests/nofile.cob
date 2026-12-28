*> Nobody looks at the error: the program ends, and the line that was printed last has its end
identification division.
program-id. nofile.
environment division.
input-output section.
file-control.
    select a assign to "nosuch4".
data division.
file section.
fd a. 01 r pic x.
procedure division.
    display "before".
    open input a.
    display "after".

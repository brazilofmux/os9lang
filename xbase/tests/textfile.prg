* what goes elsewhere than on the screen; SDF and DELIMITED
set printer to p.txt
set alternate to a
set alternate on
? "both"
?? " of them"
set alternate off
? "screen only"
set alternate on
set console off
? "file only"
set console on
close alternate
type a.txt
create t (name c 10, qty n 5, price n 8 2, d d, l l)
append blank
replace name with "bolt", qty with 12, price with 1.5, d with ctod("01/02/90"), l with .t.
append blank
replace name with 'he "x"'
append blank
replace name with " a,b", qty with -3, price with -.25
list
copy to s type sdf
copy to d delimited
copy to e delimited with ' for qty > 0
copy to b delimited with blank fields name, qty
type s.txt
type d.txt
type e.txt
type b.txt
append from s sdf
append from d delimited for qty <> 0
append from b delimited with blank
append from e delimited with '
list off
set margin to 4
list name, qty to print for recno() < 3
set print on
? "on paper", prow(), pcol()
set print off
set device to print
@ 9, 5 say "nine"
@ 9, 20 say 12.5 picture "999.99"
@ 2, 0 say "next page"
set device to screen
eject
? prow(), pcol()
set printer to
type p.txt

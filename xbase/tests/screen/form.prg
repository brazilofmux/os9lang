* CREATE's form, SET FORMAT with two pages, prompts, VALID, WHEN, INSERT
set talk off
create people
? reccount(), fcount(), field(1), field(2), field(3)
nm = "bob  "
ct = "    "
set format to two
read
set format to
clear
? nm, ct, readkey()
@ 5,5 prompt "Apples" message "red ones"
@ 6,5 prompt "Pears" message "green ones"
@ 7,5 prompt "Quit" message "leave"
set message to 20
menu to c
? c
store 5 to a
@ 10,1 say "A" get a valid a > 6
@ 11,1 say "B" get ct when a = 9
@ 12,1 to 15,20 double
@ 13,3 say -12.5 picture "@( 999.99"
read
? a
append blank
replace name with "one"
insert blank before
replace name with "zero"
insert blank
replace name with "half"
list
wait

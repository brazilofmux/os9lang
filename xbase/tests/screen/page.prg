* BROWSE: which record PGDN goes on from; Y stays Y; after READ the cursor is on the last line but one
set talk off
set safety off
create pg (a c 3, ok l)
append blank
replace a with "r1", ok with .t.
append blank
replace a with "r2"
append blank
replace a with "r3"
append blank
replace a with "r4"
append blank
replace a with "r5"
browse
go 1
@ 3,5 get ok
read
? "end"

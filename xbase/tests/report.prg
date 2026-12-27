* REPORT FORM and LABEL FORM
use s
report form r1 plain
report form r1 plain noeject heading "not shown" for qty > 3
report form r2 to file a
report form r3 summary heading "two;lines" to file b
report form r3 for qty > 1000 to file c
report form r3 plain to file d
? eof()
label form l1
label form l1 for qty > 3 to file e
create lines (l c 79)
append from a sdf
append from b sdf
append from c sdf
append from d sdf
append from e sdf
list off trim(l) + "|" for at(dtoc(date()), l) = 0
on error ? message()
report form l1
label form nosuch
use s
label form l1 what

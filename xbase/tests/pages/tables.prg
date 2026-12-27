* what one does with tables
set safety off
create temp1 (name C(20), city C(20), amount N(8,2), born D, ok L)
append blank
replace name with "Ada", city with "Rome", amount with 7.25, ok with .F.
append blank
replace name with "Bob", city with "Paris", amount with 14.5, ok with .T.
append blank
replace name with "Cy", city with "Oslo", amount with 21.75, ok with .F.
append blank
replace name with "Dee", city with "Rome", amount with 29.0, ok with .T.
append blank
replace name with "Eve", city with "Oslo", amount with 36.25, ok with .F.
copy to temp2
append from temp2
replace all amount with recno() * 7.25
copy to temp2
append from temp2
replace all amount with recno() * 7.25
copy to temp2
append from temp2
replace all amount with recno() * 7.25
copy to temp2
append from temp2
replace all amount with recno() * 7.25
count for amount > 300 to n
? n
count for city = "Oslo" .and. .not. ok to n
sum amount to s for ok
average amount to s
? s
locate for name = "Eve"
continue
? recno(), name
list name, amount for amount > 500
go top
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
go top
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
go top
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
skip
? trim(name) + ", " + trim(city), amount * 1.19, recno()
go top
? trim(name) + ", " + trim(city), amount * 1.19, recno()
replace all amount with amount * 1.02, city with upper(city) for ok
delete for amount < 50
copy to temp2 for .not. deleted()
pack
append from temp2
count for amount > 100
use temp2
zap
close databases

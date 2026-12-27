* tables: the record pointer after each command, scopes, and what is in the files
use staff
? "empty", recno(), lastrec(), eof(), bof(), "["+name+"]", age, pay, born, ok, reccount(), recsize(), fcount(), select(), alias(), field(1), field(9)
append blank
replace name with "Ada", age with 36, pay with 1234.5, born with ctod("12/10/1815"), ok with .t.
append blank
replace name with "Bob the builder", age with 7.6, pay with -5
append blank
replace name with "Cy", age with 50, pay with 99999.99
append blank
replace name with "Dee", age with 12, pay with 0.125
append blank
replace name with "Eve", age with 41
? "after", recno(), eof(), bof()
go top
? name, age, pay, born, ok, "|"
skip
? name, age, pay, born, ok, "|"
delete
? deleted(), recno()
skip -1
? recno(), bof()
skip -1
? recno(), bof()
skip
? recno(), bof()
go bottom
skip
? recno(), eof(), "["+name+"]", age, born
skip
? recno(), eof()
skip -1
? recno(), eof()
go 3
count to n
? n, recno(), eof()
go 3
count next 2 to n
? n, recno()
go 3
count while age > 20 to n
? n, recno()
go 3
count rest to n
? n, recno(), eof()
go 3
count for age > 20 to n
? n, recno(), eof()
go 3
count for age > 20 while pay > 1 to n
? n, recno(), eof()
sum age, pay to a, b
? a, b, recno()
average age, pay to a, b
? a, b
sum pay to a for age > 1000
? a
average pay to a for age > 1000
? a
locate for age < 20
? found(), recno()
continue
? found(), recno()
continue
? found(), recno(), eof()
continue
? found(), recno(), eof()
go 2
locate next 2 for age > 100
? found(), recno()
go 2
locate for age=50 while age < 100
? found(), recno()
set deleted on
go top
skip
? recno()
count to n
? n
go 2
? recno(), name
set deleted off
replace all pay with pay * 2 for age > 10 .and. pay < 9999
? recno(), eof()
go 3
replace next 2 age with age + 1
? recno()
delete record 5
? recno()
recall all
go 4
delete
copy to c1
go 1
copy next 3 to c2 fields name, pay
? recno()
copy to c3 for age > 10
go 2
copy structure to c4
copy structure extended to c5
? recno(), pay*2, pay+age, -pay, str(pay), str(age)
use c1
? lastrec()
go 4
? deleted()
append from c2
? lastrec(), recno()
go 6
? name, age, pay
set deleted on
append from staff
? lastrec()
use c4
? lastrec()
use c5
? lastrec(), field_name, field_type, field_len, field_dec
use staff
pack
? lastrec(), recno()
use c3
zap
? lastrec(), recno(), eof()

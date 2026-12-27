set safety off
? "update"
use emp alias cty
index on city to i1
total on city to t1 fields pay
select 3
use t1
index on city to t1x
? fcount()
select cty
update on city from t1 replace pay with t1->pay + 1
go top
do while .not. eof()
? recno(), city, pay
skip
enddo
update on city from t1 replace pay with t1->pay + 2 random
go top
do while .not. eof()
? recno(), city, pay
skip
enddo
? "find"
find Rome
? recno(), found()
find Ro
? recno(), found()
x = "Oslo"
find &x
? recno(), found()
index on city + str(pay, 8, 2) to i4
set unique on
index on str(pay, 8, 2) to i3 
set unique off
set index to i4, i3
? indexkey(1), indexkey(2) + "|", indexkey(3) + "|", indexkey(0), indexord()
set order to 2
? indexkey(0)
go 3
? recno()
seek str(300, 8, 2)
? recno(), found()
skip
? recno(), eof()
? eof()
skip
? recno(), eof()
skip -1
? recno()
set filter to city = "Rome"
go top
? recno()
go bottom
? recno()
skip
? recno(), eof()
skip -1
? recno()
go top
skip -1
? recno(), bof(), eof()
set filter to city = "Nowhere"
go top
? recno(), eof(), bof()
close databases

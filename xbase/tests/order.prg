* INDEX, SEEK, SET FILTER, UNIQUE
set safety off
use emp
? "1 dups"
index on city to i1
? recno(), indexord(), indexkey(1), indexkey(0)
do show
? "2 replace key among dups, rec 2 to Oslo"
go 2
replace city with "Oslo"
do show
go 7
replace city with "Oslo"
do show
? "3 seek"
seek "Oslo"
? recno(), found(), eof()
seek "Os"
? recno(), found(), eof()
set exact on
seek "Os"
? "exact", recno(), found(), eof()
set exact off
seek "Nix"
? recno(), found(), eof(), bof()
set softseek on
seek "Nix"
? "soft", recno(), found(), eof()
seek "Zz"
? "soft", recno(), found(), eof()
set softseek off
seek ""
? "empty", recno(), found(), eof()
seek "Osloxxxxxxxxxxxxxxx"
? "long", recno(), found(), eof()
? "4 deleted, filter"
go 1
delete
set deleted on
seek "Oslo"
? recno(), found()
do show
set filter to pay > 200
? recno()
do show
seek "Oslo"
? recno(), found()
seek "Rome"
? recno(), found(), eof()
set filter to
set deleted off
? "5 orders"
index on pay to i2
? recno(), indexord()
go 4
set index to i1, i2
? recno(), indexord()
go 4
set order to 2
? recno(), indexord()
do show
set order to 0
? recno(), indexord()
do show
go 5
skip -1
? recno()
set order to 1
go 3
skip
? recno()
? "6 append"
append blank
? recno()
skip -1
? recno(), bof()
go bottom
? recno()
append blank
replace city with "Lima", pay with 5
? recno()
skip
? recno()
do show
? "7 unique"
set unique on
index on city to i3
set unique off
do show
go 7
? recno()
skip
? recno(), eof()
go 7
skip -1
? recno(), bof()
append blank
replace city with "Rome"
? recno()
do show
go 3
replace city with "Zero"
do show
seek "Rome"
? recno(), found()
? "8 desc"
index on -pay to i4
do show
index on dtos(born) + city to i5
do show
close databases
return
procedure show
private r
r = recno()
go top
do while .not. eof()
?? recno(), left(city, 4)
skip
enddo
?
go bottom
? "bottom", recno()
go r
return

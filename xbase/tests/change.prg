set safety off
use emp
index on pay to i2
index on city to i1
set index to i1, i2
? "9 replace all key"
replace all city with "A" + city
do show
go top
do while .not. eof()
replace city with substr(city, 2)
skip
enddo
do show
go top
replace city with "Zzz"
skip
? recno(), eof()
set order to 2
go top
replace pay with pay + 150
skip
? recno()
pack
? recno()
do show
zap
? recno(), eof(), bof()
do show
append blank
? recno()
seek 0
? found(), recno()
close databases
? "end"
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
if r <= lastrec()
go r
endif
return

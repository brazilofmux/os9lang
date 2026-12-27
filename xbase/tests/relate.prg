set safety off
use emp
index on pay to i2
set index to
? recno(), indexord()
copy to c1
sort to s1 on city, pay /d
use s1
list1()
use emp
sort to s2 on born /d, city for pay > 0
use s2
list1()
use emp
sort on city /d to s3 next 4
use s3
list1()
use emp
index on city to i1
total on city to t1 fields pay
use t1
list1()
use emp
set index to i1
total on city to t2 fields pay for pay > 0
use t2
list1()
? "relation"
create cty from ctx
use cty
append blank
replace city with "Oslo", pop with 7
append blank
replace city with "Rome", pop with 9
append blank
replace city with "Zero", pop with 1
index on city to c1x
select 2
use emp
set relation to city into cty
go top
do while .not. eof()
? recno(), city, cty->pop, cty->city + "|"
skip
enddo
? cty->pop
select cty
? recno(), eof(), found()
select emp
go 2
? cty->pop
replace city with "Zero"
? cty->pop
skip 0
? cty->pop
go recno()
? cty->pop
select cty
go 1
select emp
? cty->pop
set filter to cty->pop > 7
go top
do while .not. eof()
? recno(), city, cty->pop
skip
enddo
set filter to
select cty
set order to 0
select emp
set relation to recno() into cty
go 2
? cty->city
go 5
? cty->city + "|"
set relation to
go 1
? cty->city + "|"
? "join"
select 2
use emp
select cty
set order to 0
go top
join with emp to j1 for city = emp->city fields city, pop, emp->pay
select 3
use j1
do while .not. eof()
? city, pop, pay
skip
enddo
close databases
return
function list1
do while .not. eof()
? recno(), city, pay, born, deleted()
skip
enddo
? "--"
return 0

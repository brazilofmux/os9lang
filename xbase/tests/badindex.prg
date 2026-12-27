* errors with indexes, and what cannot be compared with Harbour
set safety off
on error ? "error", error(), message()
seek "x"
index on city to i1
use emp
seek "Rome"
index on city to i1
seek 5
set order to 2
set index to nofile
? indexord(), recno()
set index to i1
? ndx(1), ndx(2) + "|", indexkey(1), dbf()
create other (name c 4, city c 10)
use emp index i1 alias people
? alias(), indexord(), recno(), dbfilter() + "|"
set filter to pay > 100 .and. .not. deleted()
? dbfilter()
list city, pay
set filter to
index on trim(city) to i2
? indexkey(0)
go 6
replace city with "Bonneville"
seek "Bonn"
? recno(), found()
index on trim(city) + "x" to i2
seek "Bonnevillex"
? recno(), found()
index on own(city) to i3
index on nofield to i3
? file("i3.ndx")
index on space(120) to i3
? file("i3.ndx")
use other index i1
? alias(), indexord()
use emp index i1
select 2
use other index i1
use other
index on city to i4
append blank
replace name with "x", city with "Rome"
select 1
set relation to city into other
? dbrelation(1), dbrselect(1)
select 2
set relation to city into emp
select 1
go top
list city, other->name
display status
select 2
use
select 1
? dbrelation(1) + "|", dbrselect(1)
? other->name
delete file i1.ndx
* an index that was not open while the table changed
set index to
replace all city with "New" for pay > 200
set index to i1
seek "New"
? found()
reindex
seek "New"
? found(), recno()
set deleted on
delete
seek "New"
? found(), recno()
total on city to t9
use t9
list
close indexes
close databases
return
function own
parameters x
return x

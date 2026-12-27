* two processes and one table: this one starts another with RUN while it has locks. (512K are not enough for two)
set talk off
set safety off
create stock (item C 8, qty N 6, note M)
append blank
replace item with "bolt", qty with 10
append blank
replace item with "nut", qty with 20, note with "small"
append blank
replace item with "washer", qty with 30
index on item to sitem
use stock
? "it is ours alone"
run crun xbase share2 1
set exclusive off
use stock index sitem
? "shared:", neterr(), reccount()
on error ? "   error", error(), message()
replace qty with 1
delete
pack
zap
reindex
insert blank
on error
? "after errors", qty, deleted()
go 1
? "lock 1", rlock()
replace qty with 11
run crun xbase share2 2
? "the other one added", reccount()
seek "gear"
? found(), recno(), qty, trim(memoline(note, 40, 1))
go 2
? "2 says", qty, trim(memoline(note, 40, 1))
? "all of it", flock()
run crun xbase share2 3
replace all qty with qty + 100
unlock
list off item, qty
? "without the lock"
run crun xbase share2 4
go 2
? "deleted by the other", deleted(), recno()
display status
go bottom
? "at the end", recno(), item
append blank
? "new", neterr(), recno(), rlock()
replace item with "ours"
go top
do while .not. eof()
? recno(), item, qty
skip
enddo
use stock exclusive
? "alone again", neterr()
pack
? reccount()
use
erase stock.dbf
? file("stock.lck"), file("stock.dbt")

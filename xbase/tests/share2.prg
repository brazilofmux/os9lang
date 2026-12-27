parameters what
set talk off
? "  -- the other one:", what
if what = "1"
set exclusive off
use stock
? "  neterr", neterr(), "[" + alias() + "]"
return
endif
use stock exclusive
? "  not exclusive", neterr()
set exclusive off
use stock index sitem
? "  shared", neterr()
do case
case what = "2"
go 1
? "  it sees", qty, "lock 1", rlock(), "lock all", flock()
go 2
? "  lock 2", rlock()
replace qty with 21, note with "changed by the other"
append blank
? "  new", neterr(), recno()
replace item with "gear", qty with 5, note with "a memo of the other"
case what = "3"
append blank
? "  append", neterr(), eof(), recno()
? "  lock 3", rlock()
go 3
? "  lock 3", rlock()
? "  but it can be read:", item, qty
on error ? "   error", error(), message()
replace all qty with 0
case what = "4"
locate for item = "nut"
? "  lock", rlock()
delete
endcase

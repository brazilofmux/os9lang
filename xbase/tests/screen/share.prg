* a shared table in EDIT and BROWSE, while others change it: the function in WHEN starts one
set talk off
set safety off
public what, times
create st (item C 8, qty N 6)
for i = 1 to 3
append blank
replace item with "item" + str(i, 1), qty with i * 10
next
use
set exclusive off
use st
what = "none"
edit
? recno(), item, qty
* another changes the record that is on the screen
what = "change"
set format to share
go 1
edit
? recno(), item, qty
* another keeps it locked
what = "lock"
go 2
edit
set format to
? recno(), item, qty
set alternate to free
set alternate to
do while file("locked.txt")
enddo
go 3
browse
go top
do while .not. eof()
? recno(), item, qty, deleted(), rlock()
unlock
skip
enddo
use
function other
if what <> "none"
if what = "lock"
run crun xbase sharex lock &
do while .not. file("locked.txt")
enddo
else
run crun xbase sharex change
endif
what = "none"
endif
return .t.

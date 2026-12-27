* the other user of share.prg
parameters what
set talk off
set exclusive off
use st
if what = "change"
go 1
if rlock()
replace qty with 77
endif
else
go 2
if rlock()
set alternate to locked
set alternate to
do while .not. file("free.txt")
enddo
endif
use
erase locked.txt
endif

* One counter for all: start this in two windows at the same time (needs more
* than 512K). Each adds 1 a hundred times, and no step is lost
set talk off
set exclusive off
if .not. file("counter.dbf")
  create counter (n N 8)
  append blank
endif
use counter shared
do while neterr()
  use counter shared
enddo
begun = n
for i = 1 to 100
  do while .not. rlock()
  enddo
  replace n with n + 1
  unlock
  @ 5, 10 say "I added" + str(i, 4) + ", the counter says" + str(n, 8)
next
?
? "It went from", begun, "to", n
? "More than 100? Then somebody else was here, too:", n - begun > 100
use

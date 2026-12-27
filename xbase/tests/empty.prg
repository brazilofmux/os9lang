* a table without records: both ends, whatever one does
set safety off
create ee (a c 3, ok l)
? recno(), eof(), bof()
skip -3
? recno(), eof(), bof()
skip
? recno(), eof(), bof()
go top
? recno(), eof(), bof()
go bottom
? recno(), eof(), bof()
index on a to ee
skip -1
? recno(), eof(), bof()
* what is blank stays blank in a copy
append blank
append blank
replace ok with .t.
copy to ef
sort on a to eg
use ef
list
use eg
list

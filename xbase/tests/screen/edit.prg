* EDIT, APPEND, BROWSE of a table with an index
set talk off
create stock (item c 8, qty n 4, price n 7 2, since d, used l)
index on item to stock
append
edit 1
browse
@ 18,0
? readkey(), recno(), reccount()
list
wait

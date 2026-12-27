* CREATE and MODIFY REPORT and LABEL
set talk off
set safety off
create goods (name c 10, city c 8, qty n 5, price n 8 2)
append blank
replace name with "bolt", city with "Oslo", qty with 12, price with 1.5
append blank
replace name with "nut", city with "Rome", qty with 7, price with .25
go top
create report rr
report form rr plain
wait
modify report rr
report form rr plain
wait
create label ll
label form ll
wait
use
erase goods.dbf
erase rr.frm
erase ll.lbl

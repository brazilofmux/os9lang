* dates, and SET CENTURY, DATE, EPOCH
d := ctod("02/28/24")
? "dat", d, d+1, d+2, d-1, 1+d, dtoc(d), dtos(d), day(d), month(d), year(d), dow(d), cdow(d), cmonth(d)
? "bla", "["+dtoc(ctod(""))+"]", "["+dtos(ctod(""))+"]", day(ctod("")), month(ctod("")), year(ctod("")), dow(ctod("")), "["+cdow(ctod(""))+"]", "["+cmonth(ctod(""))+"]", ctod("")
? "bad", "["+dtoc(ctod("13/01/24"))+"]", "["+dtoc(ctod("02/30/24"))+"]", "["+dtoc(ctod("2/3/24"))+"]", "["+dtoc(ctod("02-03-24"))+"]", "["+dtoc(ctod("abc"))+"]", "["+dtoc(ctod(" 2/ 3/24"))+"]", "["+dtoc(ctod("02/03"))+"]"
? "cmp", d > ctod(""), d = d, d < d+1, ctod("01/01/24")-ctod("12/31/23")
set century on
? "cen", d, ctod("02/28/2024"), ctod("02/28/1899"), ctod("01/01/0100"), ctod("01/01/24"), ctod("01/01/2100")-ctod("01/01/1900")
set date ansi
? "ansi", d, ctod("1999.12.31")
set date british
? "brit", d, ctod("31/12/1999")
set date french
? "fren", d
set date german
? "germ", d
set date italian
? "ital", d
set century off
? "ital", d
set date american
set epoch to 1950
? "epo", dtos(ctod("01/01/49")), dtos(ctod("01/01/50"))

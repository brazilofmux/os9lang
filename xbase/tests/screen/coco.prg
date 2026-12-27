* the keys that every CoCo has: arrows with SHIFT and CTRL, BREAK
set talk off
create stock (item c 8, qty n 4, price n 7 2, since d, used l)
index on item to stock
append
r1 = readkey()
edit 1
r2 = readkey()
browse
r3 = readkey()
set color to w+/b, n/w
m = 3
@ 3,3 say "Number" get m picture "@Z 99" range 1, 20
read
@ 5,3 prompt "One"
@ 6,3 prompt "Two"
@ 7,3 prompt "Three"
menu to c
@ 9,0
accept "Name: " to n
set color to
? r1, r2, r3, readkey(), m, c, n
list
? "end"
wait

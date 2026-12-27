* programs as they are: loops, conditions, calls, a table
set safety off
create temp3 (name c 20, city c 20, amount n 8 2, ok l)
i = 1
do while i <= 40
append blank
replace name with "Name " + str(i, 3), city with iif(mod(i, 3) = 0, "Rome", "Oslo"), amount with i * 7.25, ok with mod(i, 4) = 0
i = i + 1
enddo
go top
total = 0
do while .not. eof()
if amount > 50 .and. city = "Rome"
total = total + amount
? trim(name) + ", " + trim(city), amount
else
total = total + tax(amount)
endif
do case
case ok
do note1 with total
case amount < 20
n = 1
otherwise
n = 2
endcase
skip
enddo
? total
declare a[20]
for i = 1 to 20
a[i] = mod(i * 7, 20)
next
for i = 1 to 19
for j = i + 1 to 20
if a[j] < a[i]
t = a[i]
a[i] = a[j]
a[j] = t
endif
next
next
? a[1], a[20]
close databases
return
procedure note1
parameters what
private x
x = what * 2
if x > 100
what = what + 1
endif
return
function tax
parameters q
return round(q * 1.19, 2)

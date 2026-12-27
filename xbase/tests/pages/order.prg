* indexes as they are used: made, sought in, gone through, changed, with a relation
set safety off
create temp4 (name c 20, city c 12, amount n 8 2, day d)
i = 1
do while i <= 150
append blank
replace name with chr(65 + mod(i * 7, 26)) + "name" + str(i, 3), city with iif(mod(i, 3) = 0, "Rome", "Oslo") + str(mod(i, 10), 2), amount with mod(i * 77, 500), day with ctod("01/01/90") + i
i = i + 1
enddo
index on name to temp4a
index on str(amount, 8, 2) + city to temp4b
create temp5 (city c 12, zone c 5)
i = 0
do while i < 10
append blank
replace city with iif(mod(i, 2) = 0, "Rome", "Oslo") + str(i, 2), zone with "z" + str(i, 2)
i = i + 1
enddo
index on city to temp5a
select 2
use temp4 index temp4a, temp4b
set relation to city into temp5
i = 1
do while i < 60
seek chr(65 + mod(i * 5, 26))
if found()
? name, city, temp5->zone
replace amount with amount + 1
endif
i = i + 1
enddo
go top
n = 0
do while .not. eof()
n = n + amount
skip
enddo
? n
set filter to amount > 250
count to k
? k
set filter to
for i = 1 to 25
append blank
replace name with "X" + str(i, 3), city with "Rome 2", amount with i
next
sort on city, amount /d to temp6
total on city to temp7 fields amount
close databases

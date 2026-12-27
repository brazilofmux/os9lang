* functions of one's own in commands that go through a table
set safety off
create t1 (name c 8, n n 5, m n 8 2)
for i = 1 to 12
append blank
replace n with i, name with "N" + ltrim(str(i))
next
count for odd(n) to k
? k
replace all m with half(n) for odd(n)
list n, m, half(n) for n > 8
sum half(n) to s
? s
create t2 (n n 5, t c 10)
use t1
select 2
use t2
for i = 1 to 12
append blank
replace n with 13 - i, t with "T" + ltrim(str(i))
next
select 1
list n, lookup(n) for n < 4
locate for lookup(n) = "T5"
? recno(), found(), select()
locate for closes(n)
? recno()
j = 0
go top
do while .not. eof()
if n = 3
skip 2
loop
endif
j = j + n
if j > 40
exit
endif
skip
enddo
? j, recno()
local n
n = 100
? n
close databases
return
function odd
parameters x
return mod(x, 2) = 1
function half
parameters x
private r
r = x / 2
return r
function lookup
parameters what
private r, i
i = 5
select 2
locate for n = what
r = trim(t)
select 1
return r
function closes
parameters x
use
return .t.

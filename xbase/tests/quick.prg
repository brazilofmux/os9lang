* the plain forms of SKIP, GO, APPEND BLANK and REPLACE, with functions that run other lines meanwhile
set safety off
create temp4 (a n 6, b n 6, c c 10, d n 8 2)
i = 1
do while i <= 6
append blank
replace a with long1(i), b with a + long1(2), c with word1(a), d with long1(b) / 4
i = i + 1
enddo
list
go top
skip long1(2)
? recno()
skip -1
? recno()
go bottom
? recno(), eof()
skip
? recno(), eof()
replace a with 99
go top
? a
replace a with a + 1, b with a + 1, d with if(a = b, 1, 2)
? a, b, d
on error ? "error", error(), a, b
replace a with 5, b with "x"
? a, b
replace a with 7, nofield with 8
? a, b
skip "x"
on error
* many calls must not use up memory
t = ""
for i = 1 to 1500
t = word1(i) + left(t, 20)
do change with t
next
? t, len(t)
close databases
return
function long1
parameters n
private j, s
s = 0
for j = 1 to 5
if j > 2
s = s + n
else
s = s + 0
endif
next
return s
function word1
parameters n
private x
x = "w" + ltrim(str(n))
do case
case n > 1000
x = x + "!"
otherwise
x = x + "."
endcase
return x
procedure change
parameters z
declare arr[5]
afill(arr, z)
z = arr[3]
return

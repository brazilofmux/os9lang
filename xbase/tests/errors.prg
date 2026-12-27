* what happens with errors
set procedure to lib
do hello with "World"
? twice(21)
v = 1
do one with v
? v
on error do trap
x = 1 + "a"
? "after"
do bad
? "after bad"
nought = 0
? 1 / nought
use nofile
nought = 0
tries = 0
on error do again
? "10 / 4 =", 10 / nought
on error ? "said by ON ERROR", error(), message()
do half
do nosuch
afill(5, 1)
skip
for i = 1 to 2
if i = "1"
? "not here"
endif
next
on error
a = 5
do inner with 3
? "not reached"
return
procedure trap
? "trap:", error(), message()
return
procedure again
tries = tries + 1
nought = 4
? "try", tries
retry
return
procedure inner
parameters n
if n > 0
do inner with n - 1
endif
? twice(n) + level2(n)
return
function level2
parameters q
return q + nothing

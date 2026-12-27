* facts about programs
public g
g = 1
priv = 5
do sub1 with priv, g + 1
? "main", priv, g
? type("inner"), type("priv")
x = 3
? f1(x), x
? f2(@x), x
? fact(6)
for i = 1 to 3
? i
if i = 2
loop
endif
next
? "after", i
for i = 5 to 1 step -2
?? i
next
? i
do case
case .f.
? "no"
case x > 1
? "yes"
case .t.
? "no"
endcase
do case
case .f.
otherwise
? "other"
endcase
declare a[3]
a[1] = 1
a[2] = "two"
? len(a), a[1], a[2], type("a"), type("a[1]"), type("a[3]")
begin sequence
? "in"
do brk
? "never"
end
? "out"
begin sequence
break
recover
? "recovered"
end sequence
i = 0
do while .t.
i = i + 1
if i > 3
exit
endif
enddo
? i
local1()
? type("loc")
z = "x"
store 5 to &z
? x
? pcnt(1, 2, 3), pcnt()
arr2(a)
? a[1]
? noret()
for i = 1 to 0
next
? i
n = 3
for i = 1 to n
n = 2
next
? i, n
text
 raw &z line
   second
endtext
return

procedure sub1
parameters a1, b1
private inner
inner = 7
a1 = a1 + 1
b1 = 10
newone = 3
? "sub", a1, b1, type("newone")
g = 2
return

function f1
parameters q
q = q + 1
return q

function f2
parameters q
q = q + 1
return q

function fact
parameters n
if n <= 1
return 1
endif
return n * fact(n - 1)

procedure brk
break
return

function local1
local loc
loc = 5
? loc, seen()
return .t.

function seen
return type("loc")

function pcnt
parameters a1, a2
return str(pcount(), 2) + type("a2")

function arr2
parameters b
b[1] = 99
return .t.

function noret
return

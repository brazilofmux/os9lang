private a, i
declare a[5]
? type("a"), type("a[1]"), len(a)
afill(a, 0)
a[3] = 7
? ascan(a, 7), ascan(a, 9)
adel(a, 1)
? a[1], a[2], type("a[5]")
ains(a, 1)
? type("a[1]"), a[3]
declare b[3]
b[1] = "z"
b[2] = "a"
b[3] = "m"
asort(b)
? b[1], b[2], b[3]
acopy(b, a, 1, 2, 4)
? a[4], a[5]
declare m[2,3]
m[1,2] = 5
? m[1,2], len(m), type("m[2,3]")
x = 1
do p1
? x, type("y")
do p2 with x
? x
do p2 with (x)
? x
do p2 with x + 0
? x
? if(x > 1, "big", "small")
i = 5
for i = 1 to 3
i = i + 1
next
? i
for i = 1 to 2 step 0.5
? i
next
begin sequence
do deep
end
? "back", type("z")
? f3(3)
c = b
c[1] = "shared"
? b[1]
? q(1) + q(2)
x = 5
? x + chg() + x
s = "abc"
? s + chs() + s
x += 2
? x
x++
? x
return
procedure p1
x = 2
y = 3
return
procedure p2
parameters q
q = q + 1
return
procedure deep
z = 1
do deep2
return
procedure deep2
z = 2
break
return
function f3
parameters n
private r
r = 0
do while .t.
r = r + n
n = n - 1
if n = 0
return r
endif
enddo
return 0
function q
parameters w
return w * 10
function chg
x = 100
return 1
function chs
s = "zzzzzzzzzzzzzz"
return "-"

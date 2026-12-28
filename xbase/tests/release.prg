* What is released makes room for others, while a program runs; PRIVATE ALL
for i = 1 to 115
  n = "z" + ltrim(str(i))
  &n = i
next
do twice
? z115
release all like z*
z7 = 1
do q
? z7, type("z8")
private all like z*
do s with z7
? z7
do hidden
? z7, type("y1"), type("all")

procedure q
parameters gone
private a, z7
z7 = 3
for a = 1 to 20
  n = "y" + ltrim(str(a))
  &n = a
  release &n
next
? a, n, z7, type("gone")

* the variable that is released is the parameter: it stays the same one
procedure s
parameters g
private a
release z7
for a = 1 to 20
  n = "y" + ltrim(str(a))
  &n = a
  release &n
next
? type("g"), type("z7")
g = 5
? z7, g

procedure hidden
private all like z*
z7 = 8
y1 = 9
do hidden2
? z7, y1

procedure hidden2
private all except y*
z7 = 10
y1 = 11
? z7, y1, type("n")

* 230 variables are taken, and those that are released make room
procedure twice
private all like z*
for i = 1 to 30
  n = "x" + ltrim(str(i))
  &n = i
  release &n
next
? i, n, type("z1")

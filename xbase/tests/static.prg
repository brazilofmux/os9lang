* STATIC: it stays from one call to the next, and only its own procedure sees it
for i = 1 to 3
  do counts
  ? "f", twice(i), twice(10)
next
? type("n"), type("total")
n = 100
do counts
? n
? fact(5), fact(3)
? list1("a"), list1("b"), list1("c")
for i = 1 to 3
  do nested with i
next
do passed
do passed
do hidden

procedure counts
static n := 0, total := 1000
n = n + 1
total += n
? "counts", n, total
return

function twice(x)
static last := 0
local was
was = last
last = x * 2
return was

function fact(k)
static depth := 0
local r
depth = depth + 1
if k < 2
  r = 1
  ? "depth", depth
else
  r = k * fact(k - 1)
endif
depth = depth - 1
return r

function list1(c)
static a[3], n := 0
n = n + 1
a[n] = c
if n = 3
  return a[1] + a[2] + a[3]
endif
return "-"

procedure nested
parameters k
if k > 1
  static x = start(k)
  x = x + 1
  ? "x", x
endif
return

function start(k)
static calls := 0
calls = calls + 1
? "start", k, calls
return k * 10

procedure passed
static p := 5
do change with p
? "p", p
return
procedure change
parameters q
q = q + 1
return

procedure hidden
private n
n = 7
do counts
? n
return
static function inner()
return "inner"

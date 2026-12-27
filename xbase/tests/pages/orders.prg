* what binds first, macros, assignments
a=2
b=3
s="abc"
? 1<2=.t., s="abc".and.a=2, a = 2 .or. nosuch = 5, a=3 .and. nosuch=5, a==2, [x"y'], "a;b"
d=ctod("02/28/24")
c="text of characters"
l=.t.
n=1.50
e=ctod("")
z=""
store 5 to a,b
? a,b
a += 2
b -= 1.5
? a,b
s += "def"
? s, len(s), s-"x"
name="a"
? &name+1, "&name", "&name.b", "[&nosuch]"
&name = 9
? a

? .f. .and. nosuch = 5, .t. .or. nosuch = 5
? "a" < "b" .and. .not. "a" > "b" .or. .f.
c1 = "a + 1 "
? (&c1) * 2
two = "len('abc')"
? &two, type("&two"), type("a"), type(c1)

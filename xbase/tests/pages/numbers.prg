* arithmetic: decimals and widths
a=1
b=3
c=1.5
e=2000000000
f=12345678901
g=0.001
z=0
t=5
? "add", e+e, f+1, -e-e, 0-f, e*e, c+c, a+c, a-c, c*c, c*c*c, g*g, g*g*g*g, e+c
? "div", t/c, t/b, a/b*c, a/b+c, a/b*b, 6/b, c/c, 3.0/c, f/a, 6/b*c
? "zero", c-c, z*c, -z, g-g, a/b-a/b
? "pow", b**2, b**2+a, b^0.5
? "mod", t%b, -t%b, t%c, mod(t,b), mod(-t,b), mod(t,z), mod(-t,z)
? "int", int(c), int(e+c), int(-c), int(a/b), round(c,0), round(a/b,1), round(a/b,1)*c, abs(-c), max(a,c), min(c,a)
? "str", "["+str(e+e)+"]", "["+str(f)+"]", "["+str(c)+"]", "["+str(a/b)+"]", "["+str(c,8)+"]", "["+str(f,8)+"]"
? "val", val("5")+a, val("5.5")*c, val("5")*val("5"), -val("5"), abs(val("-5")), int(val("5.5")), round(val("5.55"),1)
? "day", day(ctod("12/25/26"))+a, -day(ctod("12/25/26")), month(ctod("12/25/26"))/b, len("abc")*c
set decimals to 10
? "d10", a/b*c, a/b/b, a/b+c, a/b*a/b, sqrt(b)*c
set decimals to 2
x=1/b
? "neg0", str(-0.004,8,2), round(-0.004,2), -0.4*1
y=val("7")
? "wid", y, y+0, y=7
? "iif", iif(y=7, y, 0), max(y,1), min(y,9)

u=1000000
? "fmt", u*c, 123456789*c, a/3000, e*1000
? "big", 1234567890, 12345678901, 9999999999, -999999999, 1234567890.12, 0.00000001, 123456789012345
? "bg2", u*u, u*u*u, u*u/b, u*1.005, u*u-1, 123456*u, 0.001*g*g
? "rnd", round(2.5,0), round(-2.5,0), round(1.255,2), round(1.2,4), round(15,-1), round(14.99,-1), round(u*u/b,1), round(-1.255,2)
? "str", str(5.55,5), str(5.55,5,1), str(123456,5), str(5.5,3,2), str(0.5,4,2), str(-0.5,5,1), str(-0.001,6,2), str(1.005,6,2), str(2.675,6,2), str(1.115,6,2)
? "fun", sqrt(2), exp(1), log(10), exp(0), sqrt(16), mod(-7,3), mod(7,-3), mod(7.5,2), mod(-7,-3)
? "pow", -c**2, 2**3**2, b**-1, 100**0.5, (-2)**b
set decimals to 4
? "dec4", a/b, 10/4, sqrt(16), b**2, c*c, 1.23456, 1.5, 3, round(1.23456,3), int(5.5), exp(1)
set fixed on
? "fix4", a/b, 10/4, c*c, 1.23456, 1.5, 3, int(5.5)
set fixed off
set decimals to 0
? "dec0", a/b, 2/b, 1.5, c*c, sqrt(2)

* .5 where there is no room for 0.5
set talk off
? val("-.3"), val(".3"), val("-.35"), val("-0.3"), val("-5"), val(".")
? "[" + str(-.3, 3, 1) + "]", "[" + str(-.3, 4, 1) + "]"
create zz (a n 3 1, b n 3 1, c n 5 2)
append blank
replace a with -.3, b with -.4, c with -.25
? a, b, c, a * 2
list
locate for b = -.4
? found(), recno()
locate for a = -.3
? found()
replace a with .5, b with 0
? a, b
replace b with 10.5

identification division.
program-id. t2.
data division.
working-storage section.
01 a pic s9(3)v99 value -12.5.
01 b pic 9(4) value 42.
01 c pic s9(4) comp value -7.
01 c5 pic s9(4) comp-5 value -7.
01 d pic s9(5)v99 comp-3 value 3.14.
01 e pic zz9.99-.
01 f pic x(5) value "ab".
01 g. 05 h pic 9(3) value 5. 05 i pic x(3) value "q".
01 j pic s9(3) sign leading separate value -5.
01 k pic s9(3)v9 value 1.5.
01 l pic v99 value .25.
01 m pic s99 value -3.
01 n pic 99p value 120.
01 bb pic s9(9) comp value 12345.
01 bc pic s9(3)v99 comp value -1.5.
procedure division.
display a "|" b "|" c "|" c5 "|" d "|" f "|" g "|" j "|" k "|" l "|" m "|" n "|" bb "|" bc "|" 12.5 "|" -3 "|".
move a to e. display e. move a to f. display f "|". move b to f. display f "|". move c to f display f "|".
move "12.5" to a. display a. move "abc" to b. display b. move f to b. display b.
add 1 to b giving e. display e. move spaces to g. display g "|". display spaces "|" zero "|" all "xy" "|" quote.
move 12345 to b display b. move -5 to b display b. compute b = 7 / 2 display b. compute b rounded = 7 / 2 display b.
compute c = 9999 + 5 display c. add 99999 to b on size error display "size" end-add. display b. compute a = 2 ** 3 / 3 display a.
compute e = 1 / 3 * 3 display e.
divide 7 by 0 giving b on size error display "zero" not on size error display "ok" end-divide.
stop run.

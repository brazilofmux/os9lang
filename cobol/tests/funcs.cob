identification division.
program-id. funcs.
data division.
working-storage section.
01 a pic x(12) value "  Hello Wor ".
01 e pic -(9)9.9(6).
01 t.
   05 v occurs 6 pic s9(3)v9 value 0.
01 x pic s9(5)v99 value -17.25.
01 n pic 9(8).
01 i pic 99 value 3.
01 c pic x(5).
01 l pic 99 value 7.
procedure division.
main1.
    display function upper-case(a) "|" function lower-case(a) "|" function reverse(a) "|".
    display function trim(a) "|" function trim(a leading) "|" function trim(a trailing) "|".
    display function upper-case(function trim(a))(2:3) "|" .
    move function length(a) to n display n.
    move function length(a(i:l)) to n display n.
    move function max(3 7 5) to e display e.
    move function max(x, -20, i) to e display e.
    move function min(x -20 i) to e display e.
    display function max("abc" "abd" "ab") function min("b" a).
    move function ord-max(3 9 5 9) to n display n.
    move function ord-min("q" "b" "c") to n display n.
    move 3.5 to v(1) move -2 to v(2) move 10 to v(3) move 4 to v(4) move 1.1 to v(5) move 6 to v(6).
    move function sum(v(all)) to e display e.
    move function mean(v(all)) to e display e.
    move function median(v(all)) to e display e.
    move function median(v(1) v(2) v(3)) to e display e.
    move function range(v(all)) to e display e.
    move function midrange(v(all)) to e display e.
    move function variance(v(all)) to e display e.
    move function standard-deviation(1 2 3 4) to e display e.
    move function max(v(all) 99) to e display e.
    move function mod(-11 5) to e display e.
    move function mod(11 -5) to e display e.
    move function rem(-11 5) to e display e.
    move function rem(11.5 -5) to e display e.
    move function integer(x) to e display e.
    move function integer-part(x) to e display e.
    move function integer(7.9) to e display e.
    move function sqrt(2) to e display e.
    move function sqrt(144) to e display e.
    move function sin(1) to e display e.
    move function cos(-1) to e display e.
    move function tan(0.5) to e display e.
    move function atan(1) to e display e.
    move function asin(0.5) to e display e.
    move function acos(0.5) to e display e.
    move function log(10) to e display e.
    move function log10(1000) to e display e.
    move function factorial(10) to n display n.
    move function numval(" -12.50 ") to e display e.
    move function numval("7.25 CR") to e display e.
    move function numval-c("$1,234.56-") to e display e.
    move function numval-c("EUR 1,234.56" "EUR") to e display e.
    move function ord("A") to n display n.
    display function char(66).
    move function integer-of-date(20261227) to n display n.
    move function date-of-integer(n) to n display n.
    move function integer-of-day(2024366) to n display n.
    move function day-of-integer(n) to n display n.
    move function integer-of-date(20240229) to n display n.
    move function date-of-integer(n) to n display n.
    move function annuity(0.08 12) to e display e.
    move function present-value(0.1 100 200 300) to e display e.
    compute e rounded = function max(1 function min(8 4)) * 2 + function abs(x) display e.
    if function mod(i 2) = 1 display "odd" end-if.
    if function upper-case("abc") = "ABC" display "equal" end-if.
    if function length(function trim(a)) > 8 display "long" end-if.
    move function upper-case(a(3:5)) to c display c.
    move "x" to a(function length(c):function min(2 3)) display a.
    add function max(1 2) to i display i.
    if function random(5) < 1 display "random" end-if.
    move function current-date(1:2) to c display c.
    evaluate function mod(i 4) when 1 display "one" when 0 display "none" when other display "other" end-evaluate.
    stop run.

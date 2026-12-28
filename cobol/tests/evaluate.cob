identification division.
program-id. eval.
*> EVALUATE and IF, level 88, abbreviated conditions
data division.
working-storage section.
01 n pic s99.
01 c pic x.
   88 vowel value "a" "e" "i" "o" "u".
   88 low value "a" thru "m".
01 mark pic 999.
   88 good value 90 thru 100. 88 bad value 0 thru 49.
01 flag pic 9 comp. 88 on-now value 1.
01 a pic 9(4)v9 value 12.5.
01 b pic 9(3) comp value 12.
01 t pic x(6) value "abc".
procedure division.
main-line.
    perform varying n from -2 by 1 until n > 12
        evaluate n
            when 1 when 3 when 5 display n " odd"
            when 6 thru 9 display n " six to nine"
            when b display n " is b"
            when 0 display n " zero"
            when other display n " other"
        end-evaluate
    end-perform
    move "e" to c perform show move "z" to c perform show
    move "k" to c perform show
    move 95 to mark perform marks move 49 to mark perform marks move 60 to mark perform marks
    evaluate true also n when a > 13 also any display "no"
        when b = 12 also 13 display "yes" when other display "none" end-evaluate
    evaluate a > 12 when true display "greater" when false display "less" end-evaluate
    evaluate t when "abc" display "same" end-evaluate
    if a = 12.5 and b = 11 or 12 display "1" else display "2" end-if
    if a > 12 and < 13 display "between" end-if
    if not a = 1 and 2 display "neither" end-if
    if a not = 1 and 12.5 display "wrong" else display "right" end-if
    if (a > 100 or b > 5) and not (t = "x" or "y") display "nested" end-if
    if t is alphabetic display "letters" end-if if b is numeric and a positive display "number" end-if
    if a greater than or equal to 12.5 display "ge" end-if
    if a is greater 12.5 or equal 12.5 display "ge2" end-if
    set on-now to true if on-now display "on " flag end-if
    stop run.
show. if vowel display c " vowel" else if low display c " low" else display c " neither".
marks. evaluate true when good display "good" when bad display "bad" when other display "so so" end-evaluate.

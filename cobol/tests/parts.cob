identification division.
program-id. parts.
data division.
working-storage section.
01 a pic x(10) value "ABCDEFGHIJ".
01 b pic x(6).
01 n pic 9(4) value 3.
01 i pic 99 comp value 2.
01 l pic 99 value 4.
01 num pic 9(6)v99 value 1234.56.
01 g.
   05 g1 pic x(3) value "xyz".
   05 g2 pic 9(3) value 789.
01 t.
   05 r occurs 5.
      10 rn pic x(4).
      10 rv pic 9(3) occurs 3.
01 w pic s9(5) value -12.
procedure division.
main1.
    display a(1:3) "," a(4:) "," a(n:2) "," a(i:l) "," a(l:) "," a(i + 1:l - 1).
    move a(3:4) to b. display b "|".
    move "12" to b(2:2). display b "|".
    move all "ab" to b(i:l). display b "|".
    move spaces to b(i:2). display b "|".
    move "987" to b(n:n). display b "|".
    move a(n:3) to a(1:l). display a.
    display num(1:4) " " g(2:4) " " g(n:2).
    move b(n:3) to n. display n.
    move 3 to n.
    move spaces to t.
    perform varying i from 1 by 1 until i > 5
      move "abcd" to rn(i)
      move i to rn(i)(3:1)
      perform varying l from 1 by 1 until l > 3
        compute rv(i l) = i * 10 + l
      end-perform
    end-perform.
    display t.
    move 2 to i. move 3 to l.
    display rn(i)(2:2) rv(i, l)(2:1) rv(i + 1 l - 1) rn(i * 2) rv(l, i)(i:) r(i)(l:i).
    if a(1:2) = "CD" display "yes" else display "no" end-if.
    if a(i:l) = a(l - 1:3) display "same" end-if.
    if rn(i)(1:2) < rn(l)(1:3) display "less" end-if.
    if g(4:l) numeric display "digits" end-if.
    if g(1:l) = "   " display "spaces" else display "not spaces" end-if.
    evaluate a(i:1) when "D" display "is D" when other display "other" a(i:1) end-evaluate.
    move "abc" to rn(1)(i:l). display rn(1).
    move rv(1 1)(1:2) to w. display w.
    move w to a(i:5). display a.
    move 77 to a(i:l). display a.
    display "end".
    stop run.

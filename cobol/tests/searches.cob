identification division.
program-id. searches.
data division.
working-storage section.
01 tab.
   05 row occurs 10 ascending key is code1 descending sub1 indexed by i j.
      10 code1 pic 9(3).
      10 sub1 pic x.
      10 txt pic x(5).
01 n pic 99.
01 k pic 99 value 0.
01 want1 pic 9(3).
01 odo.
   05 cnt pic 99 value 4.
   05 el pic x(2) occurs 0 to 8 times depending on cnt indexed by e.
01 odo2.
   05 fixed1 pic x(3) value "abc".
   05 el2 pic 9(2) occurs 1 to 5 depending on m.
01 m pic 9 value 3.
01 buf pic x(20).
procedure division.
main1.
    perform varying n from 1 by 1 until n > 10
      compute code1(n) = 10 * ((n + 1) / 2) 
      if function mod(n 2) = 1 move "b" to sub1(n) else move "a" to sub1(n) end-if
      move n to txt(n) end-perform.
    set i to 1.
    search row at end display "none" when code1(i) = 30 display "found " txt(i) when code1(i) > 100 display "?" end-search.
    set i to 1. move 5 to k.
    search row varying k at end display "none " k when txt(i) = "99" display "?" end-search.
    set j to 3.
    search row varying j when sub1(j) = "a" and code1(j) > 25 set n to j display "j " n.
    set i to 10. search row at end display "end" when code1(i) = 10 next sentence.
    perform varying want1 from 5 by 5 until want1 > 55
      search all row at end display want1 " no" when code1(i) = want1 and sub1(i) = "a" display want1 " " txt(i) end-search
    end-perform.
    search all row when code1(i) = 20 and sub1(i) = "b" display txt(i).
    move "aabbccddeeffgghh" to odo(3:). display odo "|".
    move 6 to cnt. display odo "|" function length(odo).
    move 0 to cnt. display odo "|".
    move 2 to cnt. move odo to buf. display buf "|".
    set e to 1. search el at end display "no cc" when el(e) = "cc" display "cc".
    move 3 to cnt. set e to 1. search el at end display "no cc" when el(e) = "cc" display "cc".
    move "05zzyyxxwwvvuutt" to odo. display odo "|".
    move 11 to el2(1) move 22 to el2(2) move 33 to el2(3).
    display odo2 "|". move 1 to m. move odo2 to buf. display buf "|".
    move all "9" to odo2. move 3 to m. display odo2 "|".
    if odo2 = "999992233" display "equal" end-if.
    stop run.

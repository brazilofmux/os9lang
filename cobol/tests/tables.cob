identification division.
program-id. tables.
data division.
working-storage section.
01 filler. 05 days pic x(21) value "monTUEwedTHUfriSATsun".
   05 filler redefines days. 10 day-name pic xxx occurs 7 times indexed by d.
01 grid. 03 row occurs 4 indexed by r.
     05 title pic x(4) value "row ".
     05 kol pic s9(3) comp-3 value 7 occurs 5 indexed by c.
     05 big occurs 2. 10 cell pic 9(5)v99 occurs 3 value 1.5.
01 i pic 9(2). 01 j pic s9(4) comp-5. 01 k pic s9(4) comp. 01 total pic s9(6)v99.
01 g2. 02 a. 03 x pic 9 value 1. 03 y pic xx value "ab". 02 b. 03 x pic 9 value 2. 03 y pic xx value "cd".
procedure division.
begin.
    perform varying d from 1 by 1 until d > 7 display day-name(d) " " no advancing end-perform display ".".
    set d to 3 display day-name(d + 1) day-name (d - 2) day-name(7).
    set d up by 2 display day-name(d). set d down by 1 display day-name(d). set i to d display i.
    perform varying i from 1 by 1 until i > 4
        move i to j
        perform varying k from 1 by 1 until k > 5 compute kol(i, k) = i * 10 + k end-perform
        multiply i by cell(j 2 3)
        add 1 to cell(j, 1, 1) cell(j, 1, 2)
    end-perform
    move zero to total
    perform varying r from 1 by 1 until r > 4 after c from 1 by 1 until c > 5 add kol(r c) to total end-perform.
    display total.
    perform varying i from 1 by 1 until i > 4 display title(i) cell(i 1 1) " " cell(i 1 3) " " cell(i 2 3) " " kol(i 5) end-perform.
    move row(2) to row(1) display title(1) kol(1 1).
    move 3 to i move i to kol(i i) i display i " " kol(3 3).
    move x of a to x in b display x of b y of b of g2. move a to b display b.
    move 2 to k. move cell(k 1 1) to k cell(4 1 1). display k " " cell(4 1 1).
    move spaces to row(3) display "[" title(3) "]".
    set r c to 2 move 99 to kol(r - 1, c + 3) display kol(1 5).
    move 9 to i. display "there is none". display day-name(i).
    stop run.

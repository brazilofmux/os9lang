identification division.
program-id. strings.
data division.
working-storage section.
01 a pic x(12) value "Anna Bell".
01 b pic x(12) value "Carl  D.".
01 r pic x(20).
01 p pic 99.
01 n pic 9(4) value 1207.
01 s pic x(30) value "one,two;;three,,,four five".
01 f1 pic x(5).
01 f2 pic x(5).
01 f3 pic x(8).
01 f4 pic 9(3).
01 d1 pic x(2).
01 d2 pic x(2).
01 c1 pic 9(2).
01 c2 pic 9(2) comp.
01 t pic 9(2) value 0.
01 sg pic s9(5) value -12125.
01 sp pic s9(5) sign leading separate value -12125.
procedure division.
main1.
    move spaces to r.
    string a delimited by space "-" b delimited by "  " n delimited by size into r. display r "|".
    move all "." to r. move 3 to p.
    string a b delimited by size into r with pointer p on overflow display "over " p not on overflow display "fits " p end-string.
    display r "|".
    move all "." to r. move 5 to p.
    string "ab" delimited by size a delimited by "nn" into r pointer p on overflow display "over " not on overflow display "fits " p.
    display r "|".
    move 0 to p. string "ab" delimited by size into r pointer p on overflow display "over " p end-string.
    move 30 to p. string "ab" delimited by size into r pointer p on overflow display "over " p end-string.
    unstring s delimited by "," or ";" into f1 delimiter in d1 count in c1 f2 delimiter d2 count c2 f3 tallying in t on overflow display "more" end-unstring.
    display f1 "|" d1 "|" c1 " " f2 "|" d2 "|" c2 " " f3 "|" t.
    move 9 to p.
    unstring s delimited by all "," or all ";" or space into f1 delimiter in d1 f2 delimiter in d2 count in c2 f3 with pointer p tallying t
      on overflow display "more" not on overflow display "all" end-unstring.
    display f1 "|" d1 "|" f2 "|" d2 "|" c2 " " f3 "|" p " " t.
    move 1 to p.
    move "12345678" to b unstring b(1:8) into f1 f4 f2 pointer p. display f1 "|" f4 "|" f2 "|" p.
    move "12,,7" to b unstring b(1:5) delimited by "," into f1 f4 c1. display f1 "|" f4 "|" c1.
    move 0 to t c1 c2.
    inspect s tallying t for all "," c1 for characters before initial ";" c2 for leading "o" all "e" after "three".
    display t " " c1 " " c2.
    move 0 to t. inspect a tallying t for all "n" "l" characters after "B". display t.
    inspect s replacing all "," by "+" first "e" by "E" leading "o" by "O" characters by "#" after initial "four". display s.
    inspect s replacing all "one" by "ONE" "two" by "TWO" before initial ";" all ";" by space. display s.
    inspect s converting "abcdefghijklmnopqrstuvwxyz" to "ABCDEFGHIJKLMNOPQRSTUVWXYZ" after "T" before "EE". display s.
    inspect s converting "+#" to spaces. display s.
    inspect sg replacing all "1" by "3". display sg.
    move 0 to t. inspect sp tallying t for all "2" replacing characters by "4" before "5". display t sp.
    move 0 to t. inspect a(6:) tallying t for characters before space. display t.
    move "0012300" to s. move 0 to t. inspect s tallying t for leading zeros replacing leading "0" by space. display t s.
    inspect s replacing all spaces by zeros. display s.
    display "end".
    stop run.

identification division.
program-id. map.
environment division.
input-output section.
file-control.
    select club assign to "indexed" organization indexed access dynamic
        alternate record key is full-name with duplicates
        record key is member-id
        alternate record key balance duplicates
        alternate record key when-in with duplicates
        file status st.
data division.
file section.
fd  club.
01  member.
    05  member-id       pic 9(5).
    05  full-name.
        10  member-last-name  pic x(12).
        10  member-last-first pic x(8).
    05  balance         pic s9(5)v99 comp-3.
    05  rate            pic v999.
    05  points          pic s9(4) comp.
    05  big             pic s9(18).
    05  thousands       pic 9(3)ppp.
    05  joined          pic 9(8).
    05  when-in redefines joined.
        10  yy          pic 9(4).
        10  mm          pic 99.
        10  dd          pic 99.
    05  sales           pic s9(3)v9 occurs 3.
    05  code-n          pic 9(4).
    05  code-x redefines code-n pic x(4).
    05  filler          pic x(3).
    05  edited          pic zz9.99-.
    05  words-1         pic x(300).
working-storage section.
01  st pic xx.
01  n pic s9(5).
01  e pic -(18)9.
01  r pic 9.999.
01  bal pic -----9.99.
procedure division.
main.
    open output club. display "open " st.
    perform varying n from 9 by -1 until n < 1
        move spaces to member
        compute member-id = n * 37
        move "Miller" to member-last-name
        move "Ann" to member-last-first
        if n = 4 move "Adams" to member-last-name end-if
        compute balance = (n - 5) * 1234.56
        compute rate = n / 1000
        compute points = 0 - n * 1000 + 3000
        compute big = 123456789012345678 - n
        compute thousands = n * 1000
        compute joined = 19990100 + n
        compute sales (1) = n * 1.5 compute sales (2) = 0 - n compute sales (3) = 0
        move "a1" to code-x
        move n to edited
        move "long" to words-1
        write member invalid key display "bad " st end-write
        display st " " member-id
    end-perform.
    close club. display "close " st.
    open input club. display "open " st.
    perform 9 times
        read club next at end display "end" end-read
        perform show
    end-perform.
    read club next at end display "end " st end-read.
    move -1234.56 to balance.
    start club key > balance invalid display "none" end-start.
    read club next. perform show. read club next. perform show.
    move "Adams" to member-last-name.
    start club key = member-last-name invalid display "none" end-start.
    read club next. perform show. read club next. perform show.
    move 1999 to yy. move 1 to mm. move 7 to dd.
    read club key when-in invalid display "none" end-read. perform show.
    move 5 to dd. start club key is less than when-in. read club next. perform show.
    close club. stop run.
show.
    move big to e. move rate to r. move balance to bal.
    display st " " member-id " " member-last-name member-last-first bal " " r " " points " " e " " thousands " " joined
        " " sales (1) sales (2) sales (3) code-x edited.

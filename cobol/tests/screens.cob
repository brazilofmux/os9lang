identification division.
program-id. member.
environment division.
configuration section.
special-names.
    crt status is ending
    cursor is place.
data division.
working-storage section.
01  ending pic 9(4).
01  place pic 9(6).
01  m.
    05 name pic x(20) value "Ada".
    05 dues pic s9(3)v99 value 12.5.
    05 since pic x(8).
    05 code1 pic 9(3) comp value 7.
    05 cell pic x(4) occurs 3 value "none".
01  i pic 9 value 2.
screen section.
01  s.
    05  blank screen.
    05  line 1 column 30 value "MEMBERS" reverse-video.
    05  line 3 column 5  value "Name".
    05  the-name line 3 column 15 pic x(20) using name underline.
    05  line 4 column 5  value "Dues".
    05  column 15 pic zz9.99- using dues reverse-video.
    05  line plus 1 column 5 value "Since".
    05  column 15 pic xx/xx/xxxx to since.
    05  line plus 1 column 5 value "Code" highlight.
    05  column 15 pic 9(3) using code1 auto.
    05  line 8 column 5 pic x(4) using cell occurs 3 column plus 2.
    05  line 10 column 5 pic x(4) from cell(i) foreground-color 4.
    05  line 12 value all "-" pic x(80).
procedure division.
    display s.
    accept s on exception move "exc!" to cell(1) not on exception move "ok" to cell(1) end-accept.
    display s.
    display "ending " ending " cursor " place at 2001.
    display "since " since " dues " dues " code " code1 line 21 col 1 with highlight.
    accept name at line 22 column 10.
    display "[" name "]" at 2301.
    stop run.

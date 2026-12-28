identification division.
program-id. init.
data division.
working-storage section.
01 g.
   05 a pic x(4) value "aaaa".
   05 b pic 9(3) value 123.
   05 filler pic x(2) value "ff".
   05 c pic s9(3) comp-3 value -45.
   05 e pic zz9.99 value "  1.50".
   05 t occurs 3.
      10 t1 pic x(2).
      10 t2 pic s9(4) comp.
      10 t3 pic 9(2) occurs 2.
   05 u occurs 2.
      10 filler pic x value "f".
      10 u1 pic x(3).
   05 h pic xx/xx value "ab/cd".
   05 z redefines h pic 9(5).
   05 l pic a(3) value "lll".
01 h1.
   05 k1 pic x(3) value "abc".
   05 k2 pic 9(3) value 17.
   05 k3.
      10 k4 pic 9(2)v9 value 4.5.
      10 k5 pic x(2) value "zz".
   05 k6 pic x.
01 h2.
   05 k2 pic zz9.
   05 k3.
      10 k5 pic x(4).
      10 k4 pic 99v99.
      10 k7 pic x value "7".
   05 k1 pic x(5).
01 n1. 05 x pic 9(3) value 10. 05 y pic s9(3) value 20. 05 w pic x value "w".
01 n2. 05 y pic s9(3) value 5. 05 x pic 9(3)v9 value 1.5. 05 w pic 9 value 1.
01 i pic 9.
01 r1.
   05 r2 pic x(3) value "abc".
   05 r3 pic 9(3) value 456.
   05 r4 pic x(2) value "de".
66 rr renames r2 thru r3.
66 rs renames r3.
procedure division.
main1.
    display h2.
    move corresponding h1 to h2. display h2.
    add corr n1 to n2. display x of n2 y of n2 w of n2.
    subtract corresponding n1 from n2 rounded. display x of n2 y of n2.
    move 999 to x of n2.
    add corr n1 to n2 on size error display "size" not on size error display "ok" end-add. display x of n2 y of n2.
    perform varying i from 1 by 1 until i > 3 move "tt" to t1(i) move i to t2(i) t3(i 1) t3(i 2) end-perform.
    move "uuu" to u1(1) u1(2).
    display a b c e t1(2) t2(2) t3(3 2) u(1) u(2) h l.
    initialize t(2). display a b c e t1(1) t1(2) t2(2) t3(2 1) t1(3) t3(3 2).
    initialize g replacing numeric data by 7 alphanumeric by "XY". 
    display a b c e t1(2) t2(2) t3(3 2) u(1) u(2) h l.
    initialize g. display a b c e t1(2) t2(2) t3(3 2) u(1) u(2) h l g(8:2).
    initialize i a(2:2).
    move "abcd" to a. initialize a(2:2). display a i.
    display rr " " rs. add 1 to rs. display r1.
    move "xyz" to rr. display r1.
    stop run.

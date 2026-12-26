PRINT 1/3; 1E7; 9999999; .1; .01; 1E-7; 1.5E-7; 123456.7; .0000001; 1E38; -2.5
X = .1: PRINT X; X * 3; X = .1; X + .2 = .3
FOR X = 0 TO 1 STEP .2: PRINT X;: NEXT: PRINT X
PRINT CINT(2.5); CINT(3.5); INT(-1.5); FIX(-1.5); SGN(-.1); ABS(-1.5); 2^.5; 2^-1; (-2)^3; 0^0
PRINT TAB(5); "a"; TAB(3); "b"; SPC(3); "c"; TAB(90); "d"
A% = 2.5: PRINT A%; 7 / 2; 6 / 2
PRINT RND; RND(1); RND(0); RND(-1); RND
RANDOMIZE 5: PRINT RND
CONST p = 3.14159, q = 2 * p
PRINT p; q; -p; 5 > 2.5; NOT 2.5 > 5
IF .5 THEN PRINT "half"

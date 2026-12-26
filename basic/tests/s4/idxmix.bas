DIM A#(3, 2), B&(-2 TO 2)
N = 4: REDIM C#(N), E&(N, 2 TO 3)
K& = 2: Z# = 1.5: I% = 3
A#(I%, K&) = 1 / 3: A#(Z#, 0) = 9: B&(-K&) = -100000: B&(K&) = 5
PRINT A#(3, 2); A#(2, 0); B&(-2); B&(2); B&(0)
C#(K&) = A#(3, 2) * 3: E&(4, 3) = 2000000000: E&(0, 2) = -1: SWAP E&(4, 3), E&(0, 2): SWAP C#(2), C#(3)
PRINT C#(2); C#(3); E&(4, 3); E&(0, 2); UBOUND(E&, 2); LBOUND(B&)
ERASE A#, B&: PRINT A#(3, 2); B&(-2)
REDIM C#(200): PRINT C#(3): C#(200) = 1D-300: PRINT C#(200)
PRINT LEFT$("abcdef", K&); MID$("abcdef", K&, Z#); STRING$(K&, 65&); CHR$(66#); SPACE$(K&); "|"; TAB(20&); "x"; SPC(Z#); "y"
ON K& GOTO 10, 20
10 PRINT "bad"
20 PRINT "twenty"
ON Z# GOSUB 30, 40: GOTO 50
30 PRINT "bad": RETURN
40 PRINT "forty": RETURN
50 A& = 7: A& = A& * A& + A& \ 2 - A& MOD 4: PRINT A&
X = 10: PRINT 1 / X; 1 / 3; X / 3 * 1#; 1 / 3 + 1&; SQR(2) * 1#; EXP(1) - 2.718281828459045#; 2 ^ .5 - SQR(2#)
D# = X / 3: PRINT D#: D# = SIN(X): PRINT D#: D# = X * .1: PRINT D#: D# = .1: PRINT D#: D# = 1E10: PRINT D#
P# = 3.14159265: S = P#: PRINT S; P# - S
CONST M = -32768, W& = -32768, Q# = 1 / 3#, V = 2.5#
I% = M: PRINT M; W&; Q#; V; I%; I% - 1&; -M
DEF FNL& (A%, B&, C!, D#, E$) = A% + B& * 2 + C! + D# + LEN(E$)
PRINT FNL&(1, 100000, .5, .25, "abc"); FNL&(1.6, 1.6, 1.5, 1.5, "")
DEF FNQ# (X AS DOUBLE, N AS LONG) = X / N
PRINT FNQ#(1, 3); FNQ#(FNQ#(1, 3), 3)
FOR L& = -2147483647 TO -2147483640 STEP 3: PRINT L&;: NEXT: PRINT L&
FOR D# = 1 TO 0 STEP -.25: PRINT D#;: NEXT: PRINT D#
FOR I% = 1 TO 3&: PRINT I%;: NEXT: PRINT
IF 100000 > 32767 THEN PRINT "ok"
IF X < 100000 AND 1D5 > X THEN PRINT "ok2"
WHILE A& > 0: A& = A& \ 3: PRINT A&;: WEND: PRINT
DO: Z# = Z# / 2: LOOP UNTIL Z# < .01#: PRINT Z#
PRINT 1&; 1#; 1!; 1%; -1&; 1.5#; &H7FFFFFFF; &H80000000; &O7&; 1D3; 1E3; 12345678; .12345678
PRINT USINGX&; X& = 0; X# = 0
X% = 5: X = 6
DEF FNW (X AS INTEGER, Y AS STRING) = X \ 2 + LEN(Y)
PRINT FNW(7, "ab"); X%; X

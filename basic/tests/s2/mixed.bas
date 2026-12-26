A% = 7: B% = -2: X = 1.5: Y = -.25
PRINT A% + X; X + A%; A% - X; X - A%; A% * X; X * A%; A% / X; X / A%; A% / B%; B% / A%; 1 / A%; A% / 2; 1 / X; 10 / 4
PRINT A% > X; X > A%; A% = X; X = 1.5; 1.5 = X; X < 2; 2 < X; Y < 0; 0 > Y; -Y; -X; - -X; X >= 1.5; X <= 1.5; X <> 1.5; 1 < 1.5; 2.5 > 2
PRINT NOT X > 1; X > 1 AND Y < 0; X > 1 OR Y > 0; (X > 1) + 1.5; 3 - X; 3 - X * 2; 100000 > X; X < 100000
PRINT 1.5 + 2; 2 + 1.5; 2 - 1.5; 1.5 - 2; 2 * 1.5; 2 / 1.5; 3 / 2
A% = X: PRINT A%;: A% = 2.5: PRINT A%;: A% = 3.5: PRINT A%;: A% = -2.5: PRINT A%;: A% = .5: PRINT A%;: A% = .50001: PRINT A%;: A% = -.7: PRINT A%;: A% = 32767.4: PRINT A%;: A% = -32768.5: PRINT A%;: A% = -32768: PRINT A%
X = 100000: PRINT X;: X = 3.14159265: PRINT X;: X = -2147483648: PRINT X;: X = 1D5: PRINT X;: X = 12345678901: PRINT X;: X = 5%: PRINT X;: X = 1.5E3: PRINT X;: X = .5E-3: PRINT X
IF X THEN PRINT "x"
IF X - X THEN PRINT "no" ELSE PRINT "zero"
IF NOT X = 0 THEN PRINT "not zero"
CONST pi = 3.14159, twopi = 2 * pi, minus = -1.5, lg = 100000, two% = 2, half! = .5, six = 6
R = 2: PRINT pi * R * R; twopi; minus; -minus; half!; half; six * half; two% * half
Z = lg: PRINT Z; lg; -lg
P = .1: Q = .2: SWAP P, Q: PRINT P; Q
DIM D AS SINGLE, E AS INTEGER
D = 1.75: E = D: PRINT D; E; D!
SELECT CASE X * 2000
CASE .9 TO 1.1: PRINT "range"
CASE ELSE: PRINT "other"
END SELECT
SELECT CASE 3
CASE 3.4: PRINT "3.4 matches"
END SELECT
ON 1.6 GOTO 10, 20
10 PRINT "ten"
20 PRINT "twenty"
PRINT 2 * 3 + 4.5 * 2 - 1 / 4; (1 + 2.5) * (3 - 1.5); 1 / 3 * 3; 2 / 3 + 1 / 3

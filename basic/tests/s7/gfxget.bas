' GET and PUT: whole arrays, elements of arrays with two indexes, of arrays made as the program
' runs, of parameters; the errors; what is off the screen; the last point
DEFINT A-Z
DECLARE SUB BOTH (P(), X)
DIM A(30), T(4, 9), L&(12), W&(3, 3), E(20)
ON ERROR GOTO CAUGHT
N = 25: REDIM D(N), M&(2, N)
GET (0, 0)-(3, 3), A: PRINT "a";
SCREEN 1
FOR I = 0 TO 7: PSET (I, I), 1 + I MOD 3: PSET (7 - I, I), 2: NEXT
GET (0, 0)-(7, 7), A: GET (0, 0)-(7, 7), T(1, 2): GET (7, 7)-(0, 0), L&: GET (0, 0)-(7, 7), W&(2, 1)
GET (0, 0)-(7, 7), D: GET (0, 0)-(7, 7), D(12): GET (0, 0)-(7, 7), M&(1, 2)
PUT (20, 0), A, PSET: PUT (30, 0), T(1, 2), PSET: PUT (40, 0), L&, PSET: PUT (50, 0), W&(2, 1), PSET
PUT (60, 0), D, PSET: PUT (70, 0), D(12), PSET: PUT (80, 0), M&(1, 2), PSET
CALL BOTH(A(), 90): CALL BOTH(D(), 100): CALL BOTH(T(), 110)
FOR X = 20 TO 110 STEP 10: C = 0: FOR I = 0 TO 7: C = C * 2 + POINT(X + I, I): NEXT: E(X \ 10) = C: NEXT
GET (0, 0)-(7, 7), D(21)
GET (0, 0)-(7, 7), A(31)
GET (0, 0)-(7, 7), L&(9)
GET (0, 0)-(7, 7), T(4, 9)
GET (-1, 0)-(7, 7), A
GET (0, 7)-(7, -1), A
GET (312, 192)-(327, 207), A: Z = A(2): PUT (313, 100), A
E(13) = A(0): E(14) = A(1): E(15) = POINT(0): E(16) = POINT(1)
A(0) = 0: PUT (0, 0), A
A(0) = 700: PUT (0, 0), A
A(0) = 16: A(1) = -3: PUT (0, 0), A
PUT (0, 0), D(26)
PSET (10, 10): GET STEP(5, 5)-STEP(7, 7), A: PSET STEP(1, 1), 3: E(17) = POINT(23, 23)
PUT STEP(5, 5), A: PSET STEP(1, 1), 3: E(18) = POINT(29, 29)
VIEW (100, 50)-(200, 150): PSET (3, 3), 2: GET (0, 0)-(7, 7), A: VIEW: PUT (0, 100), A, PSET: E(19) = POINT(3, 103)
VIEW (100, 50)-(200, 150): PUT (94, 3), A
VIEW: WINDOW (0, 0)-(10, 10): GET (0, 0)-(.2, .3), A: E(20) = A(0)
SCREEN 0
FOR I = 2 TO 20: PRINT I; E(I): NEXT: PRINT Z
FOR I = 1 TO LEN(R$) STEP 30: PRINT MID$(R$, I, 30); "|": NEXT
END
CAUGHT: R$ = R$ + STR$(ERR): RESUME NEXT
SUB BOTH (P(), X)
  IF X = 110 THEN PUT (X, 0), P(1, 2), PSET ELSE GET (0, 0)-(7, 7), P: PUT (X, 0), P, PSET
END SUB

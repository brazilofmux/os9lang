' an element that is a record goes to a procedure itself, also of an array outside the 64K: who else
' uses it sees the changes, and it can go on, twice, and after an error in there
DEFINT A-Z
TYPE RT
  X AS INTEGER
  N AS STRING * 6
  W AS DOUBLE
END TYPE
DIM SHARED P(3000) AS RT, C(5), DEEP
FOR I = 1 TO 5: P(I * 500).X = I: P(I * 500).N = "p" + STR$(I): NEXT
T P(500), 500: PRINT P(500).X; P(500).N; P(500).W
U P(1000), P(1000), P(1000).X: PRINT P(1000).X; P(1000).W
REC P(1500), 1500: PRINT P(1500).X; P(1500).N; P(1499).X; P(1496).X
ON ERROR GOTO CAUGHT
FOR I = 1 TO 6: FAILS P(2000), I: PRINT P(2000).X; : NEXT: PRINT
ON ERROR GOTO 0
PRINT P(2000).X; P(2000).N: SWAP P(2000), P(2001): PRINT P(2000).X; P(2001).X
GONE P(2500), P(): PRINT P(2500).X; P(2500).N = STRING$(6, 0); P(0).X
FOR I = 0 TO 3000 STEP 500: P(I).X = I + 1: NEXT: C = 0: FOR I = 0 TO 3000 STEP 100: C = C + P(I).X: NEXT: PRINT C
REDIM Q(N TO 2) AS RT: Q(1).X = 5: AGAIN Q(1), Q(): PRINT Q(1).X; UBOUND(Q)
END
CAUGHT: RESUME NEXT
SUB T (R AS RT, K)
  PRINT R.X; R.N; : R.X = R.X + 1: PRINT P(K).X; : P(K).W = 2.5: P(K + 1).X = 3: P(K + 2).X = 4: P(K + 3).X = 5: PRINT R.W: P(K).N = "new"
  PRINT R.N; P(K + 3).X;: SWAP P(K + 3).X, R.X: PRINT R.X; P(K).X; P(K + 3).X
END SUB
SUB U (A AS RT, B AS RT, K)
  A.X = 33: PRINT B.X; P(1000).X; K; : K = 9: B.W = A.X + 1: PRINT P(1000).W
  IF DEEP < 2 THEN DEEP = DEEP + 1: U A, P(1000), B.X: PRINT A.X; B.X; K
END SUB
SUB REC (R AS RT, K)
  R.X = R.X * 2 + 1: IF K > 1495 THEN REC P(K - 1), K - 1
  R.N = STR$(R.X): P(K).X = P(K).X + 1: IF K > 1497 THEN REC R, 0
END SUB
SUB FAILS (R AS RT, I)
  R.X = R.X + 1: IF I > 2 THEN FAILS P(2000), I - 1
  P(2000).X = P(2000).X + 10: IF I < 3 THEN ERROR 70
  R.X = R.X + 100
END SUB
SUB GONE (R AS RT, A() AS RT)
  R.X = 77: ERASE A: PRINT R.X; : R.X = 78: A(0).X = R.X
END SUB
SUB AGAIN (R AS RT, A() AS RT)
  PRINT R.X; UBOUND(A); A(1).X
END SUB

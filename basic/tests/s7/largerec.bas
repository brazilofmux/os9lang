' records and strings of a fixed length in large arrays, and elements that go to procedures
DEFINT I-N
TYPE PT
  X AS INTEGER
  Y AS LONG
  N AS STRING * 5
END TYPE
DIM SHARED P(5000) AS PT, L(9000) AS LONG
DIM F(6000) AS STRING * 7, ONE AS PT, G(3) AS STRING * 7
FOR I = 0 TO 5000 STEP 10: P(I).X = I: P(I).Y = I * 1000&: P(I).N = "n" + STR$(I): NEXT
FOR I = 1 TO 20: P(I).X = I: P(I).Y = I * 1000&: P(I).N = "n" + STR$(I): NEXT
P(4999).X = 4999: P(4999).Y = 4999000: P(4999).N = "n 4999"
N = 0: FOR I = 0 TO 5000 STEP 10: IF P(I).X <> I OR P(I).Y <> I * 1000& THEN N = N + 1
IF RTRIM$(P(I).N) <> LEFT$("n" + STR$(I), 5) THEN N = N + 1
NEXT: PRINT N
FOR I = 0 TO 6000 STEP 3: F(I) = STR$(I): NEXT
PRINT F(1) + F(3000) + F(6000); "|"; F(12) < F(13); F(4000) = F(4000)
P(1) = P(4999): PRINT P(1).X; P(1).Y; P(1).N
ONE = P(77): ONE.X = -1: P(4000) = ONE: PRINT P(4000).X; P(4000).Y; P(4000).N
SWAP P(10), P(3010): PRINT P(10).X; P(3010).X; P(10).N; P(3010).N
SWAP P(30).X, P(P(3030).X).X: PRINT P(30).X; P(3030).X
P(P(5).X + 4990).Y = P(P(6).X).Y + P(P(7).X).Y: PRINT P(4995).Y
SWAP F(1), F(5999): SWAP F(2), G(2): PRINT F(1); F(5999); "["; F(2); "]"; G(2)
A$ = "long string": SWAP A$, F(9): PRINT A$; F(9)
MID$(F(100), 2, 3) = "abc": MID$(P(6).N, 2) = F(4567): PRINT F(100); P(6).N
LSET F(200) = "l": RSET F(201) = "r": PRINT F(200); F(201); "|"
RSET P(8).N = F(1234): PRINT P(8).N; "|"
LSET P(9) = P(2009): PRINT P(9).X; P(9).N
MORE L(8000): MORE L(8000): PRINT L(8000)
MORE P(300).Y: PRINT P(300).Y
TWICE P(4321), F(3333): PRINT P(4321).X; P(4321).Y; P(4321).N; F(3333)
L(5) = PUTIN(5) + PUTIN(6000): PRINT L(5); L(6000); L(8999)
SWAP L(5), L(PUTIN(7) + 5000): PRINT L(5); L(5007)
MID$(F(300), PUTIN(1), 2) = STR$(PUTIN(3)): PRINT F(300); L(1)
READ F(17), P(18).N, P(19).Y: PRINT F(17); P(18).N; P(19).Y
DATA seventeen, xyz, 123456
GOSUB 100: GOSUB 100
END
100 INNER 6000: RETURN
SUB MORE (N AS LONG)
  N = N + 41: L(N MOD 100) = L(8000) + 1: L(200) = 1: L(5200) = 2: L(7200) = 3
END SUB
SUB TWICE (Q AS PT, S$)
  FOR I = 1 TO 5: P(I * 700).X = 0: NEXT
  Q.X = Q.X * 2: Q.Y = Q.Y + 1: Q.N = "<" + Q.N: S$ = S$ + "33"
END SUB
FUNCTION PUTIN (I)
  FOR J = 0 TO 3: L(I + J * 999) = I + J: NEXT: PUTIN = I
END FUNCTION
SUB INNER (N)
  DIM M(N) AS DOUBLE, K(100, 100) AS SINGLE, W(8) AS STRING
  M(0) = M(0) + 1: M(N) = 3: K(100, 100) = 2: K(0, 100) = K(100, 100) + 1: W(3) = "w"
  IF N > 5000 THEN INNER N - 1000
  PRINT M(0); M(N); K(100, 100); K(0, 100); K(99, 99); W(3)
END SUB

' arrays that have no room in the 64K: numbers of all kinds, two and three indexes, what is in them
DEFINT I-N
DIM A(20000), B(9000) AS LONG
DIM D(99, 99) AS DOUBLE, C(-5 TO 5, 20, 2 TO 40)
REDIM S(12000) AS SINGLE
FOR I = 0 TO 20000 STEP 5: A(I) = I XOR 21845: NEXT
FOR I = 0 TO 9000 STEP 4: B(I) = 100000 * I - 7: NEXT
FOR I = 0 TO 12000 STEP 12: S(I) = I / 4: NEXT
FOR I = 0 TO 99 STEP 3: FOR J = 0 TO 99 STEP 7: D(I, J) = I + J / 128: NEXT: NEXT
FOR I = -5 TO 5 STEP 2: FOR J = 0 TO 20: FOR K = 2 TO 40 STEP 2: C(I, J, K) = I * J + K: NEXT: NEXT: NEXT
N = 0: FOR I = 0 TO 20000 STEP 5: IF A(I) <> (I XOR 21845) THEN N = N + 1
NEXT: PRINT N;
N = 0: FOR I = 0 TO 9000 STEP 4: IF B(I) <> 100000 * I - 7 THEN N = N + 1
NEXT: PRINT N;
N = 0: FOR I = 0 TO 12000 STEP 4: IF I MOD 3 THEN IF S(I) <> 0 THEN N = N + 1 ELSE  ELSE IF S(I) <> I / 4 THEN N = N + 1
NEXT: PRINT N;
N = 0: FOR I = 0 TO 99 STEP 3: FOR J = 0 TO 99: X# = 0: IF J MOD 7 = 0 THEN X# = I + J / 128
IF D(I, J) <> X# THEN N = N + 1
NEXT: NEXT: PRINT N;
N = 0: FOR I = -5 TO 5 STEP 2: FOR J = 0 TO 20: FOR K = 2 TO 40: L = 0: IF K MOD 2 = 0 THEN L = I * J + K
IF C(I, J, K) <> L THEN N = N + 1
NEXT: NEXT: NEXT: PRINT N
PRINT LBOUND(C, 1); UBOUND(C, 1); LBOUND(C, 3); UBOUND(C, 3); UBOUND(A); UBOUND(D, 2)
' elements in what an element is stored in, and changed places
A(5) = 7000: A(7000) = 19999: A(19999) = 3
PRINT A(A(A(5))); A(A(5)) + A(5) * 2 - A(A(A(5)))
A(A(A(5))) = A(A(5)) - A(5): PRINT A(19999)
FOR I = 0 TO 10: A(I) = I: A(20000 - I) = -I: NEXT
FOR I = 0 TO 10: SWAP A(I), A(20000 - I): NEXT
FOR I = 0 TO 10: PRINT A(I); A(20000 - I); : NEXT: PRINT
SWAP A(3), A(3): SWAP A(1), A(-A(4)): SWAP A(-A(2)), A(1): PRINT A(1); A(2); A(3); A(4)
SWAP D(3, 7), D(99, 98): SWAP S(300), S(3): SWAP B(1), B(9000): PRINT D(3, 7); D(99, 98); S(300); S(3); B(1); B(9000)
FOR I = 1 TO 5: A(100 + I) = 0: NEXT
FOR I = 1 TO 5: A(100 + I) = A(99 + I) + I: A(100 + I) = A(100 + I) * 2: NEXT
FOR I = 1 TO 5: PRINT A(100 + I); : NEXT: PRINT
' sorted
R& = 12345: FOR I = 1 TO 100: R& = (R& * 137 + 29) MOD 30011: A(I * 90) = R&: NEXT
G = 100
WHILE G > 0
  FOR I = G + 1 TO 100: J = I - G
    DO WHILE J > 0
      IF A(J * 90) <= A((J + G) * 90) THEN EXIT DO
      SWAP A(J * 90), A((J + G) * 90): J = J - G
    LOOP
  NEXT: G = G \ 2
WEND
N = 0: T& = 0: FOR I = 1 TO 100: T& = (T& * 3 + A(I * 90)) MOD 1000003: IF I > 1 THEN IF A(I * 90) < A(I * 90 - 90) THEN N = N + 1
NEXT: PRINT N; T&
READ A(12000), S(7), B(4), D(1, 1): PRINT A(12000); S(7); B(4); D(1, 1)
DATA 12, 2.5, -70000, 1.25
ERASE S: REDIM S(9000) AS SINGLE: N = 0: FOR I = 0 TO 9000 STEP 9: IF S(I) <> 0 THEN N = N + 1
NEXT: PRINT N; UBOUND(S)
ERASE A: PRINT A(5); A(20000); A(12000): A(20000) = 4: PRINT A(20000)
FOR I = 1 TO 3: DIM Q(15000) AS LONG: Q(I * 5000) = I: NEXT: PRINT Q(5000) + Q(10000) + Q(15000)

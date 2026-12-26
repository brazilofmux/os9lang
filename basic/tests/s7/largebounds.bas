' large arrays: what their bounds and indexes can be, and what is refused
DEFINT I-N
ON ERROR GOTO CAUGHT
DIM A(-10000 TO 10000) AS LONG, K(16000)
S = 1: A(-10001) = 1: S = 2: A(10001) = 1: S = 3: X = A(-10001): S = 4: X = A(32767): S = 5: X = K(-1)
S = 6: A(-10000) = 5: A(10000) = 6: K(0) = 7: K(16000) = 8: PRINT A(-10000); A(10000); K(0); K(16000)
N = 90: S = 7: REDIM C(N, N, 4): C(90, 90, 4) = 1.5: C(0, 0, 0) = 2.5: S = 8: C(91, 0, 0) = 1
S = 9: C(0, 91, 0) = 1: S = 10: C(0, 0, 5) = 1: S = 11: C(0, 0, -1) = 1: PRINT C(90, 90, 4); C(0, 0, 0); C(89, 90, 4)
S = 12: REDIM C(N, N, 6): PRINT C(90, 90, 4); C(0, 0, 0); UBOUND(C, 3)
S = 13: N = 20000: REDIM Z(N, N, 1): S = 15: REDIM Z(N, N, N)
S = 16: ERASE C: M = 181: DIM EE(M, M) AS INTEGER, F(1, M, M) AS INTEGER: EE(M, M) = 1: EE(0, 1) = 2: EE(1, 0) = 3: F(1, M, M) = 4: F(1, 0, 0) = 5
PRINT EE(M, M); EE(0, 1); EE(1, 0); F(1, M, M); F(1, 0, 0); F(0, M, M)
S = 17: ERASE F: FOR I = 1 TO 2: DIM W(M, M) AS INTEGER: NEXT
S = 18: ERASE EE: PRINT EE(1, 1)
S = 20: ERASE W: REDIM EE(M + M, M) AS INTEGER: EE(M, M) = 9: PRINT EE(M, M); EE(0, 0)
CLR A(): PRINT A(-10000); A(10000): A(3) = 3: PRINT A(3)
ALL A(), EE(): PRINT A(-10000); A(9999); EE(3, 4)
PRINT E$
END
CAUGHT: E$ = E$ + STR$(S) + ":" + LTRIM$(STR$(ERR)): RESUME NEXT
SUB CLR (P() AS LONG)
  ERASE P
END SUB
SUB ALL (P() AS LONG, Q() AS INTEGER)
  FOR I = LBOUND(P) TO UBOUND(P) STEP 13: P(I) = I: NEXT: P(9999) = 1
  FOR I = 0 TO UBOUND(Q, 2): Q(3, I) = Q(3, I) + I * 2: NEXT: SWAP Q(3, 4), Q(3, 5)
END SUB

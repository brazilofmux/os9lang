' the string space packed many times
DIM W$(20)
FOR I% = 1 TO 20: W$(I%) = STRING$(I% * 30, 64 + I%): NEXT
FOR J% = 1 TO 60
  FOR I% = 1 TO 20
    W$(I%) = MID$(W$(I%), 2) + LEFT$(W$(I%), 1)
    IF J% MOD 7 = 0 THEN W$(I%) = W$(I%) + "+"
  NEXT
  K% = J% MOD 20 + 1: L% = J% * 7 MOD 20 + 1: SWAP W$(K%), W$(L%)
NEXT
T% = 0
FOR I% = 1 TO 20: PRINT LEN(W$(I%)); LEFT$(W$(I%), 1); INSTR(W$(I%), "+");: NEXT: PRINT
ERASE W$: PRINT LEN(W$(3))
A$ = "": FOR I% = 1 TO 2000: A$ = A$ + CHR$(48 + I% MOD 10): NEXT
PRINT LEN(A$); RIGHT$(A$, 12); MID$(A$, 1000, 5)

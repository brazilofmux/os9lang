OPTION BASE 1
DIM A%(10), B(3, 4), C$(5), D%(-2 TO 2, 3), E(2, 3, 4) AS INTEGER
FOR I% = 1 TO 10: A%(I%) = I% * I%: NEXT
FOR I% = 1 TO 10: PRINT A%(I%);: NEXT: PRINT
FOR I% = 1 TO 3: FOR J% = 1 TO 4: B(I%, J%) = I% + J% / 10: NEXT J%, I%
FOR I% = 1 TO 3: FOR J% = 1 TO 4: PRINT B(I%, J%);: NEXT: PRINT : NEXT
FOR I% = -2 TO 2: FOR J% = 1 TO 3: D%(I%, J%) = I% * 10 + J%: NEXT: NEXT
S% = 0: FOR I% = -2 TO 2: FOR J% = 1 TO 3: PRINT D%(I%, J%);: NEXT: NEXT: PRINT
E(2, 3, 4) = 7: E(1, 1, 1) = 3: PRINT E(2, 3, 4) + E(1, 1, 1) + E(1, 2, 3)
C$(1) = "one": C$(2) = C$(1) + "two": SWAP C$(1), C$(2): PRINT C$(1); C$(2); C$(3); "."
SWAP A%(1), A%(2): PRINT A%(1); A%(2): SWAP B(1, 1), B(3, 4): PRINT B(1, 1); B(3, 4)
Q(5) = 2.5: PRINT Q(5); Q(6); LBOUND(Q); UBOUND(Q)
PRINT LBOUND(A%); UBOUND(A%); LBOUND(D%, 1); UBOUND(D%, 2)
A = 5: DIM A(3): A(1) = 6: PRINT A; A(1)
A%(A%(2)) = 99: PRINT A%(1)
N% = 6: DIM R(N%), T$(2 TO N%, 3), U%(N% + 1)
FOR I% = 1 TO N%: R(I%) = I% / 4: U%(I%) = -I%: NEXT
FOR I% = 1 TO N%: PRINT R(I%); U%(I%);: NEXT: PRINT
T$(2, 1) = "a": T$(6, 3) = "z": T$(4, 2) = T$(2, 1) + T$(6, 3): PRINT T$(4, 2); T$(5, 1); "."
PRINT LBOUND(T$); UBOUND(T$); LBOUND(T$, 2); UBOUND(T$, 2); UBOUND(R)
ERASE A%: PRINT A%(3)
REDIM Z(5): Z(5) = 5: PRINT Z(5); UBOUND(Z)
REDIM Z(N% * 2): PRINT Z(5); UBOUND(Z): Z(12) = 12: PRINT Z(12)
REDIM Y$(3): Y$(2) = "why": PRINT Y$(2): REDIM Y$(8): PRINT Y$(2); "."; UBOUND(Y$)
FOR K% = 1 TO 50: REDIM Z(K% * 10): Z(K% * 10) = K%: REDIM Y$(K%): Y$(K%) = STRING$(K%, "y"): NEXT
PRINT UBOUND(Z); Z(500); Y$(50); Y$(49); "."

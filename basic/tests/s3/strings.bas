A$ = "Hello": B$ = A$ + ", " + "world"
PRINT B$; LEN(B$); LEN(""); ASC(A$)
PRINT LEFT$(B$, 5); "|"; RIGHT$(B$, 5); "|"; MID$(B$, 4, 3); "|"; MID$(B$, 8); "|"
PRINT LEFT$(B$, 0); "|"; LEFT$(B$, 99); "|"; RIGHT$(B$, 99); "|"; MID$(B$, 99); "|"; MID$(B$, 5, 0); "|"
PRINT INSTR(B$, "o"); INSTR(6, B$, "o"); INSTR(B$, "xyz"); INSTR(B$, ""); INSTR(3, B$, "")
PRINT UCASE$(B$); LCASE$(B$); "["; LTRIM$("  ab "); "]["; RTRIM$(" ab  "); "]["; LTRIM$("   "); "]"
PRINT STRING$(5, "*"); STRING$(3, 65); SPACE$(4); "x"; CHR$(66)
PRINT STR$(12); STR$(-7); STR$(1.5); STR$(-.25); STR$(1E+10)
PRINT VAL("12"); VAL(" -3.5xyz"); VAL("1e3"); VAL("abc"); VAL(""); VAL("&HFF"); VAL("&O17"); VAL(".5"); VAL("1 2")
PRINT HEX$(255); " "; HEX$(-1); " "; OCT$(8); " "; HEX$(0); " "; OCT$(-1)
IF A$ < B$ THEN PRINT "less" ELSE PRINT "not less"
IF A$ = "Hello" THEN PRINT "same"
IF "a" > "B" AND "ab" > "a" AND "" < "a" THEN PRINT "order"
PRINT "a" = "a"; "a" <> "a"; "b" >= "a"; "a" <= "A"
C$ = "": FOR I% = 1 TO 10: C$ = C$ + CHR$(64 + I%): NEXT: PRINT C$
MID$(C$, 3, 2) = "xyz": PRINT C$: MID$(C$, 9) = "12345": PRINT C$
SWAP A$, C$: PRINT A$; " "; C$
D$ = D$ + "z": PRINT D$; LEN(E$)
CONST K$ = "constant"
PRINT K$; LEN(K$)
SELECT CASE A$
CASE "A" TO "B": PRINT "range"
CASE ELSE: PRINT "else"
END SELECT
SELECT CASE LEFT$(C$, 2)
CASE "xx", "He": PRINT "He"
END SELECT
DIM S AS STRING
S = "typed": PRINT S
DEFSTR N
N = "defstr": PRINT N; LEN(N)
A$ = "x": A$ = A$ + A$ + A$: A$ = A$ + (A$ + "-" + (A$ + "=")): PRINT A$
A$ = A$: PRINT A$
A$ = MID$(A$, 2, 5): PRINT A$
PRINT "tab"; TAB(10); "x"; SPC(3); "y", "z"

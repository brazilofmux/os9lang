10 IF X > 0 THEN SCREEN 7
20 OPEN "o", #1, "one.x": PRINT #1, "first": WRITE #1, "second", 5: PRINT #1, USING "&!"; "third"; "fourth": CLOSE
30 OPEN "one.x" FOR INPUT AS #1: LINE INPUT #1, A$: INPUT #1, B$, N: LINE INPUT #1, C$: CLOSE: PRINT A$; B$; N; C$
40 NAME "one.x" AS "two.x"
50 PRINT USING "<&> \ \ !"; "abc"; "defg"; "hij"
60 OPEN "r", 1, "rnd.x", 8: FIELD #1, 4 AS C$, 4 AS D$: LSET C$ = "ab": RSET D$ = "cd": PUT #1, 1: LSET C$ = "zz": GET #1, 1: PRINT C$; "|"; D$; "|": CLOSE
70 OPEN "two.x" FOR INPUT AS #1: PRINT INPUT$(3, #1); LOF(1) > 5: CLOSE: KILL "two.x": KILL "rnd.x"
80 PRINT USING "in " + "### &"; 12; "x" + "y": D# = 1 / 3#: PRINT D#; "end"
90 PRINT USING "& ##.## &"; "a"; D#; "b": E$ = "var": PRINT USING "&,"; E$; "c"; E$ + "d"

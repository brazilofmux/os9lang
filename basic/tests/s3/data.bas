10 DATA 1, 2.5, three, " four, five ", -6, 31
20 READ A%, B, C$, D$, E, F%
30 PRINT A%; B; C$; D$; E; F%
40 RESTORE 100
50 READ X$: PRINT X$; "|"; : IF X$ <> "end" THEN 50
60 PRINT
70 RESTORE: READ Q: PRINT Q
80 RESTORE 110: DIM M(3): FOR I = 1 TO 3: READ M(I): NEXT: PRINT M(1); M(2); M(3)
100 DATA alpha beta , gamma,, "q" , end
110 DATA 1e2,-.5,7: PRINT "after data"
READ LAST$: PRINT LAST$
DATA "the last"

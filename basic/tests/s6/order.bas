DEFINT A-Z
TYPE t: a AS INTEGER: s AS STRING * 3: d AS DOUBLE: END TYPE
DIM SHARED i, v(5), w(5) AS t, s$(5), d#(5), l&(5), f!(5), r AS t
i = 1: v(i) = bump(7): PRINT v(1); v(2)
i = 1: w(i).a = bump(7): PRINT w(1).a; w(2).a
i = 1: w(i).d = bump(7): PRINT w(1).d; w(2).d
i = 1: w(i).s = STR$(bump(7)): PRINT w(1).s; "|"; w(2).s
i = 1: s$(i) = STR$(bump(7)): PRINT s$(1); "|"; s$(2)
i = 1: d#(i) = bump(7): PRINT d#(1); d#(2)
i = 1: l&(i) = bump(7): PRINT l&(1); l&(2)
i = 1: f!(i) = bump(7): PRINT f!(1); f!(2)
r.a = 9: i = 1: w(i) = r: PRINT w(1).a
i = 1: v(bump(1)) = i: PRINT v(1); v(2)
i = 1: v(i + bump(1)) = bump(4) + i: PRINT v(1); v(2); v(3); v(4); v(5)
DIM SHARED t$: t$ = "old": i = 1
s$(chg(3)) = t$: PRINT s$(3); t$
t$ = "old": w(chg(2)).s = t$: PRINT w(2).s; t$
w(1).a = 11: w(3).a = 33: i = 1: w(i) = w(bump(3)): PRINT w(1).a; w(2).a
i = 1: s$(i) = "lit" + STR$(bump(2)) + "end": PRINT s$(1); "|"; s$(2)
i = 1: IF i = 1 THEN v(i) = bump(5) * 2 ELSE v(i) = bump(6)
PRINT v(1); v(2)
FUNCTION bump (x)
i = i + 1: bump = x
END FUNCTION
FUNCTION chg (x)
t$ = "new" + t$: chg = x
END FUNCTION

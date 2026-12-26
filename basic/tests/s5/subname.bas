' names: SHARED, CONST, one name for a variable, an array and a FUNCTION's parameter
DIM SHARED tot AS LONG, nm AS STRING, tab1(3) AS INTEGER
CONST k% = 7, big# = 1.5#, w$ = "main"
DIM z AS DOUBLE, arr(2) AS LONG
v = 3: v$ = "vs": z = .1: arr(1) = 70000
s1: s1: PRINT v; v$; z; arr(1); tot; nm; tab1(2); unseen
s2 (3): s2 4
PRINT F(1); F(2) + F(3) * 2; G$; LEN(G$ + G$); H
CALL s3
CALL s2(5): CALL s2((v)): s4 v, (v), v + 1
PRINT v
SUB s1
  SHARED v, v$, z AS DOUBLE, arr() AS LONG, late
  v = v * 2: v$ = v$ + "!": z = z * 3: arr(1) = arr(1) + 1: tot = tot + 40000
  nm = nm + "n": tab1(2) = tab1(2) + 1: unseen = 5: late = late + 1: PRINT late; k%; w$
END SUB
SUB s2 (n AS INTEGER)
  CONST w$ = "own", q = 2.5
  PRINT n * q; w$; big#
END SUB
FUNCTION F (x)
  F = x * k%
  IF x = 2 THEN F = F(1) + 100
END FUNCTION
FUNCTION G$
  G$ = w$ + nm
END FUNCTION
FUNCTION H
  SHARED late
  H = late
END FUNCTION
SUB s3 STATIC
  c = c + 1: PRINT "s3"; c
  IF c < 3 THEN s3
END SUB
SUB s4 (a, b, c)
  a = a + 1: b = b + 1: c = c + 1: PRINT a; b; c
END SUB

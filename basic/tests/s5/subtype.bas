' values of each type: parameters, elements, results, recursion
DIM a%(3), b&(3), c!(3), d#(3), e$(3)
n = 3
DIM ra%(n), rb&(n), rc!(n), rd#(n), re$(1 TO n)
i% = 1: l& = 70000: s! = 1.5: d# = 1 / 3: t$ = "x"
all i%, l&, s!, d#, t$: PRINT i%; l&; s!; d#; t$
all 1, 2, 3, 4, "five"
all i% + 1, l& * 2, s! / 4, d# / 3, t$ + "y"
all (i%), (l&), (s!), (d#), (t$): PRINT i%; l&; s!; d#; t$
a%(1) = 5: b&(2) = 99999: c!(3) = .1: d#(0) = .1#: e$(1) = "el"
all a%(1), b&(2), c!(3), d#(0), e$(1)
PRINT a%(1); b&(2); c!(3); d#(0); e$(1)
all ra%(n), rb&(n), rc!(n), rd#(n), re$(n)
PRINT ra%(3); rb&(3); rc!(3); rd#(3); re$(3)
PRINT fi%(4); fl&(10); fs!(3); fd#(3); fx$(5)
PRINT fi%(a%(1)); a%(1); fl&(12) + fl&(3); fs!(fs!(2)); fd#(2) / fd#(3); fx$(2) + fx$(3)
PRINT fib(12); ack(2, 3)
x = 7: CALL three(x, x, (x)): PRINT x
swp e$(0), e$(1): PRINT e$(0); "|"; e$(1)
swp re$(1), re$(3): PRINT re$(1); "|"; re$(3)
i% = 3: PRINT fi%(i%) * 2 - fi%(2) + i%; 100 - fi%(4); -fs!(2); 1 / fd#(2)
IF fx$(2) = "**" AND fi%(3) = 6 THEN PRINT "yes"
SUB all (i%, l&, s!, d#, t$)
  PRINT i%; l&; s!; d#; t$
  i% = i% + 1: l& = l& + 100000: s! = s! * 2: d# = d# + 1: t$ = t$ + "+"
END SUB
FUNCTION fi% (n%)
  IF n% <= 1 THEN fi% = 1 ELSE fi% = n% * fi%(n% - 1)
END FUNCTION
FUNCTION fl& (n&)
  IF n& <= 1 THEN fl& = 1 ELSE fl& = n& * fl&(n& - 1)
END FUNCTION
FUNCTION fs! (n!)
  IF n! <= 0 THEN fs! = .5 ELSE fs! = n! + fs!(n! - .5) / 2
END FUNCTION
FUNCTION fd# (n#)
  IF n# <= 0 THEN fd# = 1 ELSE fd# = n# / 3 + fd#(n# - 1)
END FUNCTION
FUNCTION fx$ (n%)
  IF n% > 0 THEN fx$ = "*" + fx$(n% - 1)
END FUNCTION
FUNCTION fib (n)
  IF n < 2 THEN fib = n ELSE fib = fib(n - 1) + fib(n - 2)
END FUNCTION
FUNCTION ack (m, n)
  IF m = 0 THEN ack = n + 1: EXIT FUNCTION
  IF n = 0 THEN ack = ack(m - 1, 1): EXIT FUNCTION
  ack = ack(m - 1, ack(m, n - 1))
END FUNCTION
SUB three (a, b, c)
  a = a + 1: b = b * 2: c = 0
END SUB
SUB swp (a$, b$)
  SWAP a$, b$
END SUB

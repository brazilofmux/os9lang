' ON ERROR: out of procedures, and what they had is given back; handlers that call
DIM SHARED depth, t$, tries, bad
DIM k(3)
k(1) = 5: t$ = "main"
ON ERROR GOTO bail
' many times, so that anything that was lost would be missed
FOR n = 1 TO 60
  w$ = "w" + STR$(n)
  k$ = left3$(w$ + "abc") + nest$(3, w$)
  PRINT "never"
back:
NEXT
PRINT n; depth; w$; "|"; k$; "|"; t$
' in the middle of an expression with strings waiting
ON ERROR GOTO mend
PRINT "a" + STR$(half(0)) + "b" + STR$(half(3)) + left3$("xyzzy")
bad = 0: PRINT 1 + half(bad); bad
v = add(add(1, 2), half(0) + add(3, 4)): PRINT v
s = k(half(0) + 2): PRINT s
GOSUB sb
' FOR and SELECT go on
FOR i = 1 TO 3
  SELECT CASE i
  CASE 2: PRINT "two"; 1 / 0; "never"
    PRINT "on"
  CASE ELSE: PRINT "i"; i
  END SELECT
NEXT
again = 0
retry: again = again + 1: IF again < 3 THEN ERROR 100 + again
ON ERROR GOTO 0
PRINT ERR; "end"
READ q%, r$: PRINT q%; r$
ON ERROR GOTO rd
READ q%: PRINT "q"; q%
READ l&, d#: PRINT l&; d#
READ q%: PRINT q%
IF 0 THEN
more: PRINT "more"
END IF
PRINT "done": ERROR 77
bail: depth = depth + 1: RESUME back
mend: tries = tries + 1
PRINT "<"; ERR; tries; add(tries, 1); t2$("h"); ">";
IF ERR > 100 THEN RESUME retry
IF ERR = 11 AND bad = 0 THEN bad = 1
RESUME NEXT
rd: PRINT "rd"; ERR; : IF ERR = 4 THEN RESUME more
READ z$: PRINT "["; z$; "]"; : RESUME
DATA 7, "text", abc, 12, 1e20, 123456, 1.5, 99999
sb: PRINT "sb": x = 1 / 0: PRINT "sb2": RETURN
FUNCTION nest$ (n, s$)
  DIM a$(n), b(10 * n), c$(2)
  FOR i = 1 TO n: a$(i) = s$ + STR$(i): NEXT: c$(1) = "local" + s$
  l$ = c$(1) + a$(1): t$ = l$
  GOSUB inner
  EXIT FUNCTION
inner: IF n = 1 THEN PRINT MID$("x", 0) ELSE nest$ = l$ + nest$(n - 1, l$)
  RETURN
END FUNCTION
FUNCTION left3$ (s$)
  left3$ = LEFT$(s$, 3)
END FUNCTION
FUNCTION t2$ (s$)
  t2$ = s$ + s$
END FUNCTION
FUNCTION half (x)
  half = -1
  y = 8 / x
  half = x / 2
END FUNCTION
FUNCTION add (x, y)
  add = x + y
END FUNCTION

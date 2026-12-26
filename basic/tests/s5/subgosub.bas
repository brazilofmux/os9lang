' GOSUB in procedures, ON GOSUB, EXIT from a routine and from blocks; DEF FN of lines
pick 1: pick 2: pick 3
walk 3
bail: PRINT "after"
PRINT sel$(1); sel$(7); sel$(12); sel$(99)
DEF FNfac# (n)
  p# = 1
  FOR i = 2 TO n: p# = p# * i: NEXT
  FNfac# = p#
END DEF
PRINT FNfac#(10); FNfac#(3); i; p#
DEF FNpad$ (a$, n AS INTEGER)
  IF LEN(a$) >= n THEN FNpad$ = a$: EXIT DEF
  GOSUB more
  EXIT DEF
more: FNpad$ = a$ + STRING$(n - LEN(a$), "."): RETURN
END DEF
PRINT FNpad$("ab", 5); FNpad$("abcdef", 3); FNpad$("", 2)
DEF FNsq (x) = x * x
DEF FN cube (x) = x * FN sq(x)
PRINT FNcube(3); useit(4); FNsq(FNsq(2)) + FNsq(3)
100 GOTO 200
SUB pick (k)
  ON k GOSUB one, two
  PRINT " picked"; k: EXIT SUB
one: PRINT "one"; : RETURN
two: PRINT "two"; : RETURN
END SUB
SUB walk (n)
  IF n = 0 THEN EXIT SUB
  GOSUB show: walk n - 1: PRINT "back"; n: EXIT SUB
show: PRINT "step"; n; : RETURN
END SUB
SUB bail
  GOSUB away: PRINT "no"
away: FOR i = 1 TO 5: DO: IF i = 2 THEN PRINT "bail"; i: EXIT SUB
  LOOP UNTIL i > 0
  NEXT
END SUB
FUNCTION sel$ (n)
  SELECT CASE n
    CASE 1: sel$ = "one ": EXIT FUNCTION
    CASE 2 TO 9: sel$ = "few "
    CASE IS < 20: r$ = "some ": GOSUB putit
    CASE ELSE: sel$ = "many"
  END SELECT
  EXIT FUNCTION
putit: sel$ = r$: RETURN
END FUNCTION
FUNCTION useit (x)
  useit = FNcube(x) + 1
END FUNCTION
200 PRINT "end"

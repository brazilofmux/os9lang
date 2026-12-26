' 1500 times out of two procedures with strings and arrays; nothing may be left behind
DEFINT A-Z
DIM SHARED n
ON ERROR GOTO h
again: n = n + 1
IF n <= 1500 THEN PRINT outer$("x" + STR$(n)); "never"
ON ERROR GOTO 0
DIM big$(200)
FOR i = 1 TO 200: big$(i) = STRING$(60, 65 + i MOD 26): NEXT
PRINT n; LEN(big$(200)); big$(7)
END
h: IF ERR <> 11 THEN PRINT "error"; ERR: END
RESUME again
FUNCTION outer$ (s$)
  DIM a$(n MOD 7 + 1), k(100)
  a$(1) = s$ + "outer": l$ = a$(1) + s$
  outer$ = l$ + inner$(l$ + "y")
END FUNCTION
FUNCTION inner$ (s$)
  DIM b$(3), f AS STRING * 9
  b$(n MOD 4) = s$ + s$: f = s$
  GOSUB deeper
  EXIT FUNCTION
deeper: inner$ = b$(1) + STR$(1 \ (n - n))
  RETURN
END FUNCTION

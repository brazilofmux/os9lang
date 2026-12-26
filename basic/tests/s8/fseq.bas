' long lines and strings, buffers' ends, CR LF
DEFINT A-Z
OPEN "big" FOR OUTPUT AS #1
FOR i = 1 TO 40: PRINT #1, STRING$(i * 7, 64 + i MOD 26); i: NEXT
a$ = STRING$(5000, "q"): PRINT #1, a$: PRINT #1, "after"
PRINT LOF(1); LOC(1); SEEK(1)
CLOSE
OPEN "big" FOR INPUT AS #1
FOR i = 1 TO 40: LINE INPUT #1, l$: IF LEN(l$) <> 7 * i + 4 + (i < 10) THEN PRINT i; LEN(l$); l$
NEXT
LINE INPUT #1, b$: PRINT LEN(b$); b$ = a$; : LINE INPUT #1, b$: PRINT b$; EOF(1)
ON ERROR GOTO h
LINE INPUT #1, b$
SEEK #1, 2: PRINT INPUT$(10, 1); LOC(1); SEEK(1): SEEK #1, 6000: PRINT INPUT$(3, 1); SEEK(1)
CLOSE
' two files at once, a file in a procedure called from PRINT #
OPEN "one" FOR OUTPUT AS #1: OPEN "two" FOR OUTPUT AS #2
FOR i = 1 TO 200: PRINT #1, i;: PRINT #2, i * 2: PRINT #1, f(i); "|";: NEXT
CLOSE
show "one": show "two"
' APPEND many times
FOR i = 1 TO 20: OPEN "app" FOR APPEND AS #i: PRINT #i, i; : CLOSE #i: NEXT
show "app"
OPEN "app" FOR INPUT AS #5: n = 0: s = 0
WHILE NOT EOF(5): INPUT #5, k: n = n + 1: s = s + k: WEND: PRINT n; s: CLOSE
FOR i = 1 TO 12: OPEN "qz" + LTRIM$(STR$(i)) FOR OUTPUT AS #i: PRINT i; FREEFILE: NEXT
RESET
KILL "qz*"
FILES "qz*"
END
h: PRINT "<"; ERR; ">"; : RESUME NEXT
FUNCTION f (x)
  PRINT #2, "f"; x; : IF x MOD 100 = 0 THEN PRINT "f is here"
  f = -x
END FUNCTION
SUB show (n$)
  OPEN n$ FOR INPUT AS #9: h& = 0: c& = 0
  WHILE NOT EOF(9): c$ = INPUT$(1, 9): c& = c& + 1: IF ASC(c$) >= 32 THEN h& = (h& * 7 + ASC(c$)) MOD 1000003
  WEND: PRINT n$; c&; h&: CLOSE #9
END SUB

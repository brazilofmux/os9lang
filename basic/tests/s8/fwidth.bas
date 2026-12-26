' WIDTH #, input to fixed strings and elements, LPRINT without a printer, a full disk
DEFINT A-Z
TYPE t
  s AS STRING * 4
  n AS LONG
END TYPE
DIM f AS STRING * 6, r(2) AS t, e$(2)
OPEN "w" FOR OUTPUT AS #1
WIDTH #1, 20
PRINT #1, STRING$(45, "a"); "b": PRINT #1, "0123456789"; "0123456789"; "x": PRINT #1, 1; 2; 30000; -30000; 5
PRINT #1, "one", "two": PRINT #1, TAB(25); "t"
WIDTH #1, 255: PRINT #1, STRING$(300, "c")
CLOSE
OPEN "w" FOR INPUT AS #1: WHILE NOT EOF(1): LINE INPUT #1, a$: PRINT LEN(a$); LEFT$(a$, 30); "|": WEND: CLOSE
OPEN "w" FOR OUTPUT AS #1: PRINT #1, "longer than six": PRINT #1, "ab": PRINT #1, "quite long, 70000": PRINT #1, "x , "; CHR$(34); " y, "; CHR$(34): CLOSE
OPEN "w" FOR INPUT AS #1: LINE INPUT #1, f: PRINT f; "|": LINE INPUT #1, f: PRINT f; "|"
INPUT #1, r(2).s, r(2).n: PRINT r(2).s; "|"; r(2).n: INPUT #1, e$(1), e$(2): PRINT e$(1); "|"; e$(2); "|": CLOSE
ON ERROR GOTO h
LPRINT "to the printer": PRINT "after"
WIDTH #1, 5: WIDTH #1, 0: KILL "w"
b$ = STRING$(8000, "z"): n = 0
FOR k = 1 TO 200
  OPEN "full" + LTRIM$(STR$(k)) FOR OUTPUT AS #2: full = 0
  PRINT #2, b$; b$; b$; b$; : IF full THEN EXIT FOR
  CLOSE #2: IF full THEN EXIT FOR
NEXT
PRINT "full"; k > 5: CLOSE #2: KILL "full*": PRINT "gone"
OPEN "ok" FOR OUTPUT AS #1: PRINT #1, "fine": CLOSE : OPEN "ok" FOR INPUT AS #1: INPUT #1, a$: PRINT a$: CLOSE : KILL "ok"
END
h: IF full = 0 THEN PRINT "<"; ERR; ">"
IF ERR = 61 THEN full = -1
RESUME NEXT

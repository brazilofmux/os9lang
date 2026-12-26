' names, folders, errors in the middle of things
ON ERROR GOTO h
MKDIR "sub": MKDIR "sub": CHDIR "sub"
OPEN "a.dat" FOR OUTPUT AS #1: PRINT #1, "one": CLOSE
OPEN "b.dat" FOR OUTPUT AS #1: PRINT #1, "two": CLOSE
OPEN "c" FOR OUTPUT AS #1: PRINT #1, "three": CLOSE
NAME "a.dat" AS "longer.name.of.it": NAME "b.dat" AS "c": NAME "x" AS "y"
GOSUB sh
KILL "*.dat": GOSUB sh
CHDIR "..": MKDIR "sub2": NAME "sub/longer.name.of.it" AS "sub2/n": NAME "sub/c" AS "here"
OPEN "sub2/n" FOR INPUT AS #1: LINE INPUT #1, a$: PRINT a$: CLOSE
OPEN "here" FOR INPUT AS #1: LINE INPUT #1, a$: PRINT a$: KILL "here": NAME "here" AS "there": CLOSE
RMDIR "sub2": KILL "sub2/n": RMDIR "sub2": RMDIR "sub": RMDIR "sub"
KILL "here": KILL "here"
' what is written before an error stays, and the output is the screen again
OPEN "e1" FOR OUTPUT AS #1
PRINT #1, "a"; 1; 1 / zero; "b"
PRINT "screen"
PRINT #1, "c"; f$(1); "d"
CLOSE : OPEN "e1" FOR INPUT AS #1
WHILE NOT EOF(1): LINE INPUT #1, a$: PRINT "["; a$; "]": WEND
INPUT #1, q: CLOSE
INPUT #1, q
OPEN "e1" FOR OUTPUT AS #1: PRINT #1, "99999,x,1e39,7": CLOSE
OPEN "e1" FOR INPUT AS #1: i% = 5: s = 6
INPUT #1, i%, a$: PRINT i%; a$: INPUT #1, a$: PRINT a$: INPUT #1, s: PRINT s: CLOSE
OPEN "R", #1, "e1", 8: FIELD #1, 8 AS w$: PRINT #1, "123456789": PRINT w$: FIELD #1, 9 AS w$: FIELD #1, -1 AS w$
r% = 7: GET #1, 1, r%: LSET w$ = "a,b,c": INPUT #1, a$, b$, c$: PRINT a$; b$; c$
CLOSE : KILL "e1"
OPEN "t" FOR OUTPUT AS #1: INPUT #1, a$: LINE INPUT #1, a$: PRINT INPUT$(1, 1); EOF(1): CLOSE
OPEN "t" FOR INPUT AS #1: PRINT #1, "x": WRITE #1, "x": PUT #1, 1, i%: CLOSE : KILL "t"
PRINT LOF(3); LOC(3); SEEK(3): SEEK #3, 1: CLOSE #3: GET #3: FIELD #3, 1 AS a$
END
sh: s$ = "": OPEN "c" FOR INPUT AS #1: LINE INPUT #1, a$: PRINT a$: CLOSE : RETURN
h: PRINT "<"; ERR; ">"; : RESUME NEXT
FUNCTION f$ (x)
  ERROR 77: f$ = "f"
END FUNCTION

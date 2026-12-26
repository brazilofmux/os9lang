' The first program: bc hello, then brun hello
LINE INPUT "What is your name? "; n$
IF n$ = "" THEN n$ = "nobody"
PRINT "Hello, "; n$; "!"
PRINT "Backwards that is ";
FOR i = LEN(n$) TO 1 STEP -1
   PRINT MID$(n$, i, 1);
NEXT
PRINT "."

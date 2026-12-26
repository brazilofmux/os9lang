DECLARE FUNCTION f! (x!)
OPEN "u" FOR OUTPUT AS #1
FOR i = 1 TO 3: PRINT #1, USING "\   \ ###.## & |"; "row" + STR$(i); f(CSNG(i)); g$(CSNG(i)): NEXT
l& = 123456789: PRINT #1, USING "###,###,### ##.#^^^^"; l&; l&: PRINT #1, USING "+#.##"; i; -2
CLOSE : OPEN "u" FOR INPUT AS #1: WHILE NOT EOF(1): LINE INPUT #1, a$: PRINT a$: WEND: CLOSE : KILL "u"
PRINT USING STRING$(30, "x") + "## " + STRING$(30, "y"); 1; 2
PRINT USING "_"; 5
END
FUNCTION f (x)
  PRINT USING "in f #"; x: f = x / 3
END FUNCTION
FUNCTION g$ (x)
  PRINT #1, USING "<&>"; "g"; : g$ = STRING$(x, "g")
END FUNCTION

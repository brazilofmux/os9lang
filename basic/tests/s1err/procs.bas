SUB a (x, y%)
END SUB
a 1
a 1, 2, 3
a z&, 2
a w, q
CALL nosuch(1)
a 1, "s"
PRINT f$(3)
END SUB
EXIT SUB
SUB b
SUB c
SHARED m()
GOTO out
END SUB
out:
FOR i = 1 TO 2
SUB d
END SUB
NEXT
FUNCTION f$ (k AS INTEGER)
f$ = "x"
SUB a
SUB e (p, p)
IF 1 THEN

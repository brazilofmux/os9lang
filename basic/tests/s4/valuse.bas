A$ = "12.5": N% = VAL(A$): X! = VAL(A$): L& = VAL("70000"): D# = VAL("0.1")
PRINT N%; X!; L&; D#; VAL(A$) + 1; -VAL(A$); ABS(VAL("-3")); INT(VAL(A$)); SGN(VAL("-2")); (VAL(A$)); NOT VAL("3")
IF VAL(A$) THEN PRINT "yes"
IF VAL("0") THEN PRINT "bad" ELSE PRINT "zero"
IF VAL("0.1") = .1# THEN PRINT "equal"
IF VAL("0.1") = .1 THEN PRINT "bad" ELSE PRINT "single .1 differs"
IF NOT VAL("0") THEN PRINT "not zero"
IF VAL(A$) > 12 AND VAL(A$) < 13 THEN PRINT "between"
PRINT VAL("3.4999999999") \ 1; CINT(VAL("3.4999999999")); 2 ^ VAL("3"); VAL("2") ^ 3; SQR(VAL("16")); SIN(VAL("0"))
SELECT CASE VAL(A$)
CASE 1 TO 12: PRINT "low"
CASE 12.5: PRINT "right"
END SELECT
PRINT CHR$(VAL("65")); STRING$(VAL("3"), "x"); LEFT$("hello", VAL("2")); STR$(VAL("7")); HEX$(VAL("255"))
FOR I = VAL("1") TO VAL("3"): PRINT I;: NEXT: PRINT
FOR L& = VAL("3") TO VAL("1") STEP VAL("-1"): PRINT L&;: NEXT: PRINT
DIM Q(VAL("5")): Q(VAL("5")) = VAL("9"): PRINT Q(VAL("5"))
READ A$: PRINT VAL(A$) / 3: X = VAL(A$) / 3: PRINT X
DATA 10

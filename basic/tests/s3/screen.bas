' what cannot be compared: the terminal's words, the clock
CLS : LOCATE 5, 10: PRINT "at"; : LOCATE , 3: PRINT "x": BEEP
K$ = INKEY$: IF LEN(K$) > 1 THEN PRINT "keys"
PRINT "abcdef"; : LOCATE , 9: PRINT "g"
D$ = DATE$: T$ = TIME$
PRINT LEN(D$); MID$(D$, 3, 1); MID$(D$, 6, 1); LEN(T$); MID$(T$, 3, 1); MID$(T$, 6, 1)
IF VAL(LEFT$(D$, 2)) < 1 OR VAL(LEFT$(D$, 2)) > 12 THEN PRINT "month "; D$
IF VAL(MID$(D$, 4, 2)) < 1 OR VAL(MID$(D$, 4, 2)) > 31 THEN PRINT "day "; D$
IF VAL(RIGHT$(D$, 4)) < 1980 THEN PRINT "year "; D$
FOR N = 1 TO 3
T = TIMER: SLEEP 2: T = TIMER - T: IF T >= 1 AND T < 3.5 THEN GOOD = -1: N = 3
NEXT
PRINT GOOD

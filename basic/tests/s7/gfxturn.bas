' DRAW's turns: where the pen is then
DIM r(60)
SCREEN 7
FOR a = 0 TO 23
PSET (160, 100), 1: DRAW "TA" + STR$(a * 15 + 7) + "R50U20"
r(a * 2) = POINT(0): r(a * 2 + 1) = POINT(1)
NEXT
PSET (160, 100), 1: DRAW "TA252 B R26 M-4 5;,24; D50 BG2": r(48) = POINT(0): r(49) = POINT(1)
PSET (160, 100), 1: DRAW "TA252 B R26": r(50) = POINT(0): r(51) = POINT(1)
PSET (160, 100), 1: DRAW "TA252 M-4 5;,24;": r(52) = POINT(0): r(53) = POINT(1)
SCREEN 0
FOR i = 0 TO 52 STEP 2: PRINT i; r(i); r(i + 1): NEXT

' three tries: under the emulator, faster than time itself, the clock jumps back at
' each minute's end
T = TIMER: PRINT T >= 0; T < 86400
FOR N = 1 TO 3
T = TIMER
FOR I = 1 TO 3000: NEXT
U = TIMER - T: IF U > 0 AND U < 30 THEN GOOD = -1: N = 3
NEXT
PRINT GOOD; T = INT(T)
RANDOMIZE TIMER: X = RND: PRINT X >= 0; X < 1

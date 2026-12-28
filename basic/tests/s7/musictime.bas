' notes take their time, legato too, where nothing is silent between them. Three seconds each;
' up to five times, for an emulator's clock may be set to the host's at a full minute
FOR K = 1 TO 3
D = 0: I = 0
WHILE (D < 2 OR D > 4) AND I < 5
I = I + 1: T = TIMER
IF K = 1 THEN PLAY "T120 L4 ML O3 CDEFGA"
IF K = 2 THEN PLAY "T120 L4 MN O3 CDEFGA"
IF K = 3 THEN SOUND 440, 54.6
D = TIMER - T
WEND
PRINT D >= 2 AND D <= 4
NEXT

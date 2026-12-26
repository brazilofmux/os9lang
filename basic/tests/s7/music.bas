' what SOUND and PLAY take and refuse, and that a refused string changes nothing
ON ERROR GOTO CAUGHT
X = PLAY(0): PRINT X; PLAY(X + 1)
SOUND 440, 1: SOUND 32767, 1: SOUND 0, 1: SOUND 37, .5: SOUND 440, 0: SOUND 439.6, .01: T = 1
SOUND 36, 1: T = 2
SOUND -1, 1: T = 3
SOUND 440, -1: T = 4
SOUND 440, 65536: T = 5
SOUND 40000, 1: T = 6
SOUND 36, 0: T = 7
SOUND 440, -.001: T = 8
PRINT R$: R$ = "": RESTORE GOOD
PLAY "T255L64"
FOR I = 1 TO 18: READ S$: PLAY S$: GOSUB SHOW: NEXT
RESTORE BAD
FOR I = 1 TO 39: READ S$: PLAY S$: GOSUB SHOW: NEXT
FOR I = 1 TO LEN(R$) STEP 30: PRINT MID$(R$, I, 30); "|": NEXT
R$ = "": PLAY "O0 L64 <<<< C >>>>>>>>> C O3": PLAY "MB C MF C": PLAY LEFT$("CDEQ", 3) + "E": PLAY ""
PRINT R$; "end"
END
SHOW: IF E = 0 THEN R$ = R$ + "." ELSE R$ = R$ + CHR$(48 + E): E = 0
RETURN
CAUGHT: IF T < 9 AND R$ = "" OR T < 8 THEN R$ = R$ + STR$(ERR) ELSE E = ERR
RESUME NEXT
GOOD: DATA "C","c d  e", "C#D-E-F+G#A#B-", "C64.", "C 6 4 . .", "C;D;E", "C64;.D", "N 1 N84 N0", "P64 P 64..", "P0"
DATA "ML MN MS", "O 3 ; O;6", "T 1 2 0", "T255;L;64", "L64", "A+64", "C+ 6 4;", "C++64"
BAD: DATA "H", "C65", "C#65", "N85", "N", "N;", "O7", "O", "T31", "T256", "T", "L0", "L65", "L", "P65", "P", "M", "MX", "M L"
DATA "E#", "B#", "B+", "C-", "F-", "C##", "A--", "T-5", "-", "X", "C=", "O=", "9", ".", "C.5", "CDEFGQ", "O2 CDE T400", "C64,", "~", "T99999999"

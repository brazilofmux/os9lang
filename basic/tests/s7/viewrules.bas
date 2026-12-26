10 DIM R(120) AS STRING
20 ON ERROR GOTO 5000
30 N = 1
40 VIEW: R(N) = "view ok": N = N + 1
50 WINDOW (0, 0)-(1, 1): R(N) = "window ok": N = N + 1
60 CIRCLE (1, 1), 1: R(N) = "circle ok": N = N + 1
70 PAINT (1, 1): R(N) = "paint ok": N = N + 1
80 R(N) = STR$(POINT(0)): N = N + 1
90 R(N) = STR$(PMAP(1, 0)): N = N + 1
100 CLS 1: R(N) = "cls 1": N = N + 1
110 CLS 3: R(N) = "cls 3": N = N + 1
140 SCREEN 7: R(N) = STR$(POINT(0)) + STR$(POINT(1)) + STR$(POINT(2)) + STR$(POINT(3)): N = N + 1
150 R(N) = STR$(POINT(4)): N = N + 1
160 R(N) = STR$(POINT(-1)): N = N + 1
170 R(N) = STR$(PMAP(7.5, 0)) + STR$(PMAP(8.5, 1)) + STR$(PMAP(9.5, 2)) + STR$(PMAP(-3.5, 3)): N = N + 1
180 R(N) = STR$(PMAP(1, 4)): N = N + 1
190 R(N) = STR$(PMAP(1, -1)): N = N + 1
200 R(N) = STR$(PMAP(40000, 0)): N = N + 1
210 WINDOW (-1, -2)-(3, 4): R(N) = STR$(POINT(0)) + STR$(POINT(1)) + STR$(POINT(2)) + STR$(INT(1000 * POINT(3))): N = N + 1
220 R(N) = STR$(PMAP(0, 0)) + STR$(PMAP(0, 1)) + STR$(INT(1000 * PMAP(80, 2))) + STR$(INT(1000 * PMAP(50, 3))): N = N + 1
230 WINDOW SCREEN (-1, -2)-(3, 4): R(N) = STR$(PMAP(0, 0)) + STR$(PMAP(0, 1)) + STR$(INT(1000 * PMAP(80, 2))) + STR$(INT(1000 * PMAP(50, 3))): N = N + 1
240 R(N) = STR$(PMAP(1E9, 0)): N = N + 1
250 PSET (1E30, 0): R(N) = "far": N = N + 1
260 PSET (0, 0), 5: R(N) = STR$(POINT(0)) + STR$(POINT(1)) + STR$(POINT(0, 0)) + STR$(POINT(3, 0)): N = N + 1
270 PSET STEP (1, 1), 6: R(N) = STR$(POINT(0)) + STR$(POINT(1)) + STR$(POINT(2)) + STR$(POINT(3)) + STR$(POINT(1, 1)): N = N + 1
280 WINDOW (1, 1)-(1, 2): R(N) = "flat window": N = N + 1
290 WINDOW (1, 2)-(3, 2): R(N) = "flat window 2": N = N + 1
300 WINDOW: R(N) = STR$(POINT(0)) + STR$(POINT(1)) + STR$(POINT(2)) + STR$(POINT(3)): N = N + 1
310 VIEW (10, 20)-(109, 79): R(N) = STR$(POINT(0)) + STR$(POINT(1)) + STR$(POINT(2)): N = N + 1
320 PSET (0, 0), 9: R(N) = STR$(POINT(0, 0)) + STR$(POINT(-1, 0)) + STR$(POINT(99, 59)) + STR$(POINT(100, 0)): N = N + 1
330 VIEW SCREEN (10, 20)-(109, 79): R(N) = STR$(POINT(0)) + STR$(POINT(1)) + STR$(POINT(10, 20)) + STR$(POINT(9, 20)): N = N + 1
340 WINDOW (0, 0)-(99, 59): R(N) = STR$(PMAP(0, 0)) + STR$(PMAP(0, 1)) + STR$(PMAP(99, 0)) + STR$(PMAP(10, 2)): N = N + 1
350 WINDOW: VIEW (109, 79)-(10, 20): R(N) = STR$(POINT(0, 0)): N = N + 1
360 VIEW (0, 0)-(320, 10): R(N) = "wide": N = N + 1
370 VIEW (0, 0)-(10, 200): R(N) = "high": N = N + 1
380 VIEW (-1, 0)-(10, 100): R(N) = "left": N = N + 1
390 VIEW (5, 0)-(5, 100): R(N) = "thin": N = N + 1
400 VIEW (5, 9)-(50, 9): R(N) = "low": N = N + 1
410 VIEW SCREEN (5, 9)-(50, 40), 3, 4: R(N) = STR$(POINT(5, 9)) + STR$(POINT(4, 8)) + STR$(POINT(50, 40)): N = N + 1
420 VIEW: R(N) = STR$(POINT(0)) + STR$(POINT(4, 8)) + STR$(POINT(51, 41)) + STR$(POINT(5, 9)): N = N + 1
430 VIEW (0, 0)-(50, 40), -1, 7: R(N) = STR$(POINT(0, 0)): VIEW: R(N) = R(N) + STR$(POINT(51, 0)) + STR$(POINT(0, 41)): N = N + 1
440 CIRCLE (100, 100), -1: R(N) = "minus": N = N + 1
450 CIRCLE (100, 100), 40000: R(N) = "large": N = N + 1
460 CIRCLE (100, 100), 10, -2: R(N) = "colour -2": N = N + 1
470 CIRCLE (100, 100), 0, 5: R(N) = STR$(POINT(100, 100)) + STR$(POINT(0)) + STR$(POINT(1)): N = N + 1
480 CIRCLE (100, 100), 10, 5, 7: R(N) = "angle 7": N = N + 1
490 CIRCLE (100, 100), 10, 5, , -6.3: R(N) = "angle -6.3": N = N + 1
500 CIRCLE (100, 100), 10, 5, -6.283185, 6.283185: R(N) = "2 pi": N = N + 1
510 CIRCLE STEP (5, 5), 10, 99: R(N) = STR$(POINT(0)) + STR$(POINT(115, 105)): N = N + 1
520 CLS: R(N) = STR$(POINT(0)) + STR$(POINT(1)): N = N + 1
530 LINE (10, 10)-(20, 20), 4, B: PAINT (15, 15), 3, 4: R(N) = STR$(POINT(11, 11)) + STR$(POINT(10, 10)) + STR$(POINT(9, 9)) + STR$(POINT(0)): N = N + 1
540 PAINT (400, 3), 5: R(N) = STR$(POINT(0)) + STR$(POINT(0, 0)): N = N + 1
550 PAINT (15, 15), 2: R(N) = STR$(POINT(15, 15)) + STR$(POINT(10, 10)) + STR$(POINT(9, 9)): N = N + 1
560 CLS 2: R(N) = STR$(POINT(15, 15)) + STR$(POINT(0, 199)) + STR$(POINT(0, 191)): N = N + 1
570 PSET (3, 3), 9: CLS 1: R(N) = STR$(POINT(0)) + STR$(POINT(3, 3)): N = N + 1
580 VIEW (100, 100)-(120, 120), 5: VIEW SCREEN (101, 101)-(110, 110): CLS 1: R(N) = STR$(POINT(101, 101)): VIEW: R(N) = R(N) + STR$(POINT(100, 100)) + STR$(POINT(0)): N = N + 1
590 VIEW (101, 101)-(110, 110): CLS 0: VIEW: R(N) = STR$(POINT(120, 120)): N = N + 1
600 CLS 4: R(N) = "cls 4": N = N + 1
620 SCREEN 1: R(N) = STR$(POINT(0)) + STR$(PMAP(319, 0)): N = N + 1
630 WINDOW (0, 0)-(1, 1): SCREEN 2: R(N) = STR$(PMAP(5, 0)): N = N + 1
640 WINDOW (0, 0)-(.001, .001): PSET (.0005, .0005): CIRCLE (0, 0), 1E9: R(N) = "radius": N = N + 1
650 WINDOW: R(N) = STR$(POINT(0)) + STR$(POINT(1)): N = N + 1
4000 SCREEN 0: FOR I = 1 TO N - 1: PRINT I; R(I); "|": NEXT: PRINT
4010 END
5000 R(N) = "e" + STR$(ERR) + STR$(ERL): N = N + 1
5010 RESUME NEXT

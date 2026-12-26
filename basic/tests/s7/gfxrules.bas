10 DIM R(90) AS STRING
20 ON ERROR GOTO 900: PRINT "graphics"
30 N = 1
100 PSET (1, 1): R(N) = "no screen ok": N = N + 1
110 SCREEN 3: R(N) = "3 ok": N = N + 1
130 SCREEN 7, , 0, 0: R(N) = "7 ok" + STR$(POINT(160, 100)): N = N + 1
140 PSET (10, 20), 5: PSET STEP (3, 4), 6: LINE -STEP (2, 2), 7
150 R(N) = STR$(POINT(10, 20)) + STR$(POINT(13, 24)) + STR$(POINT(15, 26)) + STR$(POINT(-1, 0)) + STR$(POINT(0, 200)): N = N + 1
160 PSET (2.5, 3.5), 9: R(N) = STR$(POINT(2, 4)) + STR$(POINT(3, 4)): N = N + 1
170 PSET (3.5, 2.5), 9: R(N) = STR$(POINT(4, 2)) + STR$(POINT(3, 3)): N = N + 1
180 PSET (3E9, 1): R(N) = "far ok": N = N + 1
190 PSET (65536 + 7, 65536 * 2 + 9), 3: R(N) = STR$(POINT(7, 9)): N = N + 1
200 PSET (-2147483648#, 0), 4: R(N) = STR$(POINT(0, 0)): N = N + 1
210 PSET (2147483648#, 0): R(N) = "2^31 ok": N = N + 1
220 LINE (0, 50)-(16, 50), 4, , 43690: R(N) = STR$(POINT(0, 50)) + STR$(POINT(1, 50)) + STR$(POINT(16, 50)): N = N + 1
230 LINE (0, 50)-(16, 50), 4, , 70000: R(N) = "style ok": N = N + 1
240 COLOR 16: R(N) = "colour 16 ok": N = N + 1
250 COLOR 3, 1: PSET (5, 5): R(N) = STR$(POINT(5, 5)): N = N + 1
260 COLOR , 2: PSET (5, 6): R(N) = STR$(POINT(5, 6)): N = N + 1
270 COLOR 1, 2, 3: R(N) = "border ok": N = N + 1
280 PALETTE 16, 1: R(N) = "palette 16 ok": N = N + 1
290 PALETTE 3, 16: R(N) = "value 16 ok": N = N + 1
300 PALETTE 3, -1: PALETTE: R(N) = "palette ok": N = N + 1
310 PSET (1, 1), 200: R(N) = STR$(POINT(1, 1)): PRESET (1, 1): R(N) = R(N) + STR$(POINT(1, 1)): N = N + 1
320 SCREEN 2: R(N) = STR$(POINT(1, 1)): PSET STEP (0, 0): R(N) = R(N) + STR$(POINT(320, 100)): N = N + 1
330 COLOR 1: R(N) = "2 colour ok": N = N + 1
340 PSET (9, 9): CLS: R(N) = STR$(POINT(9, 9)): PSET STEP (1, 1): R(N) = R(N) + STR$(POINT(321, 101)): N = N + 1
350 PSET (9, 9): SCREEN 2: R(N) = STR$(POINT(9, 9)): N = N + 1
360 SCREEN 13: PSET (300, 199), 11: R(N) = STR$(POINT(300, 199)): N = N + 1
370 PALETTE 1, 65536 * 63 + 256 * 63 + 63: PALETTE 1, 64: R(N) = "13 value ok": N = N + 1
380 SCREEN 1: PSET (3, 3): R(N) = STR$(POINT(3, 3)): COLOR 9, 200: COLOR 300: R(N) = "300 ok": N = N + 1
390 PSET (40000, 3), 1: PSET STEP(25536 + 8, 0), 2: R(N) = STR$(POINT(8, 3)): N = N + 1
800 SCREEN 0: FOR I = 1 TO N - 1: PRINT I; R(I); "|":  NEXT: PRINT
810 LINE (1, 1)-(2, 2): PRINT "drawn"
820 END
900 R(N) = "e" + STR$(ERR) + STR$(ERL): N = N + 1: IF ERL = 810 THEN PRINT R(N - 1): END
910 RESUME NEXT

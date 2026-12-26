DEFDBL D: DEFLNG L: DIM D(10), L(10), S$(10): D = 1: L = 1
GOTO 1100
100 D = D * 1.01 + SIN(D) / 3: L = (L * 7 + 0) MOD 1000003: S = SQR(0!) + COS(0!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 0
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 0": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 0", -4027274013.66, -772985067
GOTO 850
110 D = D * 1.01 + SIN(D) / 4: L = (L * 8 + 1) MOD 1000003: S = SQR(1!) + COS(1!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 991
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 1": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 1", -2.7208982132, 1108561685
GOTO 1560
120 D = D * 1.01 + SIN(D) / 5: L = (L * 9 + 2) MOD 1000003: S = SQR(2!) + COS(2!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 1982
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 2": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 2", 0.0687681892449, -527592295
GOTO 290
130 D = D * 1.01 + SIN(D) / 6: L = (L * 10 + 3) MOD 1000003: S = SQR(3!) + COS(3!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 2973
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 3": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 3", 5.44546824888D-10, -1583035682
GOTO 1650
140 D = D * 1.01 + SIN(D) / 7: L = (L * 11 + 4) MOD 1000003: S = SQR(4!) + COS(4!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 3964
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 4": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 4", 2143118.58688, 1304844027
GOTO 100
150 D = D * 1.01 + SIN(D) / 8: L = (L * 12 + 5) MOD 1000003: S = SQR(5!) + COS(5!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 4955
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 5": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 5", -5.22609646204D-05, 764777396
GOTO 940
160 D = D * 1.01 + SIN(D) / 9: L = (L * 13 + 6) MOD 1000003: S = SQR(6!) + COS(6!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 5946
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 6": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 6", 2.99077983172D-07, 1432538628
GOTO 140
170 D = D * 1.01 + SIN(D) / 10: L = (L * 14 + 7) MOD 1000003: S = SQR(7!) + COS(7!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 6937
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 7": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 7", -1.23138534877D-05, -1804108138
GOTO 870
180 D = D * 1.01 + SIN(D) / 11: L = (L * 15 + 8) MOD 1000003: S = SQR(8!) + COS(8!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 7928
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 8": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 8", 0.000484139765057, -210014505
GOTO 250
190 D = D * 1.01 + SIN(D) / 12: L = (L * 16 + 9) MOD 1000003: S = SQR(9!) + COS(9!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 8919
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 9": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 9", -5.49944314554D-07, 1965295565
GOTO 340
200 D = D * 1.01 + SIN(D) / 13: L = (L * 17 + 10) MOD 1000003: S = SQR(10!) + COS(10!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 9910
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 10": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 10", -369718211.788, -950939502
GOTO 500
210 D = D * 1.01 + SIN(D) / 14: L = (L * 18 + 11) MOD 1000003: S = SQR(11!) + COS(11!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 10901
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 11": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 11", 61445283633.4, 512527203
GOTO 920
220 D = D * 1.01 + SIN(D) / 15: L = (L * 19 + 12) MOD 1000003: S = SQR(12!) + COS(12!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 11892
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 12": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 12", 1789.61502458, -982798053
GOTO 720
230 D = D * 1.01 + SIN(D) / 16: L = (L * 20 + 13) MOD 1000003: S = SQR(13!) + COS(13!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 12883
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 13": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 13", -3072.91438666, -900230478
GOTO 820
240 D = D * 1.01 + SIN(D) / 17: L = (L * 21 + 14) MOD 1000003: S = SQR(14!) + COS(14!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 13874
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 14": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 14", 1.36664515876D-09, 1806516432
GOTO 810
250 D = D * 1.01 + SIN(D) / 18: L = (L * 22 + 15) MOD 1000003: S = SQR(15!) + COS(15!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 14865
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 15": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 15", -6.88004282123D-10, 43554156
GOTO 460
260 D = D * 1.01 + SIN(D) / 19: L = (L * 23 + 16) MOD 1000003: S = SQR(16!) + COS(16!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 15856
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 16": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 16", 0.00117742999645, 1990142168
GOTO 1580
270 D = D * 1.01 + SIN(D) / 20: L = (L * 24 + 17) MOD 1000003: S = SQR(17!) + COS(17!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 16847
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 17": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 17", 0.000877220979492, 1552764369
GOTO 190
280 D = D * 1.01 + SIN(D) / 21: L = (L * 25 + 18) MOD 1000003: S = SQR(18!) + COS(18!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 17838
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 18": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 18", 0.715962195228, -1097218360
GOTO 360
290 D = D * 1.01 + SIN(D) / 22: L = (L * 26 + 19) MOD 1000003: S = SQR(19!) + COS(19!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 18829
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 19": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 19", -9297110.15469, 1820442512
GOTO 1180
300 D = D * 1.01 + SIN(D) / 23: L = (L * 27 + 20) MOD 1000003: S = SQR(20!) + COS(20!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 19820
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 20": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 20", 7931.34329968, 330512379
GOTO 990
310 D = D * 1.01 + SIN(D) / 24: L = (L * 28 + 21) MOD 1000003: S = SQR(21!) + COS(21!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 20811
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 21": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 21", -9.73711006626D-07, -859474190
GOTO 1450
320 D = D * 1.01 + SIN(D) / 25: L = (L * 29 + 22) MOD 1000003: S = SQR(22!) + COS(22!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 21802
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 22": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 22", 3257922.0861, 158898138
GOTO 1390
330 D = D * 1.01 + SIN(D) / 26: L = (L * 30 + 23) MOD 1000003: S = SQR(23!) + COS(23!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 22793
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 23": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 23", -8935067513.73, -1659629864
GOTO 1080
340 D = D * 1.01 + SIN(D) / 27: L = (L * 31 + 24) MOD 1000003: S = SQR(24!) + COS(24!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 23784
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 24": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 24", -74918868.7615, 1212577130
GOTO 1030
350 D = D * 1.01 + SIN(D) / 28: L = (L * 32 + 25) MOD 1000003: S = SQR(25!) + COS(25!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 24775
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 25": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 25", -0.000296316739607, -1635478372
GOTO 860
360 D = D * 1.01 + SIN(D) / 29: L = (L * 33 + 26) MOD 1000003: S = SQR(26!) + COS(26!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 25766
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 26": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 26", -0.0521086800223, 1314479218
GOTO 220
370 D = D * 1.01 + SIN(D) / 30: L = (L * 34 + 27) MOD 1000003: S = SQR(27!) + COS(27!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 26757
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 27": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 27", 6.46997525107D-10, -428304605
GOTO 730
380 D = D * 1.01 + SIN(D) / 31: L = (L * 35 + 28) MOD 1000003: S = SQR(28!) + COS(28!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 27748
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 28": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 28", 0.00512977872363, -330781159
GOTO 570
390 D = D * 1.01 + SIN(D) / 32: L = (L * 36 + 29) MOD 1000003: S = SQR(29!) + COS(29!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 28739
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 29": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 29", -5.41999738944D-11, 1533399716
GOTO 1280
400 D = D * 1.01 + SIN(D) / 33: L = (L * 37 + 30) MOD 1000003: S = SQR(30!) + COS(30!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 29730
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 30": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 30", 5.50491036875D-09, -1612218028
GOTO 1250
410 D = D * 1.01 + SIN(D) / 34: L = (L * 38 + 31) MOD 1000003: S = SQR(31!) + COS(31!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 30721
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 31": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 31", -8.63166623074D-09, 9105359
GOTO 550
420 D = D * 1.01 + SIN(D) / 35: L = (L * 39 + 32) MOD 1000003: S = SQR(32!) + COS(32!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 31712
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 32": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 32", -3.68207511946, -1839211761
GOTO 680
430 D = D * 1.01 + SIN(D) / 36: L = (L * 40 + 33) MOD 1000003: S = SQR(33!) + COS(33!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 32703
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 33": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 33", -228.405793802, 372000518
GOTO 1490
440 D = D * 1.01 + SIN(D) / 37: L = (L * 41 + 34) MOD 1000003: S = SQR(34!) + COS(34!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 33694
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 34": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 34", -0.000278330828772, 2096041770
GOTO 1230
450 D = D * 1.01 + SIN(D) / 38: L = (L * 42 + 35) MOD 1000003: S = SQR(35!) + COS(35!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 34685
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 35": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 35", -1.42600683514D-06, 238482119
GOTO 1520
460 D = D * 1.01 + SIN(D) / 39: L = (L * 43 + 36) MOD 1000003: S = SQR(36!) + COS(36!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 35676
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 36": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 36", 432.085644052, 1268272547
GOTO 1400
470 D = D * 1.01 + SIN(D) / 40: L = (L * 44 + 37) MOD 1000003: S = SQR(37!) + COS(37!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 36667
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 37": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 37", 1.33468302765D-09, -544281556
GOTO 120
480 D = D * 1.01 + SIN(D) / 41: L = (L * 45 + 38) MOD 1000003: S = SQR(38!) + COS(38!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 37658
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 38": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 38", 20886973.5156, 1293476265
GOTO 1110
490 D = D * 1.01 + SIN(D) / 42: L = (L * 46 + 39) MOD 1000003: S = SQR(39!) + COS(39!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 38649
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 39": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 39", 2458.5302005, -1919572223
GOTO 280
500 D = D * 1.01 + SIN(D) / 43: L = (L * 47 + 40) MOD 1000003: S = SQR(40!) + COS(40!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 39640
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 40": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 40", 2.54888571741, 833752833
GOTO 1720
510 D = D * 1.01 + SIN(D) / 44: L = (L * 48 + 41) MOD 1000003: S = SQR(41!) + COS(41!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 40631
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 41": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 41", -0.000783201751422, 386126349
GOTO 1620
520 D = D * 1.01 + SIN(D) / 45: L = (L * 49 + 42) MOD 1000003: S = SQR(42!) + COS(42!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 41622
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 42": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 42", 0.00606274685635, -318450084
GOTO 580
530 D = D * 1.01 + SIN(D) / 46: L = (L * 50 + 43) MOD 1000003: S = SQR(43!) + COS(43!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 42613
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 43": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 43", 7.5933857304, -1021430296
GOTO 390
540 D = D * 1.01 + SIN(D) / 47: L = (L * 51 + 44) MOD 1000003: S = SQR(44!) + COS(44!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 43604
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 44": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 44", -7.17135713912D-08, 137315833
GOTO 830
550 D = D * 1.01 + SIN(D) / 48: L = (L * 52 + 45) MOD 1000003: S = SQR(45!) + COS(45!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 44595
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 45": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 45", 6.23241597232D-10, -113612039
GOTO 240
560 D = D * 1.01 + SIN(D) / 49: L = (L * 53 + 46) MOD 1000003: S = SQR(46!) + COS(46!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 45586
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 46": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 46", -528.059441234, 1634097253
GOTO 110
570 D = D * 1.01 + SIN(D) / 50: L = (L * 54 + 47) MOD 1000003: S = SQR(47!) + COS(47!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 46577
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 47": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 47", -6.41692790099D-10, 1513119532
GOTO 890
580 D = D * 1.01 + SIN(D) / 51: L = (L * 55 + 48) MOD 1000003: S = SQR(48!) + COS(48!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 47568
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 48": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 48", -9.49065106452D-07, 745326158
GOTO 1050
590 D = D * 1.01 + SIN(D) / 52: L = (L * 56 + 49) MOD 1000003: S = SQR(49!) + COS(49!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 48559
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 49": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 49", 0.672363902574, 339630626
GOTO 690
600 D = D * 1.01 + SIN(D) / 53: L = (L * 57 + 50) MOD 1000003: S = SQR(50!) + COS(50!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 49550
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 50": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 50", 5.97494499218D-09, -1123970463
GOTO 1150
610 D = D * 1.01 + SIN(D) / 54: L = (L * 58 + 51) MOD 1000003: S = SQR(51!) + COS(51!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 50541
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 51": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 51", 1.08924757674D-07, 274780623
GOTO 770
620 D = D * 1.01 + SIN(D) / 55: L = (L * 59 + 52) MOD 1000003: S = SQR(52!) + COS(52!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 51532
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 52": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 52", 0.00656118662318, 2140395553
GOTO 840
630 D = D * 1.01 + SIN(D) / 56: L = (L * 60 + 53) MOD 1000003: S = SQR(53!) + COS(53!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 52523
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 53": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 53", 29194.5759207, -456426388
GOTO 1550
640 D = D * 1.01 + SIN(D) / 57: L = (L * 61 + 54) MOD 1000003: S = SQR(54!) + COS(54!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 53514
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 54": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 54", -265.057301529, 1884480399
GOTO 470
650 D = D * 1.01 + SIN(D) / 58: L = (L * 62 + 55) MOD 1000003: S = SQR(55!) + COS(55!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 54505
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 55": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 55", 1.13277426634D-08, 1844643265
GOTO 960
660 D = D * 1.01 + SIN(D) / 59: L = (L * 63 + 56) MOD 1000003: S = SQR(56!) + COS(56!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 55496
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 56": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 56", 6.87205444983D-05, 796971467
GOTO 1410
670 D = D * 1.01 + SIN(D) / 60: L = (L * 64 + 57) MOD 1000003: S = SQR(57!) + COS(57!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 56487
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 57": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 57", -687.650760368, -1506127332
GOTO 350
680 D = D * 1.01 + SIN(D) / 61: L = (L * 65 + 58) MOD 1000003: S = SQR(58!) + COS(58!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 57478
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 58": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 58", -808278.538317, -1348142834
GOTO 750
690 D = D * 1.01 + SIN(D) / 62: L = (L * 66 + 59) MOD 1000003: S = SQR(59!) + COS(59!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 58469
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 59": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 59", -0.000465285275101, 67080010
GOTO 1510
700 D = D * 1.01 + SIN(D) / 63: L = (L * 67 + 60) MOD 1000003: S = SQR(60!) + COS(60!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 59460
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 60": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 60", 86957837.9874, -1212877816
GOTO 9000
710 D = D * 1.01 + SIN(D) / 64: L = (L * 68 + 61) MOD 1000003: S = SQR(61!) + COS(61!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 60451
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 61": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 61", -953750.487147, 1306085766
GOTO 180
720 D = D * 1.01 + SIN(D) / 65: L = (L * 69 + 62) MOD 1000003: S = SQR(62!) + COS(62!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 61442
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 62": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 62", -598751587.089, -599275258
GOTO 1320
730 D = D * 1.01 + SIN(D) / 66: L = (L * 70 + 63) MOD 1000003: S = SQR(63!) + COS(63!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 62433
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 63": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 63", -3.55915688238D-06, 848478551
GOTO 270
740 D = D * 1.01 + SIN(D) / 67: L = (L * 71 + 64) MOD 1000003: S = SQR(64!) + COS(64!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 63424
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 64": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 64", 0.000402977430806, 245333917
GOTO 630
750 D = D * 1.01 + SIN(D) / 68: L = (L * 72 + 65) MOD 1000003: S = SQR(65!) + COS(65!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 64415
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 65": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 65", -3.7401363361D-09, 1976796800
GOTO 1060
760 D = D * 1.01 + SIN(D) / 69: L = (L * 73 + 66) MOD 1000003: S = SQR(66!) + COS(66!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 65406
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 66": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 66", -0.000652095837758, 1679283441
GOTO 1300
770 D = D * 1.01 + SIN(D) / 70: L = (L * 74 + 67) MOD 1000003: S = SQR(67!) + COS(67!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 66397
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 67": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 67", 2.9649972495D-08, 1970164627
GOTO 1140
780 D = D * 1.01 + SIN(D) / 71: L = (L * 75 + 68) MOD 1000003: S = SQR(68!) + COS(68!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 67388
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 68": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 68", 0.00707763020011, 1675777460
GOTO 170
790 D = D * 1.01 + SIN(D) / 72: L = (L * 76 + 69) MOD 1000003: S = SQR(69!) + COS(69!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 68379
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 69": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 69", 5.51601741591D-06, 1540156227
GOTO 510
800 D = D * 1.01 + SIN(D) / 73: L = (L * 77 + 70) MOD 1000003: S = SQR(70!) + COS(70!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 69370
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 70": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 70", 0.0799519999829, -1954114816
GOTO 1070
810 D = D * 1.01 + SIN(D) / 74: L = (L * 78 + 71) MOD 1000003: S = SQR(71!) + COS(71!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 70361
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 71": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 71", -6.33465835105D-08, -1778436773
GOTO 610
820 D = D * 1.01 + SIN(D) / 75: L = (L * 79 + 72) MOD 1000003: S = SQR(72!) + COS(72!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 71352
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 72": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 72", -0.814715336797, -1992325679
GOTO 1220
830 D = D * 1.01 + SIN(D) / 76: L = (L * 80 + 73) MOD 1000003: S = SQR(73!) + COS(73!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 72343
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 73": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 73", -0.95286122258, -2117918391
GOTO 1630
840 D = D * 1.01 + SIN(D) / 77: L = (L * 81 + 74) MOD 1000003: S = SQR(74!) + COS(74!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 73334
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 74": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 74", -3303.96125742, -516789056
GOTO 1460
850 D = D * 1.01 + SIN(D) / 78: L = (L * 82 + 75) MOD 1000003: S = SQR(75!) + COS(75!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 74325
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 75": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 75", -84406740650.4, 1955658819
GOTO 1170
860 D = D * 1.01 + SIN(D) / 79: L = (L * 83 + 76) MOD 1000003: S = SQR(76!) + COS(76!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 75316
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 76": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 76", -21816000.1555, -778189700
GOTO 1350
870 D = D * 1.01 + SIN(D) / 80: L = (L * 84 + 77) MOD 1000003: S = SQR(77!) + COS(77!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 76307
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 77": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 77", 7.66701583188D-08, 710529544
GOTO 200
880 D = D * 1.01 + SIN(D) / 81: L = (L * 85 + 78) MOD 1000003: S = SQR(78!) + COS(78!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 77298
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 78": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 78", -7749419.89207, 1755619431
GOTO 1370
890 D = D * 1.01 + SIN(D) / 82: L = (L * 86 + 79) MOD 1000003: S = SQR(79!) + COS(79!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 78289
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 79": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 79", -80.618869472, -212979948
GOTO 1600
900 D = D * 1.01 + SIN(D) / 83: L = (L * 87 + 80) MOD 1000003: S = SQR(80!) + COS(80!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 79280
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 80": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 80", 32580346876.2, 1363009186
GOTO 1440
910 D = D * 1.01 + SIN(D) / 84: L = (L * 88 + 81) MOD 1000003: S = SQR(81!) + COS(81!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 80271
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 81": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 81", -7.8566824266, -634977528
GOTO 1340
920 D = D * 1.01 + SIN(D) / 85: L = (L * 89 + 82) MOD 1000003: S = SQR(82!) + COS(82!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 81262
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 82": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 82", 436186616.04, 1040513169
GOTO 980
930 D = D * 1.01 + SIN(D) / 86: L = (L * 90 + 83) MOD 1000003: S = SQR(83!) + COS(83!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 82253
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 83": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 83", 29166876741.7, -1505206009
GOTO 1010
940 D = D * 1.01 + SIN(D) / 87: L = (L * 91 + 84) MOD 1000003: S = SQR(84!) + COS(84!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 83244
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 84": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 84", -25844130084, -196547292
GOTO 1260
950 D = D * 1.01 + SIN(D) / 88: L = (L * 92 + 85) MOD 1000003: S = SQR(85!) + COS(85!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 84235
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 85": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 85", -78356833.8575, 418470671
GOTO 1780
960 D = D * 1.01 + SIN(D) / 89: L = (L * 93 + 86) MOD 1000003: S = SQR(86!) + COS(86!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 85226
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 86": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 86", 10984765441.1, -1344741662
GOTO 1760
970 D = D * 1.01 + SIN(D) / 90: L = (L * 94 + 87) MOD 1000003: S = SQR(87!) + COS(87!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 86217
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 87": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 87", -3.5255040043D-06, 882474596
GOTO 530
980 D = D * 1.01 + SIN(D) / 91: L = (L * 95 + 88) MOD 1000003: S = SQR(88!) + COS(88!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 87208
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 88": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 88", -7.85158131781D-05, 1029240431
GOTO 710
990 D = D * 1.01 + SIN(D) / 92: L = (L * 96 + 89) MOD 1000003: S = SQR(89!) + COS(89!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 88199
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 89": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 89", -0.0281555308404, -984221101
GOTO 950
1000 D = D * 1.01 + SIN(D) / 93: L = (L * 97 + 90) MOD 1000003: S = SQR(90!) + COS(90!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 89190
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 90": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 90", -8.93054338209D-06, -1966619035
GOTO 1210
1010 D = D * 1.01 + SIN(D) / 94: L = (L * 98 + 91) MOD 1000003: S = SQR(91!) + COS(91!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 90181
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 91": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 91", 9.42358778817D-05, 63227021
GOTO 230
1020 D = D * 1.01 + SIN(D) / 95: L = (L * 99 + 92) MOD 1000003: S = SQR(92!) + COS(92!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 91172
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 92": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 92", 750.496586157, -1850150611
GOTO 1290
1030 D = D * 1.01 + SIN(D) / 96: L = (L * 100 + 93) MOD 1000003: S = SQR(93!) + COS(93!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 92163
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 93": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 93", -3.98852159256D-09, -1496441459
GOTO 440
1040 D = D * 1.01 + SIN(D) / 97: L = (L * 101 + 94) MOD 1000003: S = SQR(94!) + COS(94!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 93154
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 94": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 94", 1.80237622554D-07, -1666048731
GOTO 430
1050 D = D * 1.01 + SIN(D) / 98: L = (L * 102 + 95) MOD 1000003: S = SQR(95!) + COS(95!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 94145
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 95": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 95", 396346974.211, 1045040486
GOTO 150
1060 D = D * 1.01 + SIN(D) / 99: L = (L * 103 + 96) MOD 1000003: S = SQR(96!) + COS(96!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 95136
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 96": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 96", 6.3149635469D-06, 118546332
GOTO 1330
1070 D = D * 1.01 + SIN(D) / 100: L = (L * 104 + 97) MOD 1000003: S = SQR(97!) + COS(97!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 96127
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 97": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 97", 0.000136736410542, 1582990080
GOTO 1360
1080 D = D * 1.01 + SIN(D) / 101: L = (L * 105 + 98) MOD 1000003: S = SQR(98!) + COS(98!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 97118
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 98": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 98", -0.260800335084, 1302047086
GOTO 310
1090 D = D * 1.01 + SIN(D) / 102: L = (L * 106 + 99) MOD 1000003: S = SQR(99!) + COS(99!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 98109
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 99": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 99", 782.400226701, 888812229
GOTO 1430
1100 D = D * 1.01 + SIN(D) / 103: L = (L * 107 + 100) MOD 1000003: S = SQR(100!) + COS(100!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 99100
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 100": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 100", 791404.051483, 575697289
GOTO 1130
1110 D = D * 1.01 + SIN(D) / 104: L = (L * 108 + 101) MOD 1000003: S = SQR(101!) + COS(101!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 100091
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 101": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 101", -0.00785034510934, -34907151
GOTO 1730
1120 D = D * 1.01 + SIN(D) / 105: L = (L * 109 + 102) MOD 1000003: S = SQR(102!) + COS(102!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 101082
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 102": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 102", 4727.93821248, -1293184442
GOTO 520
1130 D = D * 1.01 + SIN(D) / 106: L = (L * 110 + 103) MOD 1000003: S = SQR(103!) + COS(103!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 102073
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 103": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 103", 0.000564303793453, -239563625
GOTO 380
1140 D = D * 1.01 + SIN(D) / 107: L = (L * 111 + 104) MOD 1000003: S = SQR(104!) + COS(104!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 103064
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 104": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 104", 1.32009093214D-06, -1565138540
GOTO 1200
1150 D = D * 1.01 + SIN(D) / 108: L = (L * 112 + 105) MOD 1000003: S = SQR(105!) + COS(105!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 104055
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 105": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 105", 5847513241.88, 1819041971
GOTO 1020
1160 D = D * 1.01 + SIN(D) / 109: L = (L * 113 + 106) MOD 1000003: S = SQR(106!) + COS(106!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 105046
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 106": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 106", -9489657676.23, -1813179202
GOTO 740
1170 D = D * 1.01 + SIN(D) / 110: L = (L * 114 + 107) MOD 1000003: S = SQR(107!) + COS(107!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 106037
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 107": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 107", 0.777600559428, -759704468
GOTO 400
1180 D = D * 1.01 + SIN(D) / 111: L = (L * 115 + 108) MOD 1000003: S = SQR(108!) + COS(108!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 107028
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 108": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 108", 7.41021519062D-06, 2122300501
GOTO 1000
1190 D = D * 1.01 + SIN(D) / 112: L = (L * 116 + 109) MOD 1000003: S = SQR(109!) + COS(109!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 108019
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 109": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 109", 0.000995712336997, 1854309048
GOTO 1530
1200 D = D * 1.01 + SIN(D) / 113: L = (L * 117 + 110) MOD 1000003: S = SQR(110!) + COS(110!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 109010
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 110": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 110", 7229.19988632, -1198770784
GOTO 1470
1210 D = D * 1.01 + SIN(D) / 114: L = (L * 118 + 111) MOD 1000003: S = SQR(111!) + COS(111!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 110001
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 111": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 111", -3.68379799886D-09, -393091961
GOTO 210
1220 D = D * 1.01 + SIN(D) / 115: L = (L * 119 + 112) MOD 1000003: S = SQR(112!) + COS(112!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 110992
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 112": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 112", 6.90506312256D-05, -466028945
GOTO 790
1230 D = D * 1.01 + SIN(D) / 116: L = (L * 120 + 113) MOD 1000003: S = SQR(113!) + COS(113!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 111983
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 113": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 113", -5.34410819519D-09, -334529978
GOTO 1710
1240 D = D * 1.01 + SIN(D) / 117: L = (L * 121 + 114) MOD 1000003: S = SQR(114!) + COS(114!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 112974
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 114": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 114", 0.298484541312, -2047113172
GOTO 1660
1250 D = D * 1.01 + SIN(D) / 118: L = (L * 122 + 115) MOD 1000003: S = SQR(115!) + COS(115!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 113965
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 115": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 115", -84.8368591502, -264688716
GOTO 1120
1260 D = D * 1.01 + SIN(D) / 119: L = (L * 123 + 116) MOD 1000003: S = SQR(116!) + COS(116!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 114956
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 116": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 116", -8.92480328767D-10, 943570029
GOTO 640
1270 D = D * 1.01 + SIN(D) / 120: L = (L * 124 + 117) MOD 1000003: S = SQR(117!) + COS(117!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 115947
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 117": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 117", -26.6134458053, -421726124
GOTO 160
1280 D = D * 1.01 + SIN(D) / 121: L = (L * 125 + 118) MOD 1000003: S = SQR(118!) + COS(118!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 116938
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 118": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 118", 0.000939453542273, -559934573
GOTO 620
1290 D = D * 1.01 + SIN(D) / 122: L = (L * 126 + 119) MOD 1000003: S = SQR(119!) + COS(119!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 117929
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 119": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 119", 71080893.9636, -1308678504
GOTO 800
1300 D = D * 1.01 + SIN(D) / 123: L = (L * 127 + 120) MOD 1000003: S = SQR(120!) + COS(120!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 118920
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 120": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 120", -5.81425159838D-05, 363047874
GOTO 130
1310 D = D * 1.01 + SIN(D) / 124: L = (L * 128 + 121) MOD 1000003: S = SQR(121!) + COS(121!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 119911
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 121": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 121", 730520737.582, -2029446596
GOTO 1640
1320 D = D * 1.01 + SIN(D) / 125: L = (L * 129 + 122) MOD 1000003: S = SQR(122!) + COS(122!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 120902
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 122": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 122", -7.79861292114D-05, -245927388
GOTO 1270
1330 D = D * 1.01 + SIN(D) / 126: L = (L * 130 + 123) MOD 1000003: S = SQR(123!) + COS(123!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 121893
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 123": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 123", -6.30397810642D-10, -416149200
GOTO 1240
1340 D = D * 1.01 + SIN(D) / 127: L = (L * 131 + 124) MOD 1000003: S = SQR(124!) + COS(124!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 122884
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 124": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 124", -3.64287102107D-09, -1927941696
GOTO 930
1350 D = D * 1.01 + SIN(D) / 128: L = (L * 132 + 125) MOD 1000003: S = SQR(125!) + COS(125!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 123875
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 125": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 125", -193.393542779, -29029499
GOTO 1790
1360 D = D * 1.01 + SIN(D) / 129: L = (L * 133 + 126) MOD 1000003: S = SQR(126!) + COS(126!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 124866
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 126": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 126", 0.00817906900727, -1109979437
GOTO 420
1370 D = D * 1.01 + SIN(D) / 130: L = (L * 134 + 127) MOD 1000003: S = SQR(127!) + COS(127!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 125857
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 127": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 127", -0.000221830763301, -1439848519
GOTO 1690
1380 D = D * 1.01 + SIN(D) / 131: L = (L * 135 + 128) MOD 1000003: S = SQR(128!) + COS(128!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 126848
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 128": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 128", 24.490325326, 1772480928
GOTO 1420
1390 D = D * 1.01 + SIN(D) / 132: L = (L * 136 + 129) MOD 1000003: S = SQR(129!) + COS(129!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 127839
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 129": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 129", 0.188829243956, -856639167
GOTO 670
1400 D = D * 1.01 + SIN(D) / 133: L = (L * 137 + 130) MOD 1000003: S = SQR(130!) + COS(130!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 128830
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 130": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 130", -0.0500054455383, 2116556994
GOTO 1750
1410 D = D * 1.01 + SIN(D) / 134: L = (L * 138 + 131) MOD 1000003: S = SQR(131!) + COS(131!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 129821
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 131": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 131", -3.65911407862D-09, 783396171
GOTO 600
1420 D = D * 1.01 + SIN(D) / 135: L = (L * 139 + 132) MOD 1000003: S = SQR(132!) + COS(132!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 130812
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 132": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 132", 938534723.064, 505231506
GOTO 330
1430 D = D * 1.01 + SIN(D) / 136: L = (L * 140 + 133) MOD 1000003: S = SQR(133!) + COS(133!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 131803
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 133": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 133", -7.90424227263D-08, -2065558304
GOTO 1570
1440 D = D * 1.01 + SIN(D) / 137: L = (L * 141 + 134) MOD 1000003: S = SQR(134!) + COS(134!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 132794
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 134": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 134", 6066.20366284, -1915797442
GOTO 650
1450 D = D * 1.01 + SIN(D) / 138: L = (L * 142 + 135) MOD 1000003: S = SQR(135!) + COS(135!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 133785
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 135": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 135", 3.08623485412, -99308684
GOTO 880
1460 D = D * 1.01 + SIN(D) / 139: L = (L * 143 + 136) MOD 1000003: S = SQR(136!) + COS(136!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 134776
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 136": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 136", 60.7177383879, -2000545056
GOTO 540
1470 D = D * 1.01 + SIN(D) / 140: L = (L * 144 + 137) MOD 1000003: S = SQR(137!) + COS(137!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 135767
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 137": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 137", -3905539698.66, -453739580
GOTO 560
1480 D = D * 1.01 + SIN(D) / 141: L = (L * 145 + 138) MOD 1000003: S = SQR(138!) + COS(138!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 136758
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 138": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 138", 8.94625787339D-05, 1502833190
GOTO 1670
1490 D = D * 1.01 + SIN(D) / 142: L = (L * 146 + 139) MOD 1000003: S = SQR(139!) + COS(139!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 137749
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 139": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 139", -770.652659126, 202993355
GOTO 1610
1500 D = D * 1.01 + SIN(D) / 143: L = (L * 147 + 140) MOD 1000003: S = SQR(140!) + COS(140!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 138740
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 140": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 140", 73.0330002315, 1004812361
GOTO 1480
1510 D = D * 1.01 + SIN(D) / 144: L = (L * 148 + 141) MOD 1000003: S = SQR(141!) + COS(141!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 139731
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 141": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 141", 67131455.1497, -1357516560
GOTO 760
1520 D = D * 1.01 + SIN(D) / 145: L = (L * 149 + 142) MOD 1000003: S = SQR(142!) + COS(142!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 140722
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 142": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 142", 60338.1639938, -1162197446
GOTO 970
1530 D = D * 1.01 + SIN(D) / 146: L = (L * 150 + 143) MOD 1000003: S = SQR(143!) + COS(143!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 141713
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 143": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 143", 558930.333, -665014282
GOTO 1590
1540 D = D * 1.01 + SIN(D) / 147: L = (L * 151 + 144) MOD 1000003: S = SQR(144!) + COS(144!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 142704
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 144": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 144", 6418620.52228, -55345263
GOTO 900
1550 D = D * 1.01 + SIN(D) / 148: L = (L * 152 + 145) MOD 1000003: S = SQR(145!) + COS(145!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 143695
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 145": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 145", -6.92221147244D-10, 1386399312
GOTO 1540
1560 D = D * 1.01 + SIN(D) / 149: L = (L * 153 + 146) MOD 1000003: S = SQR(146!) + COS(146!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 144686
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 146": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 146", -8.16007736944D-07, -772727164
GOTO 320
1570 D = D * 1.01 + SIN(D) / 150: L = (L * 154 + 147) MOD 1000003: S = SQR(147!) + COS(147!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 145677
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 147": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 147", 20136943226.5, -1940557029
GOTO 1740
1580 D = D * 1.01 + SIN(D) / 151: L = (L * 155 + 148) MOD 1000003: S = SQR(148!) + COS(148!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 146668
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 148": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 148", -6710320864.78, -557945990
GOTO 1700
1590 D = D * 1.01 + SIN(D) / 152: L = (L * 156 + 149) MOD 1000003: S = SQR(149!) + COS(149!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 147659
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 149": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 149", -855.886381941, 1785447179
GOTO 780
1600 D = D * 1.01 + SIN(D) / 153: L = (L * 157 + 150) MOD 1000003: S = SQR(150!) + COS(150!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 148650
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 150": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 150", -0.323059356676, -1674470736
GOTO 410
1610 D = D * 1.01 + SIN(D) / 154: L = (L * 158 + 151) MOD 1000003: S = SQR(151!) + COS(151!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 149641
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 151": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 151", -83822182086.2, -1243827384
GOTO 700
1620 D = D * 1.01 + SIN(D) / 155: L = (L * 159 + 152) MOD 1000003: S = SQR(152!) + COS(152!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 150632
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 152": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 152", 3.76386702788D-06, 2084423899
GOTO 300
1630 D = D * 1.01 + SIN(D) / 156: L = (L * 160 + 153) MOD 1000003: S = SQR(153!) + COS(153!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 151623
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 153": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 153", -0.775782194288, 2006818130
GOTO 1160
1640 D = D * 1.01 + SIN(D) / 157: L = (L * 161 + 154) MOD 1000003: S = SQR(154!) + COS(154!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 152614
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 154": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 154", -55983674.7486, 66858002
GOTO 1040
1650 D = D * 1.01 + SIN(D) / 158: L = (L * 162 + 155) MOD 1000003: S = SQR(155!) + COS(155!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 153605
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 155": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 155", 98833558.1345, 1211920232
GOTO 260
1660 D = D * 1.01 + SIN(D) / 159: L = (L * 163 + 156) MOD 1000003: S = SQR(156!) + COS(156!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 154596
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 156": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 156", -650302890.299, -1807631120
GOTO 1380
1670 D = D * 1.01 + SIN(D) / 160: L = (L * 164 + 157) MOD 1000003: S = SQR(157!) + COS(157!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 155587
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 157": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 157", 6.51026797388D-07, 421553373
GOTO 590
1680 D = D * 1.01 + SIN(D) / 161: L = (L * 165 + 158) MOD 1000003: S = SQR(158!) + COS(158!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 156578
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 158": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 158", 7.17766478157D-07, 1689141138
GOTO 1090
1690 D = D * 1.01 + SIN(D) / 162: L = (L * 166 + 159) MOD 1000003: S = SQR(159!) + COS(159!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 157569
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 159": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 159", -82845.5282613, -433242130
GOTO 490
1700 D = D * 1.01 + SIN(D) / 163: L = (L * 167 + 160) MOD 1000003: S = SQR(160!) + COS(160!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(0) = D + L: L(0) = L XOR 158560
S$(0) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 160": READ A$, D1, L1: PRINT S$(0); " "; A$; D1; L1; S; D
DATA "item 160", 6509206716.64, 856753310
GOTO 1310
1710 D = D * 1.01 + SIN(D) / 164: L = (L * 168 + 161) MOD 1000003: S = SQR(161!) + COS(161!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(1) = D + L: L(1) = L XOR 159551
S$(1) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 161": READ A$, D1, L1: PRINT S$(1); " "; A$; D1; L1; S; D
DATA "item 161", -19428.0183269, 1193186292
GOTO 1190
1720 D = D * 1.01 + SIN(D) / 165: L = (L * 169 + 162) MOD 1000003: S = SQR(162!) + COS(162!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(2) = D + L: L(2) = L XOR 160542
S$(2) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 162": READ A$, D1, L1: PRINT S$(2); " "; A$; D1; L1; S; D
DATA "item 162", -4162671441.53, -517945092
GOTO 1680
1730 D = D * 1.01 + SIN(D) / 166: L = (L * 170 + 163) MOD 1000003: S = SQR(163!) + COS(163!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(3) = D + L: L(3) = L XOR 161533
S$(3) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 163": READ A$, D1, L1: PRINT S$(3); " "; A$; D1; L1; S; D
DATA "item 163", -7.6616530807D-10, -153870999
GOTO 1500
1740 D = D * 1.01 + SIN(D) / 167: L = (L * 171 + 164) MOD 1000003: S = SQR(164!) + COS(164!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(4) = D + L: L(4) = L XOR 162524
S$(4) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 164": READ A$, D1, L1: PRINT S$(4); " "; A$; D1; L1; S; D
DATA "item 164", 4.56017429272D-08, -680468177
GOTO 480
1750 D = D * 1.01 + SIN(D) / 168: L = (L * 172 + 165) MOD 1000003: S = SQR(165!) + COS(165!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(5) = D + L: L(5) = L XOR 163515
S$(5) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 165": READ A$, D1, L1: PRINT S$(5); " "; A$; D1; L1; S; D
DATA "item 165", -6.16089783839D-08, -581332725
GOTO 910
1760 D = D * 1.01 + SIN(D) / 169: L = (L * 173 + 166) MOD 1000003: S = SQR(166!) + COS(166!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(6) = D + L: L(6) = L XOR 164506
S$(6) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 166": READ A$, D1, L1: PRINT S$(6); " "; A$; D1; L1; S; D
DATA "item 166", 5.68217287189D-08, -1227643238
GOTO 370
1770 D = D * 1.01 + SIN(D) / 170: L = (L * 174 + 167) MOD 1000003: S = SQR(167!) + COS(167!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(7) = D + L: L(7) = L XOR 165497
S$(7) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 167": READ A$, D1, L1: PRINT S$(7); " "; A$; D1; L1; S; D
DATA "item 167", -2.98907789022D-09, -707796258
GOTO 660
1780 D = D * 1.01 + SIN(D) / 171: L = (L * 175 + 168) MOD 1000003: S = SQR(168!) + COS(168!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(8) = D + L: L(8) = L XOR 166488
S$(8) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 168": READ A$, D1, L1: PRINT S$(8); " "; A$; D1; L1; S; D
DATA "item 168", -1.38340660348D-08, -1069701301
GOTO 450
1790 D = D * 1.01 + SIN(D) / 172: L = (L * 176 + 169) MOD 1000003: S = SQR(169!) + COS(169!)
IF D > 1D6 THEN D = D / 1D6 ELSE D(9) = D + L: L(9) = L XOR 167479
S$(9) = LEFT$(STR$(D), 9) + MID$(STR$(L), 2) + "part 169": READ A$, D1, L1: PRINT S$(9); " "; A$; D1; L1; S; D
DATA "item 169", -0.000353540090244, 972221411
GOTO 1770
9000 FOR I% = 0 TO 9: PRINT D(I%); L(I%); S$(I%): NEXT

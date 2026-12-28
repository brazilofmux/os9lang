identification division.
program-id. gcd2.
data division.
working-storage section.
01 N00 pic V9(2) usage DISPLAY.
01 N01 pic S9(1)V9(2) usage BINARY.
01 N02 pic SV9(2) usage PACKED-DECIMAL.
01 N03 pic S9(5)V9(3) usage PACKED-DECIMAL.
01 N04 pic S9(3)V9(3) usage DISPLAY.
01 N05 pic 9(4)V9(2) usage BINARY.
01 N06 pic 9(4)V9(2) usage BINARY.
01 N07 pic 9(2) usage PACKED-DECIMAL.
01 N08 pic 9(6)V9(2) usage PACKED-DECIMAL.
01 N09 pic S9(4)V9(2) usage PACKED-DECIMAL.
01 A00 pic x(6).
01 A01 pic x(4).
01 A02 pic x(5).
01 A03 pic x(3).
01 A04 pic x(4).
01 A05 pic x(7).
01 A06 pic x(6).
01 A07 pic x(3).
01 I00 pic 9(1).
01 I01 pic 9(2).
01 I02 pic 9(3).
01 G1.
   05 G1N pic 9(4).
procedure division.
    move 0.87 to N02
    move -64577.310 to N03
    move 53 to N07
    move 7803.67 to N06
    if N02 > N03 OR N07
        display "0 T"
    else
        display "0 F"
    end-if
    move "955320" to A00
    if A00 ALPHABETIC-LOWER
        display "1 T"
    else
        display "1 F"
    end-if
    move 0.06 to N00
    if N00 ZERO
        display "2 T"
    else
        display "2 F"
    end-if
    move 860 to I02
    move "000030" to A06
    if A06 = I02
        display "3 T"
    else
        display "3 F"
    end-if
    move 769323.60 to N08
    move -50794.542 to N03
    if N08 = -7284.655
        display "4 T"
    else
        display "4 F"
    end-if
    move -491.678 to N04
    move 0.84 to N01
    if N04 = 4.02
        display "5 T"
    else
        display "5 F"
    end-if
    move 627 to I02
    move " a" to A02
    if I02 NOT > A02
        display "6 T"
    else
        display "6 F"
    end-if
    move "8559" to G1
    if G1N NUMERIC
        display "7 T"
    else
        display "7 F"
    end-if
    move 0 to N09
    if N09 NEGATIVE
        display "8 T"
    else
        display "8 F"
    end-if
    move 102 to I02
    move "B90AA" to A05
    if I02 <= A05
        display "9 T"
    else
        display "9 F"
    end-if
    move "b bA0cCc" to A00
    move "01AaB" to A02
    if A00 <= "A1aa"
        display "10 T"
    else
        display "10 F"
    end-if
    move "0 bbZ" to A01
    move "0Cacb" to A05
    if A01 >= A05
        display "11 T"
    else
        display "11 F"
    end-if
    move 5.02 to N01
    if N01 = ZERO
        display "12 T"
    else
        display "12 F"
    end-if
    move 0.99 to N00
    move 0 to N08
    if N00 < 0
        display "13 T"
    else
        display "13 F"
    end-if
    move "3204" to G1
    if G1N NOT NUMERIC
        display "14 T"
    else
        display "14 F"
    end-if
    move 9152.50 to N05
    move 5.68 to N01
    if N05 >= N01
        display "15 T"
    else
        display "15 F"
    end-if
    move 4455.42 to N06
    move 67 to N07
    if N06 > N07
        display "16 T"
    else
        display "16 F"
    end-if
    move -5.71 to N01
    move 0 to N07
    if N01 NOT > N07
        display "17 T"
    else
        display "17 F"
    end-if
    move 0 to N09
    move 0.81 to N02
    move 0 to N05
    if NOT (N09 >= N02 OR N02 <= N05) AND N05 POSITIVE
        display "18 T"
    else
        display "18 F"
    end-if
    move "A 23" to G1
    if G1N NUMERIC
        display "19 T"
    else
        display "19 F"
    end-if
    move "2 23" to G1
    if G1N NUMERIC
        display "20 T"
    else
        display "20 F"
    end-if
    move "ccBcb " to A00
    if A00 ALPHABETIC
        display "21 T"
    else
        display "21 F"
    end-if
    move 467223.42 to N08
    move -7421.140 to N03
    if N08 NOT = N03
        display "22 T"
    else
        display "22 F"
    end-if
    move 0 to N07
    move 0 to N01
    if N07 = 8.35
        display "23 T"
    else
        display "23 F"
    end-if
    move 5089.44 to N05
    move 0 to N04
    move 6 to N07
    move -3553.90 to N09
    if N05 >= N04 AND = N07
        display "24 T"
    else
        display "24 F"
    end-if
    move 0.45 to N02
    if N02 >= ZERO
        display "25 T"
    else
        display "25 F"
    end-if
    move -5983.32 to N09
    move -620.485 to N04
    if N09 > 425.174
        display "26 T"
    else
        display "26 F"
    end-if
    move 9391.86 to N09
    move 3664.42 to N05
    move 5.02 to N06
    move 206241.47 to N08
    if N09 > N05 OR NOT = N06
        display "27 T"
    else
        display "27 F"
    end-if
    move 204.79 to N09
    move 0 to N07
    move -220.403 to N04
    if N09 = N07 OR N07 >= N04 AND N04 ZERO
        display "28 T"
    else
        display "28 F"
    end-if
    move 0 to N00
    move -11.449 to N04
    if N00 >= -578.849
        display "29 T neglit=T"
    else
        display "29 F neglit=T"
    end-if
    move 6575.88 to N05
    move 6507.99 to N06
    move 85 to N07
    move -196.643 to N04
    if N05 <= N06 OR NOT < N07
        display "30 T"
    else
        display "30 F"
    end-if
    move 3.37 to N01
    if N01 = ZERO
        display "31 T"
    else
        display "31 F"
    end-if
    move 38 to N07
    if N07 >= ZERO
        display "32 T"
    else
        display "32 F"
    end-if
    move 5553.61 to N06
    move 0 to N07
    move 0 to N00
    if NOT (N06 = N07 OR N07 >= N00) AND N00 NEGATIVE
        display "33 T"
    else
        display "33 F"
    end-if
    move 901.585 to N04
    move 0.48 to N02
    move 0 to N05
    if (N04 = N02 OR NOT N02 < N05) AND NOT N05 POSITIVE
        display "34 T"
    else
        display "34 F"
    end-if
    move 0.45 to N02
    move 39922.625 to N03
    if N02 NOT = 0
        display "35 T"
    else
        display "35 F"
    end-if
    move 0.97 to N00
    if N00 NOT < ZERO
        display "36 T"
    else
        display "36 F"
    end-if
    move 52713.650 to N03
    move 0 to N08
    move 0 to N01
    if N03 = N08 AND N08 <= N01 OR N01 NEGATIVE
        display "37 T"
    else
        display "37 F"
    end-if
    move "bb" to A01
    move "ZB" to A03
    if A01 = A03
        display "38 T"
    else
        display "38 F"
    end-if
    move "aZ9 ZCaA" to A00
    move "B Z" to A04
    if A00 NOT > A04
        display "39 T"
    else
        display "39 F"
    end-if
    move -8.22 to N01
    move 804295.40 to N08
    move 6224.46 to N06
    if N01 = N08 AND N08 >= N06 OR N06 POSITIVE
        display "40 T"
    else
        display "40 F"
    end-if
    move 99 to N07
    move 833.851 to N04
    move 0.32 to N00
    move 0 to N02
    if N07 >= N04 OR NOT > N00
        display "41 T"
    else
        display "41 F"
    end-if
    move "13 8" to G1
    if G1N NUMERIC
        display "42 T"
    else
        display "42 F"
    end-if
    move 5849.98 to N06
    if N06 >= ZERO
        display "43 T"
    else
        display "43 F"
    end-if
    move low-values to A07
    if A07 <= HIGH-VALUE
        display "44 T"
    else
        display "44 F"
    end-if
    move 93 to I01
    move "caBAb0a" to A00
    if I01 >= A00
        display "45 T"
    else
        display "45 F"
    end-if
    move 105.11 to N06
    move 80 to N07
    move 8352.93 to N05
    if N06 NOT < N07 AND N07 > N05 OR N05 POSITIVE
        display "46 T"
    else
        display "46 F"
    end-if
    move 0 to N00
    move 0 to N08
    if N00 > 563843.38
        display "47 T"
    else
        display "47 F"
    end-if
    move -856.448 to N04
    if N04 NEGATIVE
        display "48 T"
    else
        display "48 F"
    end-if
    move 348 to I02
    move " c1B1" to A02
    if A02 <= I02
        display "49 T"
    else
        display "49 F"
    end-if
    move 8787.66 to N05
    move 0 to N02
    if N05 > N02
        display "50 T"
    else
        display "50 F"
    end-if
    move 6005.56 to N06
    move 87 to N07
    move 0 to N08
    move -87639.409 to N03
    if N06 < N07 OR NOT = N08
        display "51 T"
    else
        display "51 F"
    end-if
    move -7.51 to N01
    move 0 to N06
    move 598445.02 to N08
    move 96 to N07
    if NOT (N01 < N06 OR NOT = N08)
        display "52 T"
    else
        display "52 F"
    end-if
    move 5449.88 to N06
    move 0 to N08
    if N06 >= N08
        display "53 T"
    else
        display "53 F"
    end-if
    move 15306.492 to N03
    if N03 NEGATIVE
        display "54 T"
    else
        display "54 F"
    end-if
    move 71232.928 to N03
    move -754.413 to N04
    move 0.36 to N00
    move -8.09 to N01
    if N03 >= N04 AND <= N00
        display "55 T"
    else
        display "55 F"
    end-if
    move 58 to N07
    move 0 to N02
    if N07 >= -0.94
        display "56 T"
    else
        display "56 F"
    end-if
    move 982.09 to N05
    move 0 to N03
    if N05 > N03
        display "57 T"
    else
        display "57 F"
    end-if
    move 0 to N06
    move 46 to N07
    if N06 <= N07
        display "58 T"
    else
        display "58 F"
    end-if
    move "5195" to G1
    if G1N NUMERIC
        display "59 T"
    else
        display "59 F"
    end-if
    stop run.

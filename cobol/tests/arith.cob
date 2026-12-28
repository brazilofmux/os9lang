identification division.
program-id. gen1.
data division.
working-storage section.
01 N00 pic 9(2)V9(4) usage DISPLAY.
01 N01 pic S9(4) usage BINARY.
01 N02 pic S9(7)V9(5) usage DISPLAY.
01 N03 pic S9(1)V9(3) usage BINARY.
01 N04 pic 9(6)V9(4) usage DISPLAY.
01 N05 pic S9(11)V9(3) usage DISPLAY.
01 N06 pic 9(9) usage DISPLAY.
01 N07 pic S9(10)V9(4) usage BINARY.
01 N08 pic 9(10)V9(1) usage PACKED-DECIMAL.
01 N09 pic SV9(4) usage BINARY.
01 N10 pic S9(7)V9(4) usage DISPLAY.
01 N11 pic 9(10)V9(1) usage BINARY.
01 N12 pic V9(3) usage PACKED-DECIMAL.
01 N13 pic S9(10) usage PACKED-DECIMAL.
01 N14 pic 9(4) usage PACKED-DECIMAL.
01 N15 pic 9(11)V9(4) usage BINARY.
01 N16 pic 9(8)V9(6) usage DISPLAY.
01 N17 pic S9(4)V9(2) usage BINARY.
01 N18 pic S9(8)V9(3) usage DISPLAY.
01 N19 pic 9(7)V9(1) usage BINARY.
01 N20 pic S9(6)V9(5) usage PACKED-DECIMAL.
01 N21 pic 9(11)V9(6) usage BINARY.
01 N22 pic 9(1)V9(3) usage DISPLAY.
01 N23 pic S9(12)V9(1) usage BINARY.
01 K00 pic 9(5)V9(3) usage BINARY.
01 K01 pic V9(2) usage PACKED-DECIMAL.
01 K02 pic S9(2)V9(1) usage DISPLAY.
01 K03 pic S9(8)V9(1) usage BINARY.
01 K04 pic 9(7)V9(2) usage PACKED-DECIMAL.
01 K05 pic S9(8)V9(1) usage DISPLAY.
01 K06 pic S9(5)V9(4) usage PACKED-DECIMAL.
01 K07 pic 9(6)V9(3) usage BINARY.
procedure division.
    move 79.5425 to N00
    move -7506.76 to N17
    move 3852133.2 to N19
    multiply N00 by N17 giving N19
        on size error display "0 mul" " SIZE ERROR " N19
        not on size error display "0 mul" " " N19
    end-multiply
    move -544573.88226 to N02
    move -273.57 to N17
    move -0.4607 to N09
    subtract N02 from N17 giving N09 rounded
        on size error display "1 sub" " SIZE ERROR " N09
        not on size error display "1 sub" " " N09
    end-subtract
    move -21773402760.163 to N05
    move 4088626994.4 to N11
    move 4940768.7449 to N10
    move -0.319 to N03
    divide N05 by N11 giving N10 rounded remainder N03
        on size error display "2 divrem" " SIZE ERROR " N10
        not on size error display "2 divrem" " " N10
    end-divide
    display "2 divrem" " rem " N03
    move 272148610 to N06
    move 6896208406.0 to N08
    move -3.018 to N03
    divide N06 by N08 giving N03 rounded
        on size error display "3 div" " SIZE ERROR " N03
        not on size error display "3 div" " " N03
    end-divide
    move 6990 to N14
    move 8.852 to N22
    move 3614.80 to N17
    subtract N14 from N22 giving N17
        on size error display "4 sub" " SIZE ERROR " N17
        not on size error display "4 sub" " " N17
    end-subtract
    move 53002313.707686 to N16
    move 603818.42106 to N20
    move 54.0963 to N00
    subtract N16 from N20 giving N00
        on size error display "5 sub" " SIZE ERROR " N00
        not on size error display "5 sub" " " N00
    end-subtract
    move 75942400 to N06
    move -1252 to N01
    move 8329180414.2 to N11
    subtract N06 from N01 giving N11 rounded
        on size error display "6 sub" " SIZE ERROR " N11
        not on size error display "6 sub" " " N11
    end-subtract
    move 921402.0621 to N04
    move 75.3565 to N00
    move 9567720.7 to N19
    multiply N04 by N00 giving N19 rounded
        on size error display "7 mul" " SIZE ERROR " N19
        not on size error display "7 mul" " " N19
    end-multiply
    move 12979.3371 to K06
    move 0.55 to K01
    move 2540083660.7 to N11
    compute N11 rounded = K06 * K01
        on size error display "8 compute" " SIZE ERROR " N11
        not on size error display "8 compute" " " N11
    end-compute
    move -0.0281 to N09
    move 53999108.943381 to N16
    move -4609.02 to N17
    divide N09 by N16 giving N17
        on size error display "9 div" " SIZE ERROR " N17
        not on size error display "9 div" " " N17
    end-divide
    move 35773782.1 to K05
    move 73501187.5 to K03
    move 899465742 to N06
    compute N06 = K05 - K03
        on size error display "10 compute" " SIZE ERROR " N06
        not on size error display "10 compute" " " N06
    end-compute
    move 0.10 to K01
    move -17853241.2 to K05
    move -8818 to N01
    compute N01 = K01 * K05
        on size error display "11 compute" " SIZE ERROR " N01
        not on size error display "11 compute" " " N01
    end-compute
    move 1461513966.4 to N08
    move 2099349203.9 to N11
    move 0.564 to N12
    move -4463062856 to N13
    divide N08 by N11 giving N12 remainder N13
        on size error display "12 divrem" " SIZE ERROR " N12
        not on size error display "12 divrem" " " N12
    end-divide
    display "12 divrem" " rem " N13
    move 78.9 to K02
    move 396403.078 to K07
    move -9.563 to N03
    compute N03 rounded = K02 - K07
        on size error display "13 compute" " SIZE ERROR " N03
        not on size error display "13 compute" " " N03
    end-compute
    move 0.1872 to N09
    move 37202841.110 to N18
    move 4961659.0 to N19
    multiply N09 by N18 giving N19
        on size error display "14 mul" " SIZE ERROR " N19
        not on size error display "14 mul" " " N19
    end-multiply
    move -671483.24631 to N02
    move -1808239605 to N13
    move 175514.3955 to N04
    add N02 to N13 giving N04 rounded
        on size error display "15 add" " SIZE ERROR " N04
        not on size error display "15 add" " " N04
    end-add
    move -38538.9014 to K06
    move -64023211.5 to K03
    move -5200.05 to N17
    compute N17 = K06 - K03
        on size error display "16 compute" " SIZE ERROR " N17
        not on size error display "16 compute" " " N17
    end-compute
    move 7547138.6 to N19
    move -5255980.6529 to N10
    move N19 to N10
    display "17 move" " " N10
    move 3525 to N14
    move 9.796 to N03
    move 0.8895 to N09
    move 1112765886 to N13
    divide N14 by N03 giving N09 rounded remainder N13
        on size error display "18 divrem" " SIZE ERROR " N09
        not on size error display "18 divrem" " " N09
    end-divide
    display "18 divrem" " rem " N13
    move 87369043 to N06
    move 7816741912.1464 to N07
    move 1923725476 to N13
    multiply N06 by N07 giving N13
        on size error display "19 mul" " SIZE ERROR " N13
        not on size error display "19 mul" " " N13
    end-multiply
    move 0.335 to N12
    move -0.3060 to N09
    move 9486 to N01
    subtract N12 from N09 giving N01 rounded
        on size error display "20 sub" " SIZE ERROR " N01
        not on size error display "20 sub" " " N01
    end-subtract
    move 9.826 to N03
    move -4015.28 to N17
    move 52586545772.075840 to N21
    multiply N03 by N17 giving N21 rounded
        on size error display "21 mul" " SIZE ERROR " N21
        not on size error display "21 mul" " " N21
    end-multiply
    move 0.01 to K01
    move 38118.768 to K00
    move 830665.47079 to N20
    compute N20 = K01 + K00
        on size error display "22 compute" " SIZE ERROR " N20
        not on size error display "22 compute" " " N20
    end-compute
    move 68353066.995337 to N16
    move 2906520.2942 to N10
    move -2374616.41914 to N02
    add N16 to N10 giving N02
        on size error display "23 add" " SIZE ERROR " N02
        not on size error display "23 add" " " N02
    end-add
    move 92.0 to K02
    move 0.79 to K01
    move 88106.9059 to K06
    move -3365.22 to N17
    compute N17 = K02 + K01 * K06
        on size error display "24 compute" " SIZE ERROR " N17
        not on size error display "24 compute" " " N17
    end-compute
    move 7494298.55 to K04
    move 71993.4099 to K06
    move -9027147.59416 to N02
    compute N02 = K04 + K06
        on size error display "25 compute" " SIZE ERROR " N02
        not on size error display "25 compute" " " N02
    end-compute
    move 59840230732.9348 to N15
    move 2.1021 to N00
    move 5.593 to N22
    multiply N15 by N00 giving N22 rounded
        on size error display "26 mul" " SIZE ERROR " N22
        not on size error display "26 mul" " " N22
    end-multiply
    move 417120.9241 to N04
    move 1722634749.9 to N08
    move 1497320.3826 to N10
    subtract N04 from N08 giving N10 rounded
        on size error display "27 sub" " SIZE ERROR " N10
        not on size error display "27 sub" " " N10
    end-subtract
    move 92142232.670156 to N16
    move -766951.29586 to N20
    move 8111 to N14
    multiply N16 by N20 giving N14
        on size error display "28 mul" " SIZE ERROR " N14
        not on size error display "28 mul" " " N14
    end-multiply
    move 8.625 to N22
    move -2776332032 to N13
    move 1200433.8383 to N10
    subtract N22 from N13 giving N10 rounded
        on size error display "29 sub" " SIZE ERROR " N10
        not on size error display "29 sub" " " N10
    end-subtract
    move 743627383 to N06
    move 0.4908 to N09
    move 1596071420.7 to N11
    move 9.983 to N03
    divide N06 by N09 giving N11 remainder N03
        on size error display "30 divrem" " SIZE ERROR " N11
        not on size error display "30 divrem" " " N11
    end-divide
    display "30 divrem" " rem " N03
    move 27602693452.964 to N05
    move 794558.0854 to N04
    move 8305155.6448 to N10
    divide N05 by N04 giving N10 rounded
        on size error display "31 div" " SIZE ERROR " N10
        not on size error display "31 div" " " N10
    end-divide
    move -86995352519.103 to N05
    move 1371.17 to N17
    move 1343 to N01
    move 7092 to N14
    divide N05 by N17 giving N01 remainder N14
        on size error display "32 divrem" " SIZE ERROR " N01
        not on size error display "32 divrem" " " N01
    end-divide
    display "32 divrem" " rem " N14
    move 82146962155.930 to N05
    move 3557023.1952 to N10
    move 71679587.428053 to N16
    divide N05 by N10 giving N16
        on size error display "33 div" " SIZE ERROR " N16
        not on size error display "33 div" " " N16
    end-divide
    move -0.4066 to N09
    move 2402493571.3 to N08
    move N09 to N08
    display "34 move" " " N08
    move 31.4266 to N00
    move -216641.22656 to N20
    move 28099133892.286497 to N21
    move 0.7313 to N09
    divide N00 by N20 giving N21 rounded remainder N09
        on size error display "35 divrem" " SIZE ERROR " N21
        not on size error display "35 divrem" " " N21
    end-divide
    display "35 divrem" " rem " N09
    move 16347720.3 to K05
    move -51439801.3 to K03
    move -3468396938 to N13
    compute N13 = K05 * K03
        on size error display "36 compute" " SIZE ERROR " N13
        not on size error display "36 compute" " " N13
    end-compute
    move 9176601411.524677 to N21
    move 628670371610.4 to N23
    move 710161.46768 to N20
    multiply N21 by N23 giving N20 rounded
        on size error display "37 mul" " SIZE ERROR " N20
        not on size error display "37 mul" " " N20
    end-multiply
    move 5737 to N14
    move 4.552 to N22
    move 44665094715.9362 to N15
    add N14 to N22 giving N15 rounded
        on size error display "38 add" " SIZE ERROR " N15
        not on size error display "38 add" " " N15
    end-add
    move 0.208 to N12
    move 2391818201 to N13
    move N12 to N13
    display "39 move" " " N13
    move 510771720903.9 to N23
    move 54890398.983015 to N16
    move N23 to N16
    display "40 move" " " N16
    move 9.684 to N22
    move 28050243206.368 to N05
    move 54453949782.9492 to N15
    multiply N22 by N05 giving N15 rounded
        on size error display "41 mul" " SIZE ERROR " N15
        not on size error display "41 mul" " " N15
    end-multiply
    move 1136584.8072 to N10
    move 4154565.4 to N19
    move 660262.02723 to N20
    divide N10 by N19 giving N20
        on size error display "42 div" " SIZE ERROR " N20
        not on size error display "42 div" " " N20
    end-divide
    move 0.866 to N12
    move 4338467030.4 to N08
    move N12 to N08
    display "43 move" " " N08
    move 60782677676.873437 to N21
    move -4249.62 to N17
    move -0.8361 to N09
    divide N21 by N17 giving N09
        on size error display "44 div" " SIZE ERROR " N09
        not on size error display "44 div" " " N09
    end-divide
    move -9362262.363 to N18
    move -1900452285 to N13
    move N18 to N13
    display "45 move" " " N13
    move 4.619 to N22
    move 5107039.27379 to N02
    move -5729251980 to N13
    subtract N22 from N02 giving N13
        on size error display "46 sub" " SIZE ERROR " N13
        not on size error display "46 sub" " " N13
    end-subtract
    move 75211401072.772512 to N21
    move 213641904.4 to N11
    move 76514857178.4419 to N15
    move 1716765623.7923 to N07
    divide N21 by N11 giving N15 rounded remainder N07
        on size error display "47 divrem" " SIZE ERROR " N15
        not on size error display "47 divrem" " " N15
    end-divide
    display "47 divrem" " rem " N07
    move 32779653.0 to K03
    move -79.6 to K02
    move 7243825.97 to K04
    move 3.804 to N22
    compute N22 rounded = K03 + K02 * K04
        on size error display "48 compute" " SIZE ERROR " N22
        not on size error display "48 compute" " " N22
    end-compute
    move 79214558127.935 to N05
    move 2486049.9 to N19
    move N05 to N19
    display "49 move" " " N19
    move 18535198.937290 to N16
    move -63203663970.369 to N05
    move 420223.3940 to N04
    divide N16 by N05 giving N04 rounded
        on size error display "50 div" " SIZE ERROR " N04
        not on size error display "50 div" " " N04
    end-divide
    move 1.108 to N22
    move 52517226738.336981 to N21
    move 0.8066 to N09
    subtract N22 from N21 giving N09
        on size error display "51 sub" " SIZE ERROR " N09
        not on size error display "51 sub" " " N09
    end-subtract
    move 3548 to N01
    move 8295669.8 to N19
    move 92.7246 to N00
    add N01 to N19 giving N00 rounded
        on size error display "52 add" " SIZE ERROR " N00
        not on size error display "52 add" " " N00
    end-add
    move 0.12 to K01
    move 3725635.51 to K04
    move 31301996.7 to K05
    move -24698692588.996 to N05
    compute N05 = K01 - K04 * K05
        on size error display "53 compute" " SIZE ERROR " N05
        not on size error display "53 compute" " " N05
    end-compute
    move 0.732 to N12
    move 276891098 to N06
    move 44307588.520442 to N16
    move -4270887171.0757 to N07
    divide N12 by N06 giving N16 remainder N07
        on size error display "54 divrem" " SIZE ERROR " N16
        not on size error display "54 divrem" " " N16
    end-divide
    display "54 divrem" " rem " N07
    move 80951172567.4705 to N15
    move -3286392.6552 to N10
    move 2774739477 to N13
    add N15 to N10 giving N13 rounded
        on size error display "55 add" " SIZE ERROR " N13
        not on size error display "55 add" " " N13
    end-add
    move 59894.9252 to N04
    move 35989635037.136292 to N21
    move 10672785.473 to N18
    divide N04 by N21 giving N18 rounded
        on size error display "56 div" " SIZE ERROR " N18
        not on size error display "56 div" " " N18
    end-divide
    move 8600 to N01
    move 701.35 to N17
    move -7256312.11932 to N02
    add N01 to N17 giving N02 rounded
        on size error display "57 add" " SIZE ERROR " N02
        not on size error display "57 add" " " N02
    end-add
    move 931222516927.3 to N23
    move 5968724348.4 to N08
    move 4.657 to N22
    subtract N23 from N08 giving N22
        on size error display "58 sub" " SIZE ERROR " N22
        not on size error display "58 sub" " " N22
    end-subtract
    move -2871 to N01
    move 81249070.714 to N18
    move 547536.07969 to N20
    subtract N01 from N18 giving N20
        on size error display "59 sub" " SIZE ERROR " N20
        not on size error display "59 sub" " " N20
    end-subtract
    stop run.

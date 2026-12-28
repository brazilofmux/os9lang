identification division.
program-id. ged1.
data division.
working-storage section.
01 S00 pic 9(3)V9(3).
01 S01 pic S9(1)V9(3).
01 S02 pic S9(4)V9(1).
01 S03 pic SV9(2).
01 S04 pic 9(7)V9(3).
01 S05 pic S9(6)V9(2).
01 S06 pic S9(9)V9(1).
01 S07 pic 9(9)V9(1).
01 S08 pic S9(9)V9(2).
01 S09 pic 9(8)V9(1).
01 S10 pic S9(1)V9(4).
01 S11 pic S9(5)V9(3).
01 ANS pic x(12).
01 E000 pic XXXXXXX.
01 E001 pic *.***.
01 E002 pic +9.
01 E003 pic XXX.
01 E004 pic XXXXX/XXX/XX.
01 E005 pic XXX0XX/XX0XX.
01 E006 pic $$$9.999B9.
01 E007 pic Z.
01 E008 pic ZZZ9.
01 E009 pic $0$/$$,990999.99.
01 E010 pic XXXXXXXX.
01 E011 pic +$$99.99.
01 E012 pic 9999.9999.
01 E013 pic $9.99.
01 E014 pic $9909999999.99-.
01 E015 pic XX.
01 E016 pic XXXXX.
01 E017 pic XX/XX.
01 E018 pic 99999.99.
01 E019 pic 99999999.9999.
01 E020 pic XXXXX0X.
01 E021 pic *9.
01 E022 pic $$9,999.99.
01 E023 pic ZZ,9999.99 blank when zero.
01 E024 pic $$/$099/9999.
01 E025 pic XXXX0XX.
01 E026 pic +***99B99.
01 E027 pic $$.
01 E028 pic XXX.
01 E029 pic *99.9909.
01 E030 pic X/X.
01 E031 pic XX.
01 E032 pic 9999999.9999.
01 E033 pic ZZZ.99.
01 E034 pic $9.99.
01 E035 pic XXX0X.
01 E036 pic +999099999.9B99.
01 E037 pic +$$$B$$9.999.
01 E038 pic ZZ9.99.
01 E039 pic $/$$$$$$.
01 E040 pic $99+.
01 E041 pic 99/9.99.
01 E042 pic $/$,$9999.
01 E043 pic XBXXXXBX0X.
01 E044 pic $99,99 blank when zero.
01 E045 pic $$$$$$$$9.99.
01 E046 pic +999999999.999.
01 E047 pic $$$99/99.9.
01 E048 pic +*.
01 E049 pic $99999999.99.
01 E050 pic X/X/XXX.
01 E051 pic $9B999.99099.
01 E052 pic $$$$$$.9 blank when zero.
01 E053 pic XXX0XXXXX.
01 E054 pic 9,9.99.
01 E055 pic 999999.
01 E056 pic +*0****B*0***.9099.
01 E057 pic $99909.9/9CR.
01 E058 pic 9.
01 E059 pic $9B9.999DB.
procedure division.
    move "C2 Y1" to E000
    display "0 XXXXXXX [" E000 "]"
    move 0 to S06
    move S06 to E001
    display "1 *.*** [" E001 "]"
    move 0.0498 to E002
    display "2 +9 [" E002 "]"
    move "YBX2A" to E003
    display "3 XXX [" E003 "]"
    move "BY1C" to E004
    display "4 XXXXX/XXX/XX [" E004 "]"
    move "BAAZB1AY X " to E005
    display "5 XXX0XX/XX0XX [" E005 "]"
    move 89735778.07 to S08
    move S08 to E006
    display "6 $$$9.999B9 [" E006 "]"
    move 577.527 to S00
    move S00 to E007
    display "7 Z [" E007 "]"
    move 1.8623 to S10
    move S10 to E008
    display "8 ZZZ9 [" E008 "]"
    move -611.9 to E009
    display "9 $0$/$$,990999.99 [" E009 "]"
    move "XZZB" to E010
    display "10 XXXXXXXX [" E010 "]"
    move 5.8 to E011
    display "11 +$$99.99 [" E011 "]"
    move 0 to S07
    move S07 to E012
    display "12 9999.9999 [" E012 "]"
    move -5.5385 to S10
    move S10 to E013
    display "13 $9.99 [" E013 "]"
    move 738425313.0 to S06
    move S06 to E014
    display "14 $9909999999.99- [" E014 "]"
    move "CZZY 2CY" to E015
    display "15 XX [" E015 "]"
    move "Z" to E016
    display "16 XXXXX [" E016 "]"
    move "BCY2 Z" to E017
    display "17 XX/XX [" E017 "]"
    move 4082787.748 to S04
    move S04 to E018
    display "18 99999.99 [" E018 "]"
    move 2886.9 to S02
    move S02 to E019
    display "19 99999999.9999 [" E019 "]"
    move "1CA 2 X1BA1" to E020
    display "20 XXXXX0X [" E020 "]"
    move 7890.22 to E021
    display "21 *9 [" E021 "]"
    move 0 to S00
    move S00 to E022
    display "22 $$9,999.99 [" E022 "]"
    move 5297.200 to S11
    move S11 to E023
    display "23 ZZ,9999.99 [" E023 "]"
    move 224170.30 to S05
    move S05 to E024
    display "24 $$/$099/9999 [" E024 "]"
    move "Y2 " to E025
    display "25 XXXX0XX [" E025 "]"
    move 0 to S05
    move S05 to E026
    display "26 +***99B99 [" E026 "]"
    move 4 to E027
    display "27 $$ [" E027 "]"
    move "YZXB1X" to E028
    display "28 XXX [" E028 "]"
    move 0 to E029
    display "29 *99.9909 [" E029 "]"
    move "ZA2Y" to E030
    display "30 X/X [" E030 "]"
    move "2 Z" to E031
    display "31 XX [" E031 "]"
    move 0.46 to S03
    move S03 to E032
    display "32 9999999.9999 [" E032 "]"
    move -304049783.67 to S08
    move S08 to E033
    display "33 ZZZ.99 [" E033 "]"
    move 9539150.488 to S04
    move S04 to E034
    display "34 $9.99 [" E034 "]"
    move "Z Z" to E035
    display "35 XXX0X [" E035 "]"
    move -877.41 to E036
    display "36 +999099999.9B99 [" E036 "]"
    move 87098324.9 to S09
    move S09 to E037
    display "37 +$$$B$$9.999 [" E037 "]"
    move -7.8368 to S10
    move S10 to E038
    display "38 ZZ9.99 [" E038 "]"
    move 51692.302 to E039
    display "39 $/$$$$$$ [" E039 "]"
    move -278511.1 to S06
    move S06 to E040
    display "40 $99+ [" E040 "]"
    move 0 to S03
    move S03 to E041
    display "41 99/9.99 [" E041 "]"
    move 0 to S00
    move S00 to E042
    display "42 $/$,$9999 [" E042 "]"
    move "BA" to E043
    display "43 XBXXXXBX0X [" E043 "]"
    move 873404450.2 to S06
    move S06 to E044
    display "44 $99,99 [" E044 "]"
    move 0 to S05
    move S05 to E045
    display "45 $$$$$$$$9.99 [" E045 "]"
    move 1.4790 to S10
    move S10 to E046
    display "46 +999999999.999 [" E046 "]"
    move 0.8085 to S10
    move S10 to E047
    display "47 $$$99/99.9 [" E047 "]"
    move 0 to E048
    display "48 +* [" E048 "]"
    move 20133253.3 to S09
    move S09 to E049
    display "49 $99999999.99 [" E049 "]"
    move "AC2C" to E050
    display "50 X/X/XXX [" E050 "]"
    move 73160354.7 to S09
    move S09 to E051
    display "51 $9B999.99099 [" E051 "]"
    move -15031 to E052
    display "52 $$$$$$.9 [" E052 "]"
    move "XZCXACZC1A" to E053
    display "53 XXX0XXXXX [" E053 "]"
    move -2.643 to S01
    move S01 to E054
    display "54 9,9.99 [" E054 "]"
    move 709714.199 to S04
    move S04 to E055
    display "55 999999 [" E055 "]"
    move 4.894 to S01
    move S01 to E056
    display "56 +*0****B*0***.9099 [" E056 "]"
    move -709910 to E057
    display "57 $99909.9/9CR [" E057 "]"
    move 541964.9890 to E058
    display "58 9 [" E058 "]"
    move 4.1052 to S10
    move S10 to E059
    display "59 $9B9.999DB [" E059 "]"
    stop run.

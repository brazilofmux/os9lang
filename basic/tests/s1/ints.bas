DEFINT A-Z
' arithmetic, constant and not
A = 7: B = -3: C = 0
PRINT A + B; A - B; A * B; A \ B; A MOD B; -A \ B; -A MOD B; -A MOD -B
PRINT 7 + -3; 7 - -3; 7 * -3; 7 \ -3; 7 MOD -3; -7 \ -3; -7 MOD -3
PRINT A + 1; 1 + A; A - 1; 1 - A; A * 2; 2 * A; 100 \ A; A \ 100; 100 MOD A; -A; +A; - -A
PRINT A AND 5; A OR 8; A XOR 5; A EQV 5; A IMP 5; NOT A; NOT 0; NOT -1
PRINT 12 AND A; 5 IMP A; 5 EQV A; 6 AND 3; 6 OR 3; 6 XOR 3; 6 EQV 3; 6 IMP 3
PRINT A > B; A < B; A = B; A <> B; A >= B; A <= B; A = 7; 7 = A; 3 < A; 9 < A; 3 > A; 7 >= A; 7 <= A
PRINT NOT A > B; NOT (A = B); (A > B) + (A > C); (A > B) = (B < C); 1 < 2 < 3; 3 > 2 > 1; A > B > C
PRINT 2 + 3 * 4 - 5 \ 2 MOD 3; (2 + 3) * 4; 17 \ 5 * 2; 17 MOD 5 * 2; 20 \ 3 MOD 4; -7 MOD 4 + 1
PRINT 1 OR 0 AND 0; NOT 1 AND 2; 1 XOR 1 OR 1; 1 = 1 AND 2 = 2; 5 + 3 > 7 AND 2 * 2 = 4
C = 32767: PRINT C; -C; -C - 1; C - 1 + 1
D = -C - 1: PRINT D; D + 1; D \ 2; D MOD 10; D \ C; C \ D; D AND C; D OR C; D = -C - 1; D < 0
PRINT &HFF; &H7FFF; &HFFFF; &H8000; &O17; &17; 5%
PRINT 181 * 181; -181 * 181; 32767 * -1; 1 * D; D * 1; D * 0
PRINT (((((1 + (2 + (3 + (4 + (5 + A))))))))) * 2

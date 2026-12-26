ON ERROR GOTO h
DIM a(3)
s = 1.5: s = 3E+38 * 2: PRINT s: s = 3.402823E+38: PRINT s: s = s + 1E+31: PRINT s: s = 1.6E+38 * 4: PRINT s
a(2) = 7: a(2) = 1E+38 * 100: PRINT a(2): a(2) = -3E+38 - 3E+38: PRINT a(2)
d# = 2.25: d# = 1D+308 * 100: PRINT d#
l& = 5: l& = 2000000000& + 2000000000&: PRINT l&: i% = 3: i% = 32767 + s * 1E+10: PRINT i%
s = 1.17549435E-38: PRINT s: s = s / 2: PRINT s: s = 1E-45: PRINT s: s = s / 4: PRINT s: s = 1.17549429E-38: PRINT s
s = 2: FOR i% = 1 TO 200: s = s * 4: NEXT: PRINT s
END
h: PRINT "<"; ERR; ">"; : i% = 200: RESUME NEXT

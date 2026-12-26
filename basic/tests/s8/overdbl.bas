ON ERROR GOTO h
DIM a#(2)
d# = 1 / 3#: d# = 1D+308 * 100: PRINT d#: d# = d# + 1D+308 + 1D+308: PRINT d#
a#(1) = 1 / 7#: e# = 1.7D+308: a#(1) = e# * 1.1: PRINT a#(1): a#(1) = -e# - e#: PRINT a#(1)
END
h: PRINT "<"; ERR; ">"; : RESUME NEXT

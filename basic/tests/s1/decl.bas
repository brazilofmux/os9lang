CONST one% = 1, two = one% + 1, big = two * 1000
DIM a%, b AS INTEGER
DEFINT I-K, Z
a% = 5: b = 6: i = 7: k = 8: z = 9
SWAP a%, b
PRINT a%; b; i; k; z; big; two
LET a% = a% * two: PRINT a%
REM a comment: PRINT 1
PRINT 1: REM another
PRINT 2 ' and one more
this.is.a.long.name.with.dots% = 3: PRINT THIS.IS.A.LONG.NAME.WITH.DOTS%
x% = 1: X% = X% + 1: PRINT x%
I%=1:J%=2:IF I%<J% THEN PRINT"tight"ELSE PRINT"no"

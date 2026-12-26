' FOR with a local, a parameter, a STATIC, a shared variable, of each type
DIM SHARED g%, g&, g!, g#
loc
par 1, 2, 3, 4
FOR i = 1 TO 2: stat: NEXT
shr
PRINT cnt%; cnt2&; cnt3!; cnt4#
SUB loc
  FOR a% = 1 TO 3: PRINT a%; : NEXT
  FOR a% = 5 TO 1 STEP -2: PRINT a%; : NEXT
  FOR a% = 1 TO 6 STEP 2: PRINT a%; : NEXT: PRINT a%
  FOR a& = 100000 TO 100003: PRINT a&; : NEXT: PRINT a&
  FOR a! = 1 TO 2 STEP .25: PRINT a!; : NEXT: PRINT a!
  FOR a# = 0 TO .5 STEP .1#: PRINT a#; : NEXT: PRINT a#
  FOR a% = 3 TO 1: PRINT "no": NEXT
  FOR a! = 3 TO 1: PRINT "no": NEXT
  FOR a% = 1 TO 2: FOR b% = 1 TO 2: PRINT a% * 10 + b%; : NEXT b%, a%: PRINT
  FOR a% = 32765 TO 32766: PRINT a%; : NEXT: PRINT a%
END SUB
SUB par (a%, b&, c!, d#)
  FOR a% = 1 TO 3: PRINT a%; : NEXT: PRINT a%
  FOR a% = 1 TO 5 STEP 2: PRINT a%; : NEXT: PRINT a%
  FOR b& = 40000 TO 40002: PRINT b&; : NEXT: PRINT b&
  FOR c! = 1 TO 0 STEP -.5: PRINT c!; : NEXT: PRINT c!
  FOR d# = 1 TO 2 STEP .5: PRINT d#; : NEXT: PRINT d#
END SUB
SUB stat STATIC
  t% = t% + 1: PRINT "stat"; t%;
  FOR a% = 1 TO 3: s! = s! + a%: NEXT
  FOR c! = 1 TO 2: s! = s! + c!: NEXT: PRINT s!; a%; c!
END SUB
SUB shr
  FOR g% = 1 TO 2: PRINT g%; : NEXT
  FOR g& = 1 TO 2: PRINT g&; : NEXT
  FOR g! = 1 TO 2: PRINT g!; : NEXT
  FOR g# = 1 TO 2: PRINT g#; : NEXT: PRINT g%; g&; g!; g#
END SUB
FUNCTION cnt%
  FOR cnt% = 1 TO 5: NEXT
END FUNCTION
FUNCTION cnt2&
  FOR cnt2& = 1 TO 50000 STEP 10000: NEXT
END FUNCTION
FUNCTION cnt3!
  FOR cnt3! = 1 TO 5 STEP .5: NEXT
END FUNCTION
FUNCTION cnt4#
  FOR cnt4# = 1 TO 5 STEP .1: NEXT
END FUNCTION

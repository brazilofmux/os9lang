' The Byte sieve, ten times: 1899 primes
DEFINT A-Z
CONST size = 8190
DIM flags(size)
PRINT "10 iterations"
t! = TIMER
FOR iter = 1 TO 10
   count = 0
   FOR i = 0 TO size: flags(i) = 1: NEXT
   FOR i = 0 TO size
      IF flags(i) THEN
         prime = i + i + 3
         FOR k = i + prime TO size STEP prime: flags(k) = 0: NEXT
         count = count + 1
      END IF
   NEXT
NEXT
PRINT count; "primes"
PRINT "About"; INT(TIMER - t! + .5); "seconds"

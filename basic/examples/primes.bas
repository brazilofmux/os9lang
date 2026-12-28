' The primes up to 60,000: an array of 60K, more than fits in a program's 64K
DEFINT A-Z
CONST size = 30000
DIM flags(size)                    ' flags(i) is for the number 2 * i + 1
PRINT "This takes a minute or two."
FOR i = 1 TO 122
   IF flags(i) = 0 THEN
      p = i + i + 1
      FOR k& = i + p TO size STEP p: flags(k&) = 1: NEXT
   END IF
NEXT
count = 1                          ' 2
FOR i = 1 TO size - 1
   IF flags(i) = 0 THEN count = count + 1: last = i
NEXT
PRINT count; "primes up to 60,000; the last one is"; 2& * last + 1

' Records, SUBs, DATA and PRINT USING
TYPE sale
   what AS STRING * 12
   number AS INTEGER
   price AS SINGLE
END TYPE

READ n
DIM s(1 TO n) AS sale
FOR i = 1 TO n
   READ w$, s(i).number, s(i).price
   s(i).what = w$
NEXT
sort s(), n
total# = 0
FOR i = 1 TO n
   sum = s(i).number * s(i).price
   PRINT USING "\          \ ### at ###.##  $$#,###.##"; s(i).what; s(i).number; s(i).price; sum
   total# = total# + sum
NEXT
PRINT USING "Total                     $$#,###.##"; total#
END

DATA 5, joystick, 12, 19.95, disk drive, 3, 349.5, monitor, 2, 299
DATA cable, 40, 4.75, "tape, blank", 25, 1.99

' the largest amounts first
SUB sort (s() AS sale, n)
   FOR i = 1 TO n - 1
      FOR k = i + 1 TO n
         IF s(k).number * s(k).price > s(i).number * s(i).price THEN SWAP s(i), s(k)
      NEXT
   NEXT
END SUB

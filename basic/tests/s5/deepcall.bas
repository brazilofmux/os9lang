' how deep: 60 calls fit; without an end it is an error, with what was printed kept
DIM SHARED d%
down 60: PRINT d%
forever 1
SUB down (n%)
  d% = d% + 1: IF n% > 1 THEN down n% - 1
END SUB
SUB forever (n%)
  s$ = s$ + "x": forever n% + 1
END SUB

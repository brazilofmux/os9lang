' Beethoven's Ode to Joy: PLAY; and a siren: SOUND
PRINT "Ode to Joy"
PLAY "T140 O3 L4 MN"
FOR i = 1 TO 2
   PLAY "E E F G  G F E D  C C D E"
   IF i = 1 THEN PLAY "E. D8 D2" ELSE PLAY "D. C8 C2"
NEXT
PLAY "D D E C  D E8 F8 E C  D E8 F8 E D  C D <G2>"
PLAY "E E F G  G F E D  C C D E  D. C8 C2"
PRINT "and a siren"
FOR i = 1 TO 3
   FOR f = 500 TO 1000 STEP 50: SOUND f, .5: NEXT
   FOR f = 1000 TO 500 STEP -50: SOUND f, .5: NEXT
NEXT

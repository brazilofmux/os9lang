' Guess a number
RANDOMIZE TIMER
DO
   secret = INT(RND * 100) + 1: tries = 0
   PRINT "I have a number from 1 to 100."
   DO
      INPUT "Your guess"; g
      tries = tries + 1
      IF g < secret THEN PRINT "Too low." ELSE IF g > secret THEN PRINT "Too high."
   LOOP UNTIL g = secret
   PRINT "That is it, after"; tries; "tries."
   INPUT "Again"; a$
LOOP WHILE UCASE$(LEFT$(a$, 1)) = "Y"

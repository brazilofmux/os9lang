' Keeps notes in the file my.notes: files and ON ERROR
ON ERROR GOTO trouble
DO
   PRINT "add, list or quit";
   LINE INPUT "? "; c$
   SELECT CASE LCASE$(LEFT$(c$, 1))
      CASE "a"
         LINE INPUT "Note: "; t$
         OPEN "my.notes" FOR APPEND AS #1
         PRINT #1, DATE$; " "; t$
         CLOSE #1
      CASE "l"
         n = 0
         OPEN "my.notes" FOR INPUT AS #1
         DO UNTIL EOF(1)
            LINE INPUT #1, t$
            n = n + 1: PRINT n; t$
         LOOP
nothing:
         CLOSE #1
      CASE "q"
         END
   END SELECT
LOOP

trouble:
   IF ERR = 53 THEN PRINT "There are no notes yet.": RESUME nothing
   PRINT "Error"; ERR
   END

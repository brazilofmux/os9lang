       IDENTIFICATION DIVISION.
       PROGRAM-ID. FLOW.
      * Sections, paragraphs, PERFORM in all its forms, GO TO, EXIT
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. COCO.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77  I       PIC 99.
       77  J       PIC S9(4) COMP.
       77  K       PIC S9(4) COMP-5.
       77  N       PIC 9 VALUE 3.
       77  STEPS   PIC S9V9 VALUE .5.
       77  X       PIC S9(3)V9.
       77  LONG-LINE PIC X(60) VALUE "THIS LITERAL GOES ON TO THE LAST C
      -    "LUMN, AND HERE".
       PROCEDURE DIVISION.
       FIRST-ONE SECTION.
           DISPLAY "IN THE SECTION, BEFORE ITS PARAGRAPHS".
       P1.
           DISPLAY "P1". PERFORM P3 THRU P5.
           PERFORM P4 3 TIMES. PERFORM P4 N TIMES.
           PERFORM P2.
           PERFORM SECOND-ONE.
           PERFORM LOOP VARYING I FROM 1 BY 1 UNTIL I > 3
               AFTER J FROM 5 BY -2 UNTIL J < 0.
           DISPLAY "AFTER: " I " " J.
           GO TO P6.
       P2.
           DISPLAY "P2".
       P3.
           DISPLAY "P3". IF N = 3 GO TO P5.
       P4.
           DISPLAY "P4".
       P5.
           EXIT.
       P6.
           PERFORM VARYING X FROM 1 BY STEPS UNTIL X > 3
               DISPLAY X NO ADVANCING
               IF X = 2 EXIT PERFORM CYCLE END-IF
               DISPLAY "," NO ADVANCING
           END-PERFORM
           DISPLAY " ".
           PERFORM WITH TEST AFTER VARYING K FROM 1 BY 1 UNTIL K >= 3
               DISPLAY "AFTER " K
           END-PERFORM.
           PERFORM UNTIL K = 0
               SUBTRACT 1 FROM K
               DISPLAY "STILL HERE"
           END-PERFORM.
           IF K = 0 IF N = 3 NEXT SENTENCE ELSE DISPLAY "NO"
               ELSE DISPLAY "NOR THIS". DISPLAY "NEXT SENTENCE, " K.
           MOVE 5 TO N.
           PERFORM 2 TIMES
               PERFORM N TIMES
                   SUBTRACT 1 FROM N
                   DISPLAY N NO ADVANCING
               END-PERFORM
               MOVE 2 TO N
           END-PERFORM
           DISPLAY "!".
           PERFORM P7 THRU P7-END VARYING I FROM 0 BY 1 UNTIL I > 4.
           DISPLAY LONG-LINE.
           PERFORM MIXED IN SECOND-ONE.
           STOP RUN.
       P7.
           GO TO P7A P7B P7C DEPENDING ON I.
           DISPLAY "NONE FOR " I. GO TO P7-END.
       P7A. DISPLAY "A".
       P7-END. EXIT.
       P7B. DISPLAY "B". GO TO P7-END.
       P7C.
           DISPLAY "C". GO TO P7-END.
       LOOP.
           DISPLAY I " " J.
       SECOND-ONE SECTION.
       S1.
           DISPLAY "S1".
           IF N = 3 EXIT SECTION.
           DISPLAY "NOT HERE".
       MIXED.
           DISPLAY "MIXED".
           IF N = 2 EXIT PARAGRAPH END-IF
           DISPLAY "NOR HERE".

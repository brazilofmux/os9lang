      * Programs in other files: they share what is EXTERNAL; CANCEL closes a file; switches; a missing argument
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SEVERAL.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           SWITCH-2 IS SW2 ON STATUS IS SW2-ON OFF IS SW2-OFF.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 COMMON-DATA EXTERNAL.
          03 TOTAL PIC 9(6).
          03 LAST-NAME PIC X(8).
       01 WHAT PIC X(5).
       01 LINE-1 PIC X(12).
       01 K PIC 99.
       PROCEDURE DIVISION.
       MAIN-1.
           MOVE 0 TO TOTAL.
           IF SW2-OFF DISPLAY "off". SET SW2 TO ON.
           MOVE "write" TO WHAT. MOVE "one" TO LINE-1.
           CALL "logger" USING WHAT LINE-1.
           MOVE "two" TO LINE-1. CALL "logger" USING WHAT LINE-1.
           CANCEL "logger".
           MOVE "read" TO WHAT.
           PERFORM 3 TIMES CALL "logger" USING WHAT LINE-1
             DISPLAY LINE-1 END-PERFORM.
           DISPLAY TOTAL " " LAST-NAME.
           CALL "SECOND" USING K. DISPLAY K.
           CALL "SECOND". DISPLAY K. DISPLAY TOTAL.
           CALL "logger".
           CALL "NOT-THERE".
           DISPLAY "never".

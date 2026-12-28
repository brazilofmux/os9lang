       IDENTIFICATION DIVISION.
       PROGRAM-ID. TEXTR.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 X PIC X(6) VALUE "00".
       01 A PIC X(5) VALUE "00x".
       01 L PIC 99 VALUE 2.
       01 K PIC 9 VALUE 3.
       01 G.
          03 T PIC X OCCURS 1 TO 6 DEPENDING ON K.
       01 M PIC S9 VALUE -2.
       01 Q PIC S99 SIGN LEADING SEPARATE VALUE -31.
       01 R PIC S99 VALUE -45.
       01 S PIC X(8) VALUE "a2b2c".
       01 N PIC 99 VALUE 0.
       PROCEDURE DIVISION.
           IF FUNCTION TRIM(X) = ZEROS DISPLAY "1 ok" ELSE
             DISPLAY "1 wrong".
           IF A(1:L) = ZEROS DISPLAY "2 ok" ELSE DISPLAY "2 wrong".
           MOVE "000" TO G.
           IF G = ZEROS DISPLAY "3 ok" ELSE DISPLAY "3 wrong".
           MOVE "111" TO G.
           IF G = ALL "1" DISPLAY "4 ok" ELSE DISPLAY "4 wrong".
           INSPECT S TALLYING N FOR ALL M.
           DISPLAY "5 " N.
           MOVE 0 TO N.
           INSPECT S TALLYING N FOR CHARACTERS BEFORE INITIAL M.
           DISPLAY "6 " N.
           INSPECT S REPLACING ALL M BY "z". DISPLAY "7 " S.
           MOVE "x3131y" TO S.
           INSPECT S REPLACING FIRST Q BY R. DISPLAY "8 " S.
           INSPECT S CONVERTING Q TO R. DISPLAY "9 " S.
           STOP RUN.

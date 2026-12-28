       IDENTIFICATION DIVISION.
       PROGRAM-ID. WRONGSCR.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  A PIC X(3).
       01  T.
           05  C PIC X OCCURS 3.
       SCREEN SECTION.
       01  S.
           05  LINE 1 PIC X(3).
           05  LINE 2 USING A.
           05  LINE 3 PIC X(3) FROM A USING A.
           05  LINE 4 PIC X TO C.
           05  LINE 5 PIC X(90) TO A.
           05  LINE 6 PIC X(3) TO "abc".
           05  LINE 7 VALUE "x" FOREGROUND-COLOR 9.
           05  LINE 8 VALUE "x" SPARKLE.
           05  LINE 9 VALUE "good".
       PROCEDURE DIVISION.
           MOVE S TO A.
           DISPLAY A S.
           DISPLAY S WITH HIGHLIGHT.
           ACCEPT A AT 0101 WITH SPARKLE.
           STOP RUN.

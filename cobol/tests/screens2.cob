      * groups in groups, a screen somewhere else, FROM with TO, FULL,
      * REQUIRED, JUSTIFIED, SIGN SEPARATE, ERASE, CRT STATUS, CURSOR
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SCREENS2.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           CRT STATUS IS CRT-ST
           CURSOR IS CUR.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  CRT-ST PIC X(4).
       01  CUR PIC 9(6) VALUE 003007.
       01  A PIC X(5) VALUE "first".
       01  B PIC X(5) VALUE "abcde".
       01  N1 PIC S9(3) VALUE -7.
       01  N2 PIC 9(3) VALUE 0.
       01  J PIC X(6).
       01  L PIC 99 VALUE 14.
       01  HOW PIC X(4).
       SCREEN SECTION.
       01  HEAD.
           05  VALUE "X" LINE 1 COL 1.
           05  VALUE "Y" LINE 2 COL 3.
       01  S1.
           05  LINE 2 COLUMN 5 PIC X(5) USING A.
           05  LINE 3 COLUMN 5 PIC X(5) USING B.
       01  S2.
           05  G LINE 5 COLUMN 10 FOREGROUND-COLOR 2 AUTO.
               10  VALUE "Sign:".
               10  COLUMN PLUS 2 PIC S9(3) USING N1
                   SIGN LEADING SEPARATE.
               10  G2 LINE PLUS 1 UNDERLINE.
                   15  COLUMN 10 VALUE "Full:".
                   15  COLUMN PLUS 2 PIC ZZ9 USING N2 FULL.
           05  LINE 7 COLUMN 10 PIC X(6) TO J JUSTIFIED RIGHT REQUIRED.
           05  LINE 8 COLUMN 10 PIC X(5) FROM A TO B.
           05  LINE L COLUMN 10 VALUE "tail" ERASE EOL.
       PROCEDURE DIVISION.
           DISPLAY HEAD AT 1005.
           DISPLAY S1.
           ACCEPT S1.
           DISPLAY "1 " AT 1501 CRT-ST " " CUR " " A B.
           ACCEPT S1 ON EXCEPTION MOVE "EXC" TO HOW
               NOT ON EXCEPTION MOVE "OK" TO HOW END-ACCEPT.
           DISPLAY "2 " LINE 16 CRT-ST " " HOW A B.
           ACCEPT S1 ON ESCAPE MOVE "ESC" TO HOW END-ACCEPT.
           DISPLAY "3 " AT LINE 17 COLUMN 1 CRT-ST " " HOW A B.
           DISPLAY S2.
           ACCEPT S2.
           DISPLAY "4 " AT 1801 N1 " " N2 " [" J "] " B.
           ACCEPT HEAD.
           DISPLAY "5 " AT 1901 CRT-ST.
           DISPLAY "gone" AT 2001 "here" AT 2005.
           DISPLAY SPACE AT 2001.
           DISPLAY "end" AT 2201 WITH BLINK.
           STOP RUN.

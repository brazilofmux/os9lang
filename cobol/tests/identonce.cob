       IDENTIFICATION DIVISION.
       PROGRAM-ID. IDENTONC.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  T.
           05 N PIC 99 OCCURS 9 INDEXED BY K.
       01  A PIC 9.
       01  R PIC 99.
       01  D.
           05 E PIC X OCCURS 9.
       01  P.
           05 F PIC 99 OCCURS 9.
       01  Z PIC X(6).
       01  Q PIC 9.
       01  X PIC X(9) VALUE "a,ba,,aab".
       01  Y PIC X(5) VALUE "3,7,5".
       PROCEDURE DIVISION.
           MOVE ZEROS TO T. MOVE 1 TO A.
           INSPECT X TALLYING A FOR ALL "," N (A) FOR ALL "a".
           DISPLAY "INSP " A " " T.
           MOVE ZEROS TO T. MOVE 1 TO A.
           UNSTRING Y DELIMITED BY "," INTO A N (A).
           DISPLAY "UNS  " A " " T.
           MOVE ZEROS TO T. MOVE 1 TO A.
           UNSTRING Y DELIMITED BY "," INTO A TALLYING IN N (A).
           DISPLAY "UNST " A " " T.
           MOVE "170203040506070809" TO T. MOVE 1 TO A.
           DIVIDE N (A) BY 5 GIVING A REMAINDER R.
           DISPLAY "DIV  " A " " R.
           MOVE "170203040506070809" TO T. MOVE 1 TO A.
           DIVIDE N (A) BY 5 GIVING A REMAINDER N (A).
           DISPLAY "DIVR " A " " T.
           MOVE 0 TO Q. SET K TO 1. SET K DOWN BY 1.
           SEARCH N AT END MOVE 1 TO Q WHEN N (K) = 5 MOVE 2 TO Q.
           DISPLAY "SRCH " Q.
           SET K TO 2. MOVE 0 TO Q.
           SEARCH N AT END MOVE 1 TO Q WHEN N (K) = 5 MOVE 2 TO Q.
           DISPLAY "SRCH " Q.
           SET K TO 9. SET K UP BY 1.
           SEARCH N AT END MOVE 1 TO Q WHEN N (K) = 5 MOVE 2 TO Q.
           DISPLAY "SRCH " Q.
           MOVE ALL "-" TO D. MOVE ZEROS TO P. MOVE 1 TO A.
           UNSTRING Y DELIMITED BY "," INTO A DELIMITER IN E (A)
               COUNT IN F (A) A DELIMITER IN E (A) COUNT IN F (A).
           DISPLAY "DEL  " A " " D " " P.
           MOVE "020900000000000000" TO T. MOVE 1 TO A.
           UNSTRING Y DELIMITED BY "," INTO A POINTER N (A).
           DISPLAY "PTR  " A " " T.
           MOVE "020900000000000000" TO T. MOVE 1 TO A.
           MOVE SPACES TO Z.
           STRING "2" DELIMITED BY SIZE INTO A POINTER F (1).
           MOVE 1 TO A.
           STRING "3" DELIMITED BY SIZE INTO Z POINTER N (A).
           DISPLAY "STR  " A " " T " " Z "|".
           STOP RUN.

       IDENTIFICATION DIVISION.
       PROGRAM-ID. SETONCE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  T.
           05 N PIC 9 OCCURS 5 INDEXED BY I J.
       01  CT.
           05 C PIC 99 OCCURS 3.
       01  X PIC X(9) VALUE "a,ba,,aab".
       01  A PIC 9 VALUE 1.
       01  B PIC 9 VALUE 2.
       01  P PIC 9.
       01  Q PIC 9.
       PROCEDURE DIVISION.
           MOVE "35124" TO T.
           SET I TO 1.
           SET I J TO N (I).
           SET P TO I. SET Q TO J.
           DISPLAY "TO   " P Q.
           SET I TO 3. SET J TO 1.
           SET I J UP BY N (I).
           SET P TO I. SET Q TO J.
           DISPLAY "UP   " P Q.
           SET I TO 4. SET J TO 5.
           SET I J DOWN BY N (I).
           SET P TO I. SET Q TO J.
           DISPLAY "DOWN " P Q.
           MOVE ZEROS TO CT.
           INSPECT X TALLYING C (A) FOR ALL "," C (B) FOR ALL "a".
           DISPLAY "INSP " C (1) C (2) C (3).
           MOVE ZEROS TO CT.
           INSPECT X TALLYING C (1) FOR ALL "," "b"
               C OF CT (B) FOR ALL "a".
           DISPLAY "INSP " C (1) C (2) C (3).
           SET I TO 2. SET J TO 3.
           SET I J UP BY I.
           SET P TO I. SET Q TO J.
           DISPLAY "SELF " P Q.
           SET I TO 2. SET J TO 5.
           SET J I DOWN BY I.
           SET P TO I. SET Q TO J.
           DISPLAY "SELF " P Q.
           MOVE 2 TO P. MOVE 9 TO Q.
           SET P Q DOWN BY P.
           DISPLAY "SELF " P Q.
           STOP RUN.

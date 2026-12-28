      *> a table of xBase's, without an index: it is made
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FROMXB.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PEOPLE ASSIGN TO "fromxb" INDEXED
               ACCESS DYNAMIC RECORD KEY CODE-1
               FILE STATUS ST.
           SELECT WRONG1 ASSIGN TO "fromxb" RELATIVE FILE STATUS ST.
           SELECT WRONG2 ASSIGN TO "fromxb.dbf" INDEXED
               RECORD KEY W2-NAME FILE STATUS ST.
           SELECT WRONG3 ASSIGN TO "nopeople" RELATIVE FILE STATUS ST.
       DATA DIVISION.
       FILE SECTION.
       COPY PEOPLE REPLACING CODE BY CODE-1 FROMXB BY PEOPLE
           FROMXB-RECORD BY PEOPLE-RECORD.
       FD  WRONG1.
       01  W1.
           05  W1-CODE PIC 9(4).
           05  W1-NAME PIC X(12).
       FD  WRONG2.
       01  W2.
           05  W2-CODE PIC S9(4).
           05  W2-NAME PIC X(12).
           05  W2-DATE PIC 9(8).
           05  W2-DUES PIC S9(4)V99.
           05  W2-TALL PIC S9V99.
           05  W2-PAID PIC X.
           05  W2-MORE PIC X(10).
       FD  WRONG3.
       01  W3 PIC X.
       WORKING-STORAGE SECTION.
       01  ST PIC XX.
       PROCEDURE DIVISION.
       MAIN.
           OPEN INPUT WRONG1. DISPLAY "other fields " ST.
           OPEN INPUT WRONG3. DISPLAY "no table " ST.
           OPEN INPUT PEOPLE. DISPLAY "open " ST.
           PERFORM LISTING.
           CLOSE PEOPLE.
           OPEN I-O PEOPLE. DISPLAY "again " ST.
           MOVE 3 TO CODE-1. READ PEOPLE. PERFORM SHOW.
           MOVE 19061209 TO F-DATE. MOVE -.25 TO TALL.
           MOVE "T" TO PAID. REWRITE PEOPLE-RECORD.
           DISPLAY "rewrite " ST.
           MOVE 12345 TO DUES. MOVE 9999 TO CODE-1.
           WRITE PEOPLE-RECORD INVALID KEY DISPLAY "?" END-WRITE.
           DISPLAY "write " ST.
           MOVE -9999 TO CODE-1.
           WRITE PEOPLE-RECORD.
           DISPLAY "too large " ST.
           MOVE 0 TO CODE-1. DELETE PEOPLE. DISPLAY "delete " ST.
           CLOSE PEOPLE.
           OPEN INPUT WRONG2. DISPLAY "other key " ST.
           OPEN INPUT PEOPLE. PERFORM LISTING. CLOSE PEOPLE.
           STOP RUN.
       LISTING.
           PERFORM UNTIL ST NOT < "10"
               READ PEOPLE NEXT AT END DISPLAY "end"
                   NOT AT END PERFORM SHOW
               END-READ
           END-PERFORM.
       SHOW.
           DISPLAY ST " " CODE-1 " " NAME " " F-DATE " " DUES " " TALL
               " " PAID " " MORE-NOTES.

      *> Two files of one program are two users of a table: who may open it,
      *> and what a lock does
       IDENTIFICATION DIVISION.
       PROGRAM-ID. LOCKS.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT A ASSIGN TO "LK" INDEXED ACCESS DYNAMIC
               RECORD KEY A-NO SHARING WITH ALL OTHER
               LOCK MODE IS MANUAL WITH LOCK ON MULTIPLE RECORDS
               FILE STATUS ST.
           SELECT B ASSIGN TO "LK" INDEXED ACCESS DYNAMIC
               RECORD KEY B-NO SHARING WITH ALL OTHER
               LOCK MODE IS MANUAL FILE STATUS ST.
           SELECT C ASSIGN TO "LK" INDEXED ACCESS DYNAMIC
               RECORD KEY C-NO LOCK MODE IS AUTOMATIC FILE STATUS ST.
           SELECT D ASSIGN TO "LK" INDEXED ACCESS DYNAMIC
               RECORD KEY D-NO FILE STATUS ST.
           SELECT OPTIONAL E ASSIGN TO "LKE" INDEXED ACCESS DYNAMIC
               RECORD KEY E-NO SHARING ALL FILE STATUS ST.
           SELECT R ASSIGN TO "LKR" RELATIVE ACCESS DYNAMIC
               RELATIVE KEY RN LOCK MODE MANUAL FILE STATUS ST.
           SELECT Q ASSIGN TO "LKR" RELATIVE ACCESS DYNAMIC
               RELATIVE KEY QN LOCK MODE MANUAL FILE STATUS ST.
       DATA DIVISION.
       FILE SECTION.
       FD A. 01 A-REC. 05 A-NO PIC 99. 05 A-WHAT PIC X(6).
       FD B. 01 B-REC. 05 B-NO PIC 99. 05 B-WHAT PIC X(6).
       FD C. 01 C-REC. 05 C-NO PIC 99. 05 C-WHAT PIC X(6).
       FD D. 01 D-REC. 05 D-NO PIC 99. 05 D-WHAT PIC X(6).
       FD E. 01 E-REC. 05 E-NO PIC 99. 05 E-WHAT PIC X(6).
       FD R. 01 R-REC PIC X(4).
       FD Q. 01 Q-REC PIC X(4).
       WORKING-STORAGE SECTION.
       01 ST PIC XX. 01 I PIC 99. 01 RN PIC 9(4). 01 QN PIC 9(4).
       PROCEDURE DIVISION.
       MAIN.
           OPEN OUTPUT A.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 12
             MOVE I TO A-NO MOVE "old" TO A-WHAT WRITE A-REC
           END-PERFORM.
           OPEN I-O B. DISPLAY "beside OUTPUT " ST.
           CLOSE A.
           OPEN I-O A. DISPLAY "A " ST.
           OPEN I-O D. DISPLAY "D wants it alone " ST.
           OPEN I-O SHARING WITH NO OTHER B. DISPLAY "B, too " ST.
           OPEN I-O B C. DISPLAY "B and C " ST.
      *>   manual locks
           MOVE 1 TO A-NO. READ A WITH LOCK. DISPLAY "A locks 1 " ST.
           MOVE 1 TO B-NO. READ B. DISPLAY "B reads 1 " ST.
           READ B RETRY 2 TIMES. DISPLAY "twice more " ST.
           READ B RETRY FOR 1 SECONDS. DISPLAY "a second more " ST.
           READ B IGNORING LOCK. DISPLAY "ignoring " ST " " B-WHAT.
           MOVE "bad" TO B-WHAT. REWRITE B-REC.
           DISPLAY "B rewrites 1 " ST.
           DELETE B. DISPLAY "B deletes 1 " ST.
           READ A. DISPLAY "A reads 1 " ST " " A-WHAT.
           MOVE 2 TO A-NO. READ A WITH LOCK.
           MOVE 1 TO B-NO. READ B. DISPLAY "1 is still A's " ST.
           START B KEY NOT < B-NO. DISPLAY "START " ST.
           READ B NEXT ADVANCING ON LOCK.
           DISPLAY "next that is free " ST " " B-NO.
           MOVE 0 TO B-NO. START B KEY > B-NO.
           READ B NEXT. DISPLAY "next " ST.
           UNLOCK A RECORDS.
           READ B NEXT. DISPLAY "after UNLOCK " ST " " B-NO.
      *>   one lock at a time
           READ B WITH LOCK. MOVE 5 TO B-NO. READ B WITH LOCK.
           MOVE 1 TO A-NO. READ A. DISPLAY "B gave 1 back " ST.
           MOVE 5 TO A-NO. READ A. DISPLAY "and has 5 " ST.
           MOVE "new" TO B-WHAT. REWRITE B-REC.
           READ A. DISPLAY "after REWRITE " ST " " A-WHAT.
           MOVE 20 TO B-NO. WRITE B-REC WITH LOCK.
           MOVE 20 TO A-NO. READ A. DISPLAY "B's new one " ST.
           CLOSE B. READ A. DISPLAY "B is closed " ST " " A-WHAT.
      *>   automatic ones
           MOVE 3 TO C-NO. READ C. MOVE 3 TO A-NO. READ A.
           DISPLAY "C reads 3, A " ST.
           MOVE 4 TO C-NO. READ C. READ A. DISPLAY "C reads 4 " ST.
           DELETE C. DISPLAY "C deletes 4 " ST.
           MOVE 4 TO A-NO. READ A. DISPLAY "A reads 4 " ST.
      *>   more than 8
           PERFORM VARYING I FROM 5 BY 1 UNTIL I > 12 OR ST > "50"
             MOVE I TO A-NO READ A WITH LOCK
             IF ST > "50" DISPLAY "no lock for " I END-IF
           END-PERFORM.
           MOVE 20 TO A-NO. READ A WITH LOCK.
           DISPLAY "too many " ST(1:1).
           CLOSE A C.
           UNLOCK A. DISPLAY "UNLOCK of a closed one " ST.
      *>   a file that is not there yet
           OPEN I-O E. DISPLAY "optional " ST.
           MOVE 7 TO E-NO. WRITE E-REC. CLOSE E.
           OPEN INPUT E. READ E NEXT. DISPLAY E-NO " " ST. CLOSE E.
      *>   record numbers
           OPEN OUTPUT R. MOVE 3 TO RN. MOVE "THREE" TO R-REC.
           WRITE R-REC. CLOSE R.
           OPEN I-O R Q. READ R WITH LOCK.
           MOVE 3 TO QN. READ Q. DISPLAY "Q reads 3 " ST.
           REWRITE Q-REC. DISPLAY "and rewrites it " ST.
           MOVE 9 TO QN. MOVE "NINE" TO Q-REC. WRITE Q-REC.
           DISPLAY "writes 9 " ST.
           MOVE 9 TO RN. READ R. DISPLAY "R reads 9 " ST " " R-REC.
           UNLOCK R. MOVE 3 TO QN. READ Q.
           DISPLAY "Q reads 3 " ST " " Q-REC.
           CLOSE R Q.
           STOP RUN.

      *> For sharetest.sh: reads the table from the beginning to the end,
      *> again and again, without a word of others
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SHAREREAD.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACC ASSIGN TO "acc" INDEXED ACCESS DYNAMIC
               RECORD KEY A-NO ALTERNATE RECORD KEY A-TOWN DUPLICATES
               FILE STATUS ST.
       DATA DIVISION.
       FILE SECTION.
       FD ACC.
       01 A-REC.
           05 A-NO PIC 9(4). 05 A-TOWN PIC X(6). 05 A-MONEY PIC S9(6).
           05 A-COUNT PIC 9(5). 05 A-CHECK PIC S9(7). 05 PIC X(90).
       WORKING-STORAGE SECTION.
       01 ST PIC XX. 01 BAD PIC 9(4) VALUE 0. 01 LAST-NO PIC 9(4).
       01 TIMES1 PIC 99 VALUE 0. 01 N PIC 9(4). 01 LONG PIC 99 VALUE 0.
       PROCEDURE DIVISION.
       MAIN.
           PERFORM 8 TIMES
             OPEN INPUT RETRY 20 TIMES ACC
             IF ST NOT = "00" DISPLAY "open " ST ADD 1 TO BAD
             ELSE MOVE 0 TO LAST-NO N
               PERFORM UNTIL ST NOT < "10"
                 READ ACC NEXT
                 IF ST < "10"
                   IF A-NO NOT > LAST-NO ADD 1 TO BAD
                     DISPLAY "order " LAST-NO " " A-NO END-IF
                   IF A-CHECK NOT = A-MONEY + A-COUNT ADD 1 TO BAD
                     DISPLAY "bad record " A-REC(1:28) END-IF
                   MOVE A-NO TO LAST-NO ADD 1 TO N
                 END-IF
               END-PERFORM
               IF ST NOT = "10" DISPLAY "status " ST ADD 1 TO BAD END-IF
               IF N < 15 DISPLAY "only " N ADD 1 TO BAD END-IF
               CLOSE ACC ADD 1 TO TIMES1
             END-IF
           END-PERFORM.
           DISPLAY "did 0 0 0 0 0 " BAD.
           STOP RUN.

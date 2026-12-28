      *> Tickets for a small theatre, sold at several windows: start it
      *> in two of them (that needs more than 512K). A seat that one is
      *> asking about is locked, and the others see that at once.
      *> The table is seats.dbf; xBase can look at it meanwhile:
      *> set exclusive off, use seats, list
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TICKETS.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL SEATS ASSIGN TO "seats"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS SEAT-NO
               SHARING WITH ALL OTHER
               LOCK MODE IS MANUAL
               FILE STATUS IS SEAT-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  SEATS.
       01  SEAT.
           05  SEAT-NO          PIC 99.
           05  BUYER            PIC X(16).
       WORKING-STORAGE SECTION.
       01  SEAT-STATUS          PIC XX.
           88  DONE             VALUE "00" "05".
           88  AT-ANOTHER       VALUE "51".
       01  SEATS-IN-ALL         PIC 99 VALUE 24.
       01  WANTED               PIC 99.
       01  WHO                  PIC X(16).
       01  PLAN-OF-SEATS.
           05  ONE-SEAT         PIC X(4) OCCURS 24 TIMES.
       01  I                    PIC 99.
       PROCEDURE DIVISION.
       MAIN SECTION.
       BEGIN.
           OPEN I-O RETRY 20 TIMES SEATS.
           IF NOT DONE DISPLAY "seats: status " SEAT-STATUS STOP RUN.
           PERFORM MAKE-SEATS.
           PERFORM WITH TEST AFTER UNTIL WANTED = 0
               PERFORM SHOW-SEATS
               DISPLAY "Which seat, 0 to stop? " WITH NO ADVANCING
               ACCEPT WANTED
               IF WANTED > 0 AND NOT > SEATS-IN-ALL PERFORM SELL-ONE
           END-PERFORM.
           CLOSE SEATS.
           STOP RUN.
      *> The first window makes them. Two may do it at the same time:
      *> then one of them gets status 22, and all is well
       MAKE-SEATS.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > SEATS-IN-ALL
               MOVE I TO SEAT-NO
               READ SEATS IGNORING LOCK
                   INVALID KEY
                       MOVE I TO SEAT-NO MOVE SPACES TO BUYER
                       WRITE SEAT INVALID KEY CONTINUE END-WRITE
               END-READ
           END-PERFORM.
       SHOW-SEATS.
           MOVE 0 TO SEAT-NO.
           START SEATS KEY IS > SEAT-NO.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > SEATS-IN-ALL
               READ SEATS NEXT IGNORING LOCK
               IF BUYER = SPACES MOVE SEAT-NO TO ONE-SEAT(I)
               ELSE MOVE "--" TO ONE-SEAT(I)
               END-IF
           END-PERFORM.
           DISPLAY SPACE.
           DISPLAY "   " PLAN-OF-SEATS(1:48).
           DISPLAY "   " PLAN-OF-SEATS(49:48).
       SELL-ONE.
           MOVE WANTED TO SEAT-NO.
           READ SEATS WITH LOCK RETRY 3 TIMES.
           EVALUATE TRUE
               WHEN AT-ANOTHER
                   DISPLAY "Another window is selling this one."
               WHEN NOT DONE
                   DISPLAY "Status " SEAT-STATUS
               WHEN BUYER NOT = SPACES
                   DISPLAY "It is sold, to " BUYER
               WHEN OTHER
                   DISPLAY "For whom? " WITH NO ADVANCING
                   ACCEPT WHO
                   IF WHO NOT = SPACES
                       MOVE WHO TO BUYER
                       REWRITE SEAT
                       DISPLAY "Sold."
                   END-IF
           END-EVALUATE.
           UNLOCK SEATS.

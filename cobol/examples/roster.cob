      *> The members of a club. They are entered here and kept in a
      *> table of xBase, roster.dbf, with its indexes roster.ndx (the
      *> number) and roster1.ndx (the name). "xbase roster" lists them.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ROSTER.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           CRT STATUS IS ENDING.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL ROSTER ASSIGN TO "roster"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS MEMBER-NO
               ALTERNATE RECORD KEY IS MEMBER-NAME WITH DUPLICATES
               FILE STATUS IS ROSTER-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  ROSTER.
       01  MEMBER.
           05  MEMBER-NO         PIC 9(4).
           05  MEMBER-NAME       PIC X(20).
           05  CITY              PIC X(14).
           05  SINCE             PIC 9(8).
           05  DUES              PIC S9(4)V99.
           05  PAID              PIC X.
       WORKING-STORAGE SECTION.
       01  ROSTER-STATUS         PIC XX.
           88  FOUND             VALUE "00" "02" "05".
       01  ENDING                PIC 9(4).
           88  ESCAPED           VALUE 2005.
       01  CHOICE                PIC X VALUE SPACE.
       01  MESSAGE-LINE          PIC X(40).
       01  LAST-NO               PIC 9(4).
       01  WHO                   PIC X(20).
       SCREEN SECTION.
       01  FORM.
           05  BLANK SCREEN.
           05  LINE 1 COLUMN 28 VALUE " THE CLUB'S ROSTER "
               REVERSE-VIDEO.
           05  LINE 4 COLUMN 10 VALUE "Number".
           05  COLUMN 20 PIC ZZZ9 FROM MEMBER-NO.
           05  FIELDS.
             10  LINE 6 COLUMN 10 VALUE "Name".
             10  COLUMN 20 PIC X(20) USING MEMBER-NAME UNDERLINE.
             10  LINE 7 COLUMN 10 VALUE "City".
             10  COLUMN 20 PIC X(14) USING CITY UNDERLINE.
             10  LINE 8 COLUMN 10 VALUE "Since".
             10  COLUMN 20 PIC 9999/99/99 USING SINCE UNDERLINE.
             10  LINE 9 COLUMN 10 VALUE "Dues".
             10  COLUMN 20 PIC Z,ZZ9.99- USING DUES UNDERLINE.
             10  LINE 10 COLUMN 10 VALUE "Paid".
             10  COLUMN 20 PIC X USING PAID UNDERLINE.
           05  LINE 14 COLUMN 10 PIC X(40) FROM MESSAGE-LINE HIGHLIGHT.
           05  LINE 16 COLUMN 10
               VALUE "Add  Find  Next  Change  Delete  Quit:".
       PROCEDURE DIVISION.
       MAIN SECTION.
       BEGIN.
           OPEN I-O ROSTER.
           IF NOT FOUND
               DISPLAY "roster.dbf cannot be used: " ROSTER-STATUS
               STOP RUN
           END-IF.
           PERFORM NEXT-ONE.
           PERFORM UNTIL CHOICE = "Q" OR "q"
               DISPLAY FORM
               MOVE SPACE TO CHOICE
               ACCEPT CHOICE AT LINE 16 COLUMN 49 WITH AUTO
               IF ESCAPED MOVE "Q" TO CHOICE END-IF
               MOVE SPACES TO MESSAGE-LINE
               EVALUATE CHOICE
                   WHEN "A" WHEN "a" PERFORM ADD-ONE
                   WHEN "F" WHEN "f" PERFORM FIND-ONE
                   WHEN "N" WHEN "n" PERFORM NEXT-ONE
                   WHEN "C" WHEN "c" PERFORM CHANGE-ONE
                   WHEN "D" WHEN "d" PERFORM DELETE-ONE
               END-EVALUATE
           END-PERFORM.
           CLOSE ROSTER.
           DISPLAY " " AT LINE 18 COLUMN 1.
           STOP RUN.

      *> the number behind the last one
       ADD-ONE.
           MOVE 9999 TO MEMBER-NO.
           MOVE 0 TO LAST-NO.
           START ROSTER KEY IS LESS THAN MEMBER-NO
               NOT INVALID KEY
                   READ ROSTER NEXT RECORD
                       AT END CONTINUE
                       NOT AT END MOVE MEMBER-NO TO LAST-NO
                   END-READ
           END-START.
           PERFORM EMPTY-ONE.
           ADD 1 TO LAST-NO GIVING MEMBER-NO.
           ACCEPT SINCE FROM DATE YYYYMMDD.
           DISPLAY FORM.
           ACCEPT FIELDS.
           IF ESCAPED OR MEMBER-NAME = SPACES
               PERFORM EMPTY-ONE
               MOVE "Nobody was added." TO MESSAGE-LINE
           ELSE
               WRITE MEMBER
                   INVALID KEY
                       MOVE "It is there already." TO MESSAGE-LINE
                   NOT INVALID KEY MOVE "Added." TO MESSAGE-LINE
               END-WRITE
           END-IF.

      *> the first one with that name, or else the one behind it
       FIND-ONE.
           DISPLAY "Name, or how it begins:" AT LINE 18 COLUMN 10.
           MOVE SPACES TO WHO.
           ACCEPT WHO AT LINE 18 COLUMN 34.
           MOVE WHO TO MEMBER-NAME.
           START ROSTER KEY IS NOT LESS THAN MEMBER-NAME
               INVALID KEY
                   PERFORM EMPTY-ONE
                   MOVE "There is none." TO MESSAGE-LINE
               NOT INVALID KEY PERFORM NEXT-ONE
           END-START.

       NEXT-ONE.
           READ ROSTER NEXT RECORD
               AT END
                   PERFORM EMPTY-ONE
                   MOVE "That was the last one." TO MESSAGE-LINE
                   PERFORM TO-THE-FIRST
           END-READ.

       TO-THE-FIRST.
           MOVE 0 TO MEMBER-NO.
           START ROSTER KEY IS GREATER THAN MEMBER-NO
               INVALID KEY MOVE "Nobody is here yet." TO MESSAGE-LINE
           END-START.

       CHANGE-ONE.
           IF MEMBER-NO = 0
               MOVE "Find somebody first." TO MESSAGE-LINE
           ELSE
               ACCEPT FIELDS
               IF ESCAPED
                   READ ROSTER INVALID KEY PERFORM EMPTY-ONE END-READ
               ELSE
                   REWRITE MEMBER
                       INVALID KEY
                           MOVE "It is gone." TO MESSAGE-LINE
                       NOT INVALID KEY
                           MOVE "Changed." TO MESSAGE-LINE
                   END-REWRITE
               END-IF
           END-IF.

       DELETE-ONE.
           IF MEMBER-NO = 0
               MOVE "Find somebody first." TO MESSAGE-LINE
           ELSE
               DELETE ROSTER RECORD
                   INVALID KEY MOVE "It is gone." TO MESSAGE-LINE
                   NOT INVALID KEY
                       MOVE "Deleted." TO MESSAGE-LINE
                       PERFORM EMPTY-ONE
               END-DELETE
           END-IF.

       EMPTY-ONE.
           MOVE SPACES TO MEMBER.
           MOVE 0 TO MEMBER-NO SINCE DUES.

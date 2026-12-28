      *> Reads the lines of sales.txt, sorts them by region and by
      *> seller, and writes a report with totals: sales.lst.
      *> SORT and REPORT SECTION do nearly all of it.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SALES.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SALES ASSIGN TO "sales.txt"
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS SALES-STATUS.
           SELECT LISTING ASSIGN TO "sales.lst"
               ORGANIZATION IS LINE SEQUENTIAL.
           SELECT WORK ASSIGN TO "sales.wrk".
       DATA DIVISION.
       FILE SECTION.
       FD  SALES.
       01  SALES-LINE.
           05  L-REGION         PIC X(8).
           05  L-SELLER         PIC X(10).
           05  L-DAY            PIC X(10).
           05  L-AMOUNT         PIC X(9).
       SD  WORK.
       01  SALE.
           05  REGION           PIC X(8).
           05  SELLER           PIC X(10).
           05  SOLD-ON          PIC X(10).
           05  AMOUNT           PIC S9(5)V99.
       FD  LISTING REPORT IS SALES-REPORT.
       WORKING-STORAGE SECTION.
       01  SALES-STATUS         PIC XX.
       01  MORE-LINES           PIC X VALUE "Y".
       01  MORE-SALES           PIC X VALUE "Y".
       01  BAD-LINES            PIC 9(3) VALUE 0.
       REPORT SECTION.
       RD  SALES-REPORT
           CONTROLS ARE FINAL REGION SELLER
           PAGE LIMIT IS 30 LINES
           HEADING 1 FIRST DETAIL 5 LAST DETAIL 26 FOOTING 28.
       01  TYPE IS PAGE HEADING.
           05  LINE 1.
               10  COLUMN 1     PIC X(17) VALUE "SALES BY REGION".
               10  COLUMN 45    PIC X(4) VALUE "Page".
               10  COLUMN 50    PIC Z9 SOURCE PAGE-COUNTER.
           05  LINE 3.
               10  COLUMN 1     PIC X(6) VALUE "Region".
               10  COLUMN 11    PIC X(6) VALUE "Seller".
               10  COLUMN 23    PIC X(3) VALUE "Day".
               10  COLUMN 39    PIC X(6) VALUE "Amount".
       01  ONE-SALE TYPE IS DETAIL.
           05  LINE PLUS 1.
               10  COLUMN 1     PIC X(8) SOURCE REGION GROUP INDICATE.
               10  COLUMN 11    PIC X(10) SOURCE SELLER GROUP INDICATE.
               10  COLUMN 23    PIC X(10) SOURCE SOLD-ON.
               10  COLUMN 35    PIC ZZ,ZZ9.99- SOURCE AMOUNT.
       01  TYPE IS CONTROL FOOTING SELLER.
           05  LINE PLUS 1.
               10  COLUMN 35    PIC X(9) VALUE ALL "-".
           05  LINE PLUS 1.
               10  COLUMN 11    PIC X(10) SOURCE SELLER.
               10  SELLERS-SUM COLUMN 35 PIC ZZ,ZZ9.99- SUM AMOUNT.
       01  TYPE IS CONTROL FOOTING REGION NEXT GROUP PLUS 1.
           05  LINE PLUS 1.
               10  COLUMN 1     PIC X(8) SOURCE REGION.
               10  REGIONS-SUM COLUMN 33 PIC ZZZ,ZZ9.99-
                   SUM SELLERS-SUM.
       01  TYPE IS CONTROL FOOTING FINAL.
           05  LINE PLUS 1.
               10  COLUMN 1     PIC X(12) VALUE "All together".
               10  COLUMN 33    PIC ZZZ,ZZ9.99- SUM REGIONS-SUM.
       PROCEDURE DIVISION.
       MAIN SECTION.
       BEGIN.
           SORT WORK ON ASCENDING KEY REGION SELLER SOLD-ON
               INPUT PROCEDURE IS READ-SALES
               OUTPUT PROCEDURE IS PRINT-SALES.
           IF BAD-LINES > 0
               DISPLAY BAD-LINES " lines without an amount".
           DISPLAY "The report is in sales.lst.".
           STOP RUN.
       READ-SALES SECTION.
       OPEN-SALES.
           OPEN INPUT SALES.
           IF SALES-STATUS NOT = "00"
               DISPLAY "There is no sales.txt." STOP RUN.
           PERFORM READ-ONE UNTIL MORE-LINES = "N".
           CLOSE SALES.
           GO TO READ-END.
       READ-ONE.
           READ SALES
               AT END MOVE "N" TO MORE-LINES
               NOT AT END
                   IF L-AMOUNT NOT = SPACES
                       MOVE L-REGION TO REGION
                       MOVE L-SELLER TO SELLER
                       MOVE L-DAY TO SOLD-ON
                       COMPUTE AMOUNT = FUNCTION NUMVAL(L-AMOUNT)
                       RELEASE SALE
                   ELSE ADD 1 TO BAD-LINES
                   END-IF
           END-READ.
       READ-END.
           EXIT.
       PRINT-SALES SECTION.
       PRINT-ALL.
           OPEN OUTPUT LISTING.
           INITIATE SALES-REPORT.
           PERFORM UNTIL MORE-SALES = "N"
               RETURN WORK
                   AT END MOVE "N" TO MORE-SALES
                   NOT AT END GENERATE ONE-SALE
               END-RETURN
           END-PERFORM.
           TERMINATE SALES-REPORT.
           CLOSE LISTING.

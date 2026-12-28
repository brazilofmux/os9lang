      *> The first program: cobol hello, then crun hello
       IDENTIFICATION DIVISION.
       PROGRAM-ID. HELLO.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WHO              PIC X(20).
       01  TODAY.
           05  THIS-YEAR    PIC 9(4).
           05  THIS-MONTH   PIC 99.
           05  THIS-DAY     PIC 99.
       01  AGE              PIC ZZ9.
       PROCEDURE DIVISION.
       BEGIN.
           DISPLAY "What is your name? " WITH NO ADVANCING.
           ACCEPT WHO.
           IF WHO = SPACES MOVE "whoever you are" TO WHO.
           ACCEPT TODAY FROM DATE YYYYMMDD.
           COMPUTE AGE = THIS-YEAR - 1959.
           DISPLAY "Hello, " FUNCTION TRIM(WHO) ".".
           DISPLAY "In " THIS-YEAR " COBOL has been around for" AGE
               " years.".
           STOP RUN.

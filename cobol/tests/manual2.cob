IDENTIFICATION DIVISION.
PROGRAM-ID. MANUAL2.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 A PIC XX/XX.
01 B PIC XXBXX0X.
01 N PIC 99 VALUE 3.
01 L.
   05 C PIC X OCCURS 1 TO 8 DEPENDING ON N.
01 T PIC X(6).
01 U PIC X(6) JUSTIFIED RIGHT.
01 G.
   05 E PIC 9 OCCURS 3.
      88 ODD VALUE 1 3 5 7 9.
      88 BIG VALUE 5 THRU 9.
01 I PIC 9 VALUE 2.
01 R PIC 99 VALUE 5.
01 S PIC 99 VALUE 3.
PROCEDURE DIVISION.
*> ALL with an edited item: edited, too
    MOVE ALL "AB" TO A B. DISPLAY "[" A "][" B "]".
    MOVE HIGH-VALUES TO A. IF A NOT = HIGH-VALUES DISPLAY "slash stays".
*> several receivers of something whose length is known only now
    MOVE 8 TO N MOVE "abcdefgh" TO L MOVE 3 TO N.
    MOVE L TO T U. DISPLAY "[" T "][" U "]".
    MOVE FUNCTION TRIM("  xy ") TO T U. DISPLAY "[" T "][" U "]".
*> parentheses around conditions with subscripts
    MOVE "147" TO G.
    IF (ODD(1)) DISPLAY "a".
    IF ((ODD(I))) DISPLAY "no" ELSE DISPLAY "b".
    IF (ODD(I + 1) AND BIG(3)) DISPLAY "c".
    IF (E(1) + 1) * 2 = 4 AND (ODD(1)) DISPLAY "d".
*> the multiplier among the results, and arguments out of range
    MOVE 3 TO I. MULTIPLY I BY R I S. DISPLAY R " " I " " S.
    DISPLAY FUNCTION FACTORIAL(30) " " FUNCTION FACTORIAL(31).
    STOP RUN.

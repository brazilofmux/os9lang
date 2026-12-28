      *> fromxb.dbf, by cobol -fd. Its SELECT: ORGANIZATION INDEXED and RECORD KEY,
      *> or ORGANIZATION RELATIVE
       FD  FROMXB.
       01  FROMXB-RECORD.
           05  CODE              PIC S9(4).
           05  NAME              PIC X(12).
           05  F-DATE            PIC 9(8).    *> YYYYMMDD
           05  DUES              PIC S9(4)V99.
           05  TALL              PIC S9(1)V99.
           05  PAID              PIC X(1).    *> T or F
           05  MORE-NOTES        PIC X(10).

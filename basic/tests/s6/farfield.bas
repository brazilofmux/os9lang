' fields more than 255 bytes into a record, by an index
TYPE t
  a AS STRING * 300
  b AS INTEGER
  c AS LONG
  d AS INTEGER
END TYPE
SUB s
  DIM z(2) AS t
  FOR i% = 0 TO 2: z(i%).b = i% + 5: z(i%).c = 40 + i%: z(i%).d = -i%: NEXT
  i% = 1: z(1).c = 9: z(1).a = "x"
  PRINT z(1).b; z(i%).b; z(2).c; z(1).c; z(0).b + 1; z(i% + 1).d
  PRINT LEN(z(1).a); z(0).b * 2 + z(i%).d
END SUB
DIM y(3) AS t
FOR i% = 0 TO 3: y(i%).b = 100 * i%: y(i%).d = i%: NEXT
y(2).b = y(2).b + y(i% - 1).d
PRINT y(2).b; y(i% - 1).b; y(1).d
s

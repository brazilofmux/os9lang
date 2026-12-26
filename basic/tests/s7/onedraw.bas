' DRAW's and GET's part of brunlib takes the window of the program's code when there is only one
D# = 1 / 3
SCREEN 7: PSET (100, 100), 3
DRAW "S8 R10 D5": X = POINT(0): Y = POINT(1): Z# = X * D#
DIM A(40), P%(16)
GET (100, 100)-STEP(9, 5), A: PUT (10, 10), A: C = POINT(10, 10): DRAW "C5" + "BM3,3 F4": E = POINT(7, 7): FOR I = 0 TO 15: P%(I) = I: NEXT: PALETTE USING P%
SCREEN 0: PRINT X; Y; Z#; C; E; "end"

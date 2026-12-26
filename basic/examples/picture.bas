' A picture: LINE, CIRCLE, PAINT, DRAW, GET and PUT. A key ends it
DEFINT A-Z
SCREEN 7
LINE (0, 0)-(319, 139), 1, BF                  ' the sky, the sea
LINE (0, 140)-(319, 199), 3, BF
FOR i = 1 TO 60                                ' stars
   PSET (RND * 319, RND * 90), 7 + 8 * (i MOD 2)
NEXT
CIRCLE (250, 40), 22, 14: PAINT (250, 40), 14   ' the moon, and on the water
FOR y = 145 TO 195 STEP 5
   w = 4 + RND * 14: LINE (250 - w, y)-(250 + w, y), 14
NEXT
' a ship
LINE (60, 135)-(160, 135), 6: LINE -(145, 155), 6: LINE -(75, 155), 6: LINE -(60, 135), 6
PAINT (110, 145), 6
LINE (110, 60)-(110, 134), 8
LINE (114, 64)-(114, 128), 15: LINE -(152, 128), 15: LINE -(114, 64), 15: PAINT (120, 120), 15
LINE (106, 72)-(106, 128), 12: LINE -(72, 128), 12: LINE -(106, 72), 12: PAINT (100, 120), 12
' a bird, drawn at three sizes
FOR i = 1 TO 3
   PSET (70 + 30 * i, 70 - 12 * i), 15
   DRAW "S" + STR$(4 * i) + "C15 H3 L2 G2 BR7 BU2 E3 R2 F2"
NEXT
' a fish that swims: what is behind it comes back
DIM fish(200), sea(200)
LINE (0, 170)-(27, 184), 3, BF
CIRCLE (10, 177), 9, 4, , , .5: PAINT (10, 177), 4
LINE (18, 177)-(26, 172), 4: LINE -(26, 182), 4: LINE -(18, 177), 4: PAINT (23, 177), 4
PSET (5, 176), 15
GET (0, 170)-(27, 184), fish
LINE (0, 170)-(27, 184), 3, BF
x = 288
DO
   GET (x, 178)-(x + 27, 192), sea
   PUT (x, 178), fish, PSET
   FOR d = 1 TO 400: NEXT: k$ = INKEY$
   PUT (x, 178), sea, PSET
   x = x - 4: IF x < 0 THEN x = 288
LOOP WHILE k$ = ""
SCREEN 0

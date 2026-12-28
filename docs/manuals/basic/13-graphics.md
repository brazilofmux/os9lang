# Pictures {#pictures}

## The screens {#screens}

`SCREEN` *mode*
:   Opens a window for pictures and shows it. `PRINT`, `INPUT`, `INKEY$` and `LOCATE` work there as well. `SCREEN 0`
    goes back to the text, as it was. *mode* is one of these:

| Mode | Points | Colours | Letters in a line |
|---|------|---------|----|
| 0 | none: text | | 80 |
| 1 | 320 x 200 | 4 | 40 |
| 2 | 640 x 200 | 2 | 80 |
| 7 | 320 x 200 | 16 | 40 |
| 8 | 640 x 200 | 4, in QBasic 16 | 80 |
| 13 | 320 x 200 | 16 at once, in QBasic 256 | 40 |

QBasic's other modes have more lines than the CoCo can show: error 5. Any drawing before `SCREEN` is error 5, too. When a program ends with a picture, it stays until a key is hit.

The points are counted from 0, from left to right and from the top down. The last of the 200 lines can be drawn on and read, but the
CoCo 3 does not show it. For letters on a picture NitrOS-9 needs its fonts; if they are not loaded yet, the program loads `/dd/sys/stdfonts`.

`CLS` [*n*]
:   0: clears all of the picture; 1: only what is inside `VIEW`; 2: the text. Alone it clears what `VIEW` has, or if there is none, all.

## Colours {#colours}

A point has a number, from 0 to one less than the colours of the mode. Which colour is shown for a number, the *palette* says. At first
these are QBasic's: in 7 and 13 black, blue, green, cyan, red, magenta, brown, white, and the same bright; in 1 and 8 black, cyan, magenta,
white; in 2 black and white.

`COLOR` ...
:   In mode 1 `COLOR` *ground* [, *set*]: what colour 0 is, and which set of three the others are: 0 for green, red, brown; 1 for cyan, magenta, white. In 7 and 8
    `COLOR` [*pen*] [, *ground*]: the number to draw with if none is given, and the colour of 0. In 13 `COLOR` *pen*. In 2 it is error 5.

`PALETTE` [*number*, *colour*]
:   Shows this colour for the number, at once, also for what is drawn already. The colours are QBasic's for the mode: 0 to 15, or in 13 red + 256 * green + 65536 * blue, each 0 to 63.
    The nearest of the CoCo's 64 is taken. Without anything, the palette is as at first.

`PALETTE` `USING` *array*(*index*)
:   All numbers get the colours of the array, from this element on; -1 leaves one as it is.

## Points and lines {#points}

`PSET` [`STEP`]\(*x*, *y*) [, *number*]
:   Draws a point.

`PRESET` [`STEP`]\(*x*, *y*) [, *number*]
:   The same, but with 0 if no number is given.

`POINT`(*x*, *y*)
:   The number that is there; -1 outside.

`POINT`(*n*)
:   Where the last point was: 0 its x, 1 its y on the screen; 2 and 3 the same in the coordinates of `WINDOW`.

`LINE` [[`STEP`]\(*x*, *y*)]`-`[`STEP`]\(*x*, *y*) [, [*number*] [, [`B`[`F`]] [, *style*]]]
:   A line between two points, or from the last point. `B` makes the box that has the two as corners, and `BF` one that is filled. *style* is
    an INTEGER whose 16 bits say which points are drawn: `&HFF00` makes dashes.

With `STEP` the coordinates count from the last point. What is outside the screen is not drawn, which is no error.

```{.basic .run .noqb}
SCREEN 7
LINE (10, 10)-(20, 20), 3, BF
PSET (15, 15), 5: PSET STEP(1, 0), 6
a = POINT(15, 15): b = POINT(16, 15): c = POINT(10, 20)
d = POINT(9, 9): e = POINT(320, 0): f = POINT(0)
SCREEN 0: PRINT a; b; c; d; e; f
```

```{.output}
 5  6  3  0 -1  16
```

## Circles and areas {#circles}

`CIRCLE` [`STEP`]\(*x*, *y*), *radius* [, [*number*] [, [*start*] [, [*end*] [, *aspect*]]]]
:   A circle; or an arc from one angle to another, in radians, against the clock, from the right. A negative angle also draws the line to the centre. *aspect* is
    the height for a width of 1: without it, that which looks round.

`PAINT` [`STEP`]\(*x*, *y*) [, [*number*] [, *border*]]
:   Fills the area around the point, as far as points with the number *border*, which is *number* if left out. It needs some of the machine's free memory; without that
    it is error 7.

```{.basic .run .noqb}
SCREEN 7
CIRCLE (100, 100), 40, 14: PAINT (100, 100), 4, 14
a = POINT(100, 100): b = POINT(140, 100): c = POINT(145, 100)
SCREEN 0: PRINT a; b; c
```

```{.output}
 4  14  0
```

## Other coordinates {#coordinates}

`VIEW` [[`SCREEN`] (*x1*, *y1*)-(*x2*, *y2*) [, [*number*] [, *border*]]]
:   Only this part of the screen is drawn on from now on, and its corner is (0, 0); with `SCREEN` the coordinates stay. The part is filled with *number*, and gets a
    border. `VIEW` alone: all of the screen again.

`WINDOW` [[`SCREEN`] (*x1*, *y1*)-(*x2*, *y2*)]
:   The coordinates go from one corner to the other, and may be any numbers. y grows upwards, as in mathematics; with `SCREEN`, downwards. `WINDOW` alone: points again.

`PMAP`(*x*, *n*)
:   Converts a coordinate: for *n* = 0 and 1 an x and a y of `WINDOW` to the screen's, for 2 and 3 back.

```{.basic .run .noqb}
SCREEN 7: WINDOW (-1, -1)-(1, 1)
FOR x = -1 TO 1 STEP 1 / 64: PSET (x, x * x), 2: NEXT
a = POINT(0, 0): b = POINT(.5, .25): c = PMAP(1, 0): d = PMAP(1, 1)
SCREEN 0: PRINT a; b; c; d
```

```{.output}
 2  2  319  0
```

## Images {#images}

`GET` (*x1*, *y1*)`-`(*x2*, *y2*), *array*[(*index*)]
:   Copies this part of the picture into the array.

`PUT` (*x*, *y*), *array*[(*index*)] [, *how*]
:   Draws it with its left upper corner there. All of it must be on the screen, or it is error 5. *how* is one of these:

| | Each point becomes |
|---|-----------------------|
| `XOR` | the old number XOR the image's. This is what is done if nothing is said; twice, the picture is as before |
| `PSET` | the image's |
| `PRESET` | the image's, turned round |
| `AND`, `OR` | both combined |

The array needs 4 bytes, and for each row the bits of its points, in whole bytes. In modes 7 and 8 there are four such pieces to a row, in
mode 1 one with 2 bits for a point, in 2 one with 1, and in 13 a byte for each point. So 16 x 16 points take 4 + 16 * 4 * 2 = 132 bytes in mode 7, which is `DIM a%(65)`.

```{.basic .run .noqb}
DIM a%(65)
SCREEN 7: LINE (0, 0)-(15, 15), 12, BF
GET (0, 0)-(15, 15), a%: PUT (100, 50), a%, PSET
a = POINT(115, 65): PUT (100, 50), a%: b = POINT(115, 65)
SCREEN 0: PRINT a; b; a%(0); a%(1)
```

```{.output}
 12  0  16  16
```

## DRAW {#draw}

`DRAW` *commands*
:   Moves a pen as the string says. A number may follow each letter.

| | |
|---|----------------------------|
| `U` `D` `L` `R` *n* | up, down, left, right by *n*, or 1 |
| `E` `F` `G` `H` *n* | in the four slanting directions: up right, down right, down left, up left |
| `M` *x*`,`*y* | to this point; with a `+` or `-` before *x*, so far from here |
| `B` | the next move draws nothing |
| `N` | after the next move, back |
| `C` *n* | the colour's number |
| `S` *n* | the scale: steps of *n* / 4 points |
| `A` *n* | turned by *n* quarters of a circle |
| `TA` *n* | turned by *n* degrees, -360 to 360 |
| `P` *n*`,`*b* | paints the area up to the border *b* |

```{.basic .run .noqb}
SCREEN 7: PSET (100, 100), 0
DRAW "C5 R20 D20 L20 U20 BF5 P3,5"
a = POINT(120, 120): b = POINT(110, 110): c = POINT(0): d = POINT(1)
SCREEN 0: PRINT a; b; c; d
```

```{.output}
 5  3  105  105
```

`X` and `=` in the string, which need `VARPTR$`, are error 5. The compiler refuses `PAINT` with a pattern, and `VIEW` `PRINT`. There is one page of each
screen, 0; QBasic's `SCREEN` can name others.

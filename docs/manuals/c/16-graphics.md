# Pictures and sound: graph.h, sound.h {#graphics}

## The screen {#gopen}

`gopen(`*width*`,` *colours*`)`
:   Opens a window for a picture, and shows it: 320 wide with 16 or 4 colours, or 640 with 4 or 2; it is always 200 high. -1 if there is no window or no memory left. What `printf` writes and what is typed is there, too,
    in letters of 8 by 8 dots: 25 lines of 40 or 80.

`gclose()`
:   Closes it, and shows the text again. The end of the program does this, too, so a picture that is to be looked at needs something that waits.

`gwidth`, `gheight`, `gcolors`
:   How large it is, and how many colours there are. 0 if none is open.

A dot is named by its column and row, *x* and *y*; 0, 0 is at the upper left. What is outside the screen is not drawn, so a figure may be there in part. Coordinates may be from -8000 to 8000. A colour *c* is a
number from 0 to `gcolors` - 1. The last of the 200 rows can be drawn on, but a CoCo 3 does not show it.

For letters NitrOS-9 needs its fonts; if they are not loaded yet, `gopen` loads `/dd/sys/stdfonts`. Without a picture nothing is drawn, and no harm is done.

## Drawing {#gline}

`gclear(`*c*`)`
:   The whole screen gets this colour.

`gdot(`*x*`,` *y*`,` *c*`)`
:   A dot.

`gpoint(`*x*`,` *y*`)`
:   The colour of a dot, or -1 outside.

`gline(`*x1*`,` *y1*`,` *x2*`,` *y2*`,` *c*`)`
:   A line, with both ends.

`gbox(`*x1*`,` *y1*`,` *x2*`,` *y2*`,` *c*`)`, `gfill(`*x1*`,` *y1*`,` *x2*`,` *y2*`,` *c*`)`
:   A box between two corners, and a filled one.

`gellipse(`*x*`,` *y*`,` *rx*`,` *ry*`,` *c*`)`, `gdisk(`*x*`,` *y*`,` *rx*`,` *ry*`,` *c*`)`
:   An ellipse around *x*, *y*, and a filled one. The radii go up to 1000.

`gcircle(`*x*`,` *y*`,` *r*`,` *c*`)`
:   One that looks round, as the dots of a CoCo are not square: *r* is counted to the side.

`gpaint(`*x*`,` *y*`,` *c*`,` *border*`)`
:   Fills all around the dot, up to dots with the colour *border*, or *c*. -1 if the shape is too complicated, or there is no memory.

```{.c .run .noqb}
#include <stdio.h>
#include <graph.h>

int main(void)
{
    int a, b, c, d;

    if (gopen(320, 16) < 0) { puts("no window"); return 1; }
    gline(0, 0, 100, 50, 12);
    gbox(50, 100, 150, 180, 14);
    gpaint(60, 110, 1, 14);
    a = gpoint(50, 25);
    b = gpoint(100, 100);
    c = gpoint(100, 140);
    d = gpoint(320, 0);
    gclose();
    printf("%d %d %d %d\n", a, b, c, d);
    return 0;
}
```

```{.output}
12 14 1 -1
```

How long it takes, on a 6309 with 320 x 200 and 16 colours: a dot 1.1 milliseconds, a line of 320 dots 28, the whole screen 180, a filled ellipse of 180 by 140 dots 280.

## Images {#gget}

`gsize(`*width*`,` *height*`)`
:   How many bytes an image of this size takes, with the picture that is open now.

`gget(`*x*`,` *y*`,` *width*`,` *height*`,` *image*`)`
:   Takes an image from the screen into this memory. All of it must be on the screen.

`gput(`*x*`,` *y*`,` *image*`,` *how*`)`
:   Puts it there, with its upper left corner at *x*, *y*. *how* is one of these:

| *how* | |
|-------|----------------------|
| `GSET` | the image takes the place of what was there |
| `GXOR` | the bits of the colours that differ. Twice at the same place, and all is as before |
| `GAND`, `GOR` | the bits that both have, and those that one has |
| `GOVER` | only dots that are not 0 in the image |

`GSET`, `GXOR`, `GAND`, `GOR`, `GOVER`
:   For `gput`.

```{.c .run .noqb}
#include <stdio.h>
#include <stdlib.h>
#include <graph.h>

int main(void)
{
    void *ball;
    int a, b, c;

    if (gopen(320, 4) < 0) return 1;
    gdisk(10, 10, 10, 8, 3);
    ball = malloc(gsize(21, 21));
    if (!ball) return 1;
    gget(0, 0, 21, 21, ball);
    gclear(1);
    gput(100, 50, ball, GOVER);
    a = gpoint(110, 60);
    b = gpoint(100, 50);
    gput(100, 50, ball, GSET);
    c = gpoint(100, 50);
    gclose();
    printf("%d %d %d\n", a, b, c);
    return 0;
}
```

```{.output}
3 1 0
```

## Colours and letters {#gpalette}

`gpalette(`*n*`,` *colour*`)`
:   Colour *n* is shown as this one from now on, also where it is drawn already.

`GRGB(`*red*`,` *green*`,` *blue*`)`
:   A colour for `gpalette`, of three numbers from 0 to 3.

`gmove(`*column*`,` *row*`)`
:   Where the next letter goes, counted from 0.

`gcolor(`*letters*`,` *ground*`)`
:   The colours of what `printf` writes.

At first the colours are those of a PC: 0 black, 1 blue, 2 green, 3 cyan, 4 red, 5 magenta, 6 brown, 7 white, and 8 to 15 the same but bright. With four they are black, cyan, magenta and white, with two black and white.

## Keys and time {#gkey}

`gkey()`
:   A key that was hit, or -1. It does not wait, and does not show it. Works without a picture as well.

`gwait(`*ticks*`)`
:   Waits so many 60ths of a second.

This ball moves until a key is hit:

```{.c}
#include <graph.h>

int main(void)
{
    int x = 0, step = 4;

    if (gopen(320, 16) < 0) return 1;
    while (gkey() < 0) {
        gdisk(x, 100, 10, 8, 14);
        gwait(2);
        gdisk(x, 100, 10, 8, 0);
        x += step;
        if (x < 0 || x > 319) step = -step;
    }
    return 0;
}
```

`draw.c` on the disk does it with images, over a picture.

## Sound: sound.h {#sound}

`sound(`*hertz*`,` *ms*`)`
:   A tone, 20 to 10000 Hertz high, so many thousandths of a second long. 0 Hertz is silence. Anything else does nothing.

`play(`*notes*`)`
:   Plays a string of notes. 0, or -1 if there is a mistake in it, and then it plays nothing.

The program waits while it sounds, and so do other programs.

| In the string | |
|-----|---------------------------------|
| `C` to `B` | a note; `#` or `+` behind it is half a tone higher, `-` lower; a number: its length instead of `L`'s |
| `N`*n* | note 1 to 84, from the C of octave 0; 0 is silence |
| `O`*n* `<` `>` | the octave, 0 to 6; one lower, one higher. At first 4 |
| `L`*n* | how long notes are: 4 is a quarter, as at first; 1 to 64 |
| `P`*n* | silence for that long |
| `.` | half as long again; also twice |
| `T`*n* | the tempo, 32 to 255 quarters a minute, at first 120 |
| `MN` `ML` `MS` | notes sound for 7/8 of their time, as at first; all of it; 3/4 |

`MF` and `MB` are allowed, and do nothing. The A of octave 2 has 440 Hertz. What a string sets stays for the next one.

```{.c .run .noqb}
#include <stdio.h>
#include <sound.h>

int main(void)
{
    sound(880, 50);
    printf("%d\n", play("T240 O2 L16 C D E F G8. > C P16 N34"));
    printf("%d %d\n", play("C H"), play("O7"));
    return 0;
}
```

```{.output}
0
-1 -1
```

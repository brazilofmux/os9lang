# What is added to the standard {#extensions}

A program for other implementations must do without these.

| What | Where |
|-------------------|-------------------|
| `print`, `princ` | section 2.2 |
| `load`, `eval`, `exit` | section 2.4 |
| `compile-file` | section 2.5 |
| `save-image`, `command-line` | section 2.6 |
| `gc` | section 2.7 |
| `gopen` and all that begins with `g` and is listed below | this chapter |
| `sound`, `play` | section 20.6 |

`defun`, `defglobal` and the other defining forms can also stand inside of another form, where the standard wants them only outside of all others.

## The picture {#gopen}

`(gopen` *width* *colours*`)`
:   Opens a window for a picture, and shows it: 320 dots wide with 16 or 4 colours, or 640 with 4 or 2; it is always 200 high. Returns `t`, or `nil` if there is no window or no memory left. What the program writes to the standard output, and what is typed, is there, too, in letters
    of 8 by 8 dots: 25 lines of 40 or 80.

`(gclose)`
:   Closes it, and shows the text again. The end of the program does this, too, so a picture that is to be looked at needs something that waits. At the prompt it stays after an error.

A dot is named by its column and row, *x* and *y*; 0, 0 is at the upper left. What is outside the screen is not drawn, so a figure may be there in part. Coordinates may be from -8000 to 8000. A colour *c* is a number from 0 on; it must be less than the number of colours. The last of the 200 rows can be
drawn on, but a CoCo 3 does not show it.

For letters NitrOS-9 needs its fonts; if they are not loaded yet, `gopen` loads `/dd/sys/stdfonts`. All other functions of the next four sections, but `gkey` and `gwait`, are a `<control-error>` while no picture is open. All return `nil` if nothing else is said.

## Drawing {#gline}

`(gclear` *c*`)`
:   The whole screen gets this colour.

`(gdot` *x* *y* *c*`)`
:   A dot.

`(gpoint` *x* *y*`)`
:   The colour of a dot, or `nil` outside.

`(gline` *x1* *y1* *x2* *y2* *c*`)`
:   A line, with both ends.

`(gbox` *x1* *y1* *x2* *y2* *c*`)`, `(gfill` *x1* *y1* *x2* *y2* *c*`)`
:   A box between two corners, and a filled one.

`(gellipse` *x* *y* *rx* *ry* *c*`)`, `(gdisk` *x* *y* *rx* *ry* *c*`)`
:   An ellipse around *x*, *y*, and a filled one. The radii go from 0 to 1000.

`(gcircle` *x* *y* *r* *c*`)`
:   One that looks round, as the dots of a CoCo are not square: *r* is counted to the side.

`(gpaint` *x* *y* *c* *border*`)`
:   Fills all around the dot, up to dots with the colour *border*, or *c*. `t`, or `nil` if the shape is too complicated, or there is no memory.

```{.islisp .run .noqb}
(defglobal seen nil)
(defun look (x y) (setq seen (cons (gpoint x y) seen)))
(gopen 320 16)
(gline 0 0 100 50 12)
(gbox 50 100 150 180 14)
(gpaint 60 110 1 14)
(look 50 25) (look 100 100) (look 100 140) (look 320 0)
(gclose)
(print (reverse seen))
(gdot 1 1 1)
```

```{.output}
(12 14 1 nil)
error: there is no picture: gopen makes one
```

## Pieces of a picture {#gget}

`(gget` *x* *y* *width* *height*`)`
:   Takes a piece of the picture, which must be all on the screen, and returns it as a string. It can have 1,999 bytes: with 16 colours that is some 60 by 60 dots.

`(gput` *x* *y* *piece* [*how*]`)`
:   Puts it there, with its upper left corner at *x*, *y*. The picture must have as many colours as when it was taken. *how* is one of these:

| *how* | |
|-------|----------------------|
| 0 | the piece takes the place of what was there; as without it |
| 1 | the bits of the colours that differ. Twice at the same place, and all is as before |
| 2, 3 | the bits that both have; those that one has |
| 4 | only dots that are not 0 in the piece |

```{.islisp .run .noqb}
(gopen 320 4)
(gdisk 10 10 10 8 3)
(defglobal ball (gget 0 0 21 21))
(gclear 1)
(gput 100 50 ball 4)
(defglobal over (list (gpoint 110 60) (gpoint 100 50)))
(gput 100 50 ball)
(defglobal set (gpoint 100 50))
(gclose)
(print (list over set))
```

```{.output}
((3 1) 0)
```

## Colours and letters {#gpalette}

`(gpalette` *c* *red* *green* *blue*`)`
:   Colour *c* is shown as this one from now on, also where it is drawn already. The three go from 0 to 3.

`(gmove` *column* *row*`)`
:   Where the next letter goes, counted from 0.

`(gcolor` *letters* *ground*`)`
:   The colours of what is written.

At first the colours are those of a PC: 0 black, 1 blue, 2 green, 3 cyan, 4 red, 5 magenta, 6 brown, 7 white, and 8 to 15 the same but bright. With four they are black, cyan, magenta and white, with two black and white.

## Keys and time {#gkey}

`(gkey)`
:   A key that was hit, a character, or `nil`. It does not wait, and does not show it. Works without a picture as well.

`(gwait` *n*`)`
:   Waits so many 60ths of a second, up to 8000.

This ball moves until a key is hit:

```{.islisp}
(defun ball (x step)
  (gdisk x 100 10 8 14)
  (gwait 2)
  (gdisk x 100 10 8 0)
  (if (null (gkey))
      (let ((x (+ x step)))
        (ball x (if (or (< x 0) (> x 319)) (- step) step)))))

(if (gopen 320 16) (ball 0 4))
```

`draw.lsp` on the disk does it with `gget` and `gput`, over a picture.

## Sound {#sound}

`(sound` *hertz* *ms*`)`
:   A tone, 20 to 10000 Hertz high, so many thousandths of a second long, up to 10000. 0 Hertz is silence. Returns `nil`.

`(play` *string*`)`
:   Plays notes. `t`, or `nil` if there is a mistake in the string, and then it plays nothing.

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

```{.islisp .run .noqb}
(sound 880 50)
(print (list (play "T240 O2 L16 C D E F G8. > C P16 N34")
             (play "C H") (play "O7")))
```

```{.output}
(t nil nil)
```

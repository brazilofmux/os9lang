# Sound {#sound}

The program waits while it sounds. (QBasic can play on in the background.) Break ends a sound at once.

`BEEP`
:   A short tone, NitrOS-9's bell.

`SOUND` *frequency*, *time*
:   A tone, 37 to 32767 Hz. The time is in 18.2ths of a second; 0 to 65535.

`PLAY` *commands*
:   Plays notes. In the string:

| | |
|---|----------------------------|
| `A` to `G` | a note; `#` or `+` behind it makes it sharp, `-` flat. A number then is its length, a `.` makes it half as long again |
| `O` *n* | the octave, 0 to 6. It is 4 at first, and `A` of octave 2 is 440 Hz |
| `<` `>` | an octave down, or up |
| `N` *n* | note 1 to 84; 0 is a rest |
| `L` *n* | the length of the notes that follow: 4 for a quarter, 1 to 64 |
| `P` *n*, `R` *n* | a rest of this length |
| `T` *n* | quarters in a minute, 32 to 255. 120 at first |
| `MS` `MN` `ML` | how much of its time a note sounds: 3/4, 7/8, all |
| `MF` `MB` | taken, but both mean that the program waits |

Octave, length, tempo and style stay for the next `PLAY`. If anything in the string is wrong it is error 5, and nothing is played.

`PLAY`(*n*)
:   How many notes still wait to be played. Always 0 here.

```{.basic .run .noqb}
PLAY "T240 L8 O3 CDEFGAB>C": SOUND 440, 9.1
PRINT PLAY(0)
ON ERROR GOTO no
PLAY "CDX"
no: PRINT ERR
```

```{.output}
 0
 5
```

Tones from 65 to 5,000 Hz are right to a twentieth of a semitone. This was measured in the emulator.

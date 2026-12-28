# Overlays {#overlays}

A program of NitrOS-9 sees 64K. An *overlay* is a part of the dictionary that
is in another 8K block of the machine's memory. It is brought into a *window*
of the 64K when one of its words is called. So a program can be much larger
than 64K, on a machine with 512K or more.

## Making one {#overlay}

`OVERLAY` ( "name" -- )
:   What is defined from here on goes into a new overlay.

`PUBLIC` ( "name" -- )
:   Makes a word of this overlay known outside. The others can only be used
    inside it.

`END-OVERLAY` ( -- )
:   Goes on with the usual dictionary.

```{.forth .run}
OVERLAY GEOMETRY
: SQUARED DUP * ;
: AREA ( r -- n ) SQUARED 355 113 */ ;    PUBLIC AREA
VARIABLE USED
: COUNTED ( -- n ) 1 USED +! USED @ ;     PUBLIC COUNTED
END-OVERLAY
10 AREA . COUNTED . COUNTED .
SQUARED
```

```{.output}
314 1 2
SQUARED ? error -13
```

A `PUBLIC` word takes 12 bytes and its name in the usual dictionary, and is
called like any other: from there, from other overlays, or by its token. If a
word of overlay A calls one of overlay B in the same window, A comes back when
that is done. This also works with `THROW` and `CATCH`, and to any depth that
the return stack allows (error -5 if not).

## What to look out for {#overlay-rules}

- **Addresses.** An address inside an overlay is good only while that overlay
  is in its window. Do not hand it to a word that brings another one in. That
  is true of texts, too: `S"` in overlay A, given to a word in B in the same
  window, shows what B has at that address. Copy it to `PAD` or to a buffer
  outside before.
- **Tokens.** For the same reason `'` or `[']` of a word that is not `PUBLIC`
  can be executed only inside its overlay. The token of a `PUBLIC` word is good
  everywhere, but only if it is looked up after `END-OVERLAY`.
- **Room.** An overlay has 8192 bytes; `UNUSED` shows what is left of them
  while it is made. In a window at `$E000` it has 7680, since the last 512
  addresses are the machine's.
- **No nesting.** An `OVERLAY` inside an overlay is refused.
- **Time.** A call into the overlay that is in the window already costs little.
  Each change of the block takes about 4,200 cycles, some 2.3 thousandths of
  a second. Put words that call each other often in one overlay.

```{.forth .run .hidden}
OVERLAY A1 UNUSED .
OVERLAY A2
: X ; PUBLIC X PUBLIC NOTHERE
: LOCAL 6 ;
' LOCAL
END-OVERLAY
DROP X LOCAL
OVERLAY A3 DEFER BACK : DOWN DUP IF 1- BACK ELSE DROP 7 THROW THEN ;
PUBLIC DOWN : SET IS BACK ; PUBLIC SET END-OVERLAY
OVERLAY A4 : THRU3 DOWN ; PUBLIC THRU3 END-OVERLAY
' THRU3 SET
5 ' DOWN CATCH . DROP
300 ' DOWN CATCH . DROP 1 .
```

```{.output}
8192
an overlay in an overlay
? error -13
LOCAL ? error -13
7
-5 1
```

## Windows {#windows}

`forth` has one window, at `$8000`. A system that you make yourself can have up
to four, right above its memory. Overlays in different windows do not get in
each other's way.

`#WINDOWS` ( -- n )
:   A `VALUE`: how many windows there will be. Set it with `TO` before the
    first `OVERLAY`. In `overlay.f` it is 2.

`IN-WINDOW` ( n -- )
:   Says which window the next overlay is for, from 0. Without it they take
    turns.

```{.forth .run cmd="forth63"}
INCLUDE core.f
INCLUDE overlay.f
3 TO #WINDOWS
0 IN-WINDOW OVERLAY LEFT  : L1 1 ; PUBLIC L1 END-OVERLAY
1 IN-WINDOW OVERLAY RIGHT : R1 L1 2 + ; PUBLIC R1 END-OVERLAY
R1 .
```

```{.output}
3
```

Too many windows for the 64K end with “no room for the windows”.

## Saving programs with overlays {#save-overlays}

With `ovsave.f` (it is in `forth`), `SAVE` and `TURNKEY` write what is in the
overlays into a second file, the program's name with `.ovl`. When the program
starts it reads it from the execution directory. Without it, it says

```
its .ovl file is not in the execution directory
```

and ends. The blocks of memory are given back when the program ends with
`BYE`, or with its last word. If it is killed, they stay taken until the
machine is started again.

If the program and its windows would not fit into 64K together, `SAVE` and
`TURNKEY` say “too big: no room for its overlays when it runs”, or “too big
for its data memory”, and write nothing.

```{.forth .run .hidden then="ovp 3"}
OVERLAY P1 : TRIPLE 3 * ; PUBLIC TRIPLE END-OVERLAY
: MAIN PARSE-NAME NUMBER? DROP TRIPLE . ;
OVERLAY P2 ' MAIN TURNKEY ovp
END-OVERLAY
' MAIN TURNKEY ovp
```

```{.output}
END-OVERLAY first
9
```

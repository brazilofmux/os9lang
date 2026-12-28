\ A screen editor for blocks, for the 80 column screen; it lives in an
\ overlay. INCLUDE after block.f and overlay.f.
\   n EDIT     ED (the block last listed or edited)
OVERLAY EDITOR
VARIABLE X  VARIABLE Y
CREATE OPTS 32 ALLOT  CREATE RAWOPTS 32 ALLOT
OPTS 32 ERASE  RAWOPTS 32 ERASE
: OPTIONS ( addr call -- ) 0 SWAP OCALL ;       \ the terminal's, path 0
\ No echo, pause, end of file, or signals: every key comes to KEY
: RAW OPTS $8D OPTIONS OPTS RAWOPTS 32 MOVE
  S\" \x04\x07\x0C\x0F\x10\x11" 0 DO DUP I + C@ RAWOPTS + 0 SWAP C! LOOP DROP
  RAWOPTS $8E OPTIONS ;
: COOKED OPTS $8E OPTIONS ;
: TEXT ( -- addr ) SCR @ BLOCK ;
: LINE ( y -- addr ) 64 * TEXT + ;
: HERE> ( -- addr ) Y @ LINE X @ + ;
: REST ( -- u ) 64 X @ - ;
: CHANGED TEXT DROP UPDATE ;
: GOTO ( x y -- ) 2 PAD C! 32 + PAD 2 + C! 32 + PAD 1+ C! PAD 3 TYPE ;
: CURSOR X @ 4 + Y @ 2 + GOTO ;
: BEEP 7 EMIT ;
: CLREOL 4 EMIT ;
: .LINE ( y -- ) 4 OVER 2 + GOTO LINE 64 -TRAILING TYPE CLREOL ;
: .FROM ( y -- ) 16 SWAP ?DO I .LINE LOOP ;
: .HEAD 0 0 GOTO ." Block " SCR @ . ." of " BNAME COUNT TYPE CLREOL ;
: .HELP 0 19 GOTO
  ." Arrows move.  Shift-left deletes back, shift-right deletes here." 0 20 GOTO
  ." Shift-down opens a line, shift-up removes one.  Ctrl-U: as last saved."
  0 21 GOTO ." Ctrl-down, ctrl-up: next, last block.  Break: save and leave." ;
: SHOW 12 EMIT .HEAD 16 0 DO 0 I 2 + GOTO I 2 .R LOOP 0 .FROM .HELP ;
: UP Y @ 1- 0 MAX Y ! ;
: DOWN Y @ 1+ 15 MIN Y ! ;
: LINE-END Y @ LINE 64 -TRAILING NIP 63 MIN X ! ;
: LEFT X @ IF -1 X +! ELSE Y @ IF UP LINE-END THEN THEN ;
: RIGHT X @ 63 < IF 1 X +! ELSE Y @ 15 < IF DOWN 0 X ! THEN THEN ;
: INSERT ( char -- ) Y @ LINE 63 + C@ BL <> IF DROP BEEP EXIT THEN
  HERE> DUP 1+ REST 1- MOVE HERE> C! CHANGED HERE> REST -TRAILING TYPE
  X @ 63 < IF 1 X +! THEN ;
: DELETE HERE> DUP 1+ SWAP REST 1- MOVE BL Y @ LINE 63 + C! CHANGED Y @ .LINE ;
: BACK X @ IF LEFT DELETE ELSE BEEP THEN ;
: OPEN-LINE 15 LINE 64 -TRAILING NIP IF BEEP EXIT THEN
  Y @ LINE DUP 64 + 15 Y @ - 64 * MOVE Y @ LINE 64 BLANK 0 X !
  CHANGED Y @ .FROM ;
: CUT-LINE Y @ LINE DUP 64 + SWAP 15 Y @ - 64 * MOVE 15 LINE 64 BLANK
  CHANGED Y @ .FROM ;
: GO ( n -- ) SCR @ + 0 MAX SCR ! 0 X ! 0 Y ! SHOW ;
: AS-SAVED TEXT DROP -1 BCUR @ ! 0 BCUR @ 2 + ! SHOW ;
: DO-KEY ( char -- ) CASE
  $0C OF UP ENDOF  $0A OF DOWN ENDOF  8 OF LEFT ENDOF  9 OF RIGHT ENDOF
  13 OF 0 X ! DOWN ENDOF
  $18 OF BACK ENDOF  $19 OF DELETE ENDOF
  $1A OF OPEN-LINE ENDOF  $1C OF CUT-LINE ENDOF
  $12 OF 1 GO ENDOF  $13 OF -1 GO ENDOF
  $10 OF 0 X ! ENDOF  $11 OF LINE-END ENDOF
  $15 OF AS-SAVED ENDOF
  DUP 31 > OVER 127 < AND IF DUP INSERT ELSE BEEP THEN ENDCASE ;
: KEYS BEGIN CURSOR KEY DUP 5 <> WHILE DO-KEY REPEAT DROP ;
: EDIT ( block -- ) SCR ! 0 X ! 0 Y ! TEXT DROP RAW SHOW ['] KEYS CATCH COOKED
  0 22 GOTO CR THROW SAVE-BUFFERS ." Saved." CR ;
PUBLIC EDIT
: ED SCR @ EDIT ;
PUBLIC ED
END-OVERLAY

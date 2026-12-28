\ Save the Forth, or a program in it, as an OS-9 command in the execution
\ directory. A command that is there already is left alone (error 218).
\   SAVE name          the whole Forth, to go on from here
\   ' word TURNKEY name   runs the word, then ends; PARSE-NAME and the like
\                      read the command line. Words that it cannot reach are
\                      left out, unless it looks words up by their names.
$6000 VALUE MEMORY              \ data memory it asks for, at least
: MCRC PAD 64 + ;               \ not in the image: it changes as that is written
CREATE MHEAD 48 ALLOT  MHEAD 48 ERASE   \ the module's header and name
VARIABLE MFD
: OUT ( a u -- ) 2DUP MCRC (CRC) MFD @ (WRITE) THROW ;
: PARITY 0 8 0 DO MHEAD I + C@ XOR LOOP INVERT ;
DEFER SAVE-OVERLAYS ( a u -- )  \ ovsave.f does these
:NONAME 2DROP OVERLAYS @ ABORT" INCLUDE ovsave.f to save overlays" ;
IS SAVE-OVERLAYS
: NOTHING ; DEFER SCAN-OVERLAYS ' NOTHING IS SCAN-OVERLAYS
65535 VALUE ROOM                \ the largest module that can run; ovsave.f sets it
DEFER UNSAVE ' NOTHING IS UNSAVE        \ takes the .ovl file away again

\ What to keep. Each word's part of the dictionary is a piece. It is reached if
\ a cell of a reached word points into it, but not to the middle of its code,
\ or if any two bytes in data there are its xt or the address of its data.
\ Not seen: an address that the program computes from something else, and an
\ address inside a word's data that is itself stored at an odd distance in
\ data. Chance numbers in an ALLOTted array may keep words that nobody needs:
\ ERASE it before. The kernel stays whole.
\ The table is above HERE: a piece's address, and 0, 1 (reached) or 2 (done).
VARIABLE #PIECES  VARIABLE #SEGS  VARIABLE ALL
: PIECE ( n -- entry ) 4 * HERE 300 + + ;
: PIECES 0 LATEST @ BEGIN DUP KERNEL-END U< 0= WHILE SWAP 1+ SWAP @ REPEAT DROP
  DUP #PIECES ! DUP 8 * 400 + UNUSED U> IF -8 THROW THEN
  LATEST @ SWAP BEGIN ?DUP WHILE 1- 2DUP PIECE ! 0 OVER PIECE 2 + !
  SWAP @ SWAP REPEAT DROP ;
: PIECE-END ( n -- addr ) 1+ DUP #PIECES @ = IF DROP HERE ELSE PIECE @ THEN ;
: WHICH ( addr -- n ) >R 0 #PIECES @ BEGIN 2DUP 1- < WHILE 2DUP + 2/
  DUP PIECE @ R@ U> IF NIP ELSE ROT DROP SWAP THEN REPEAT DROP R> DROP ;
\ With one of these a program may want any word
CREATE BY-NAME ' FIND-NAME , ' INTERPRET , ' EVALUATE , ' INCLUDED ,
' INCLUDE , ' ' , ' QUIT , ' POSTPONE ,
CREATE CODES DOCOL , DODOES , DOVAR , DOCON , DODEFER , DOOVL ,
: AMONG? ( x addr n -- flag ) 0 DO 2DUP I CELLS + @ = IF 2DROP TRUE UNLOOP EXIT
  THEN LOOP 2DROP FALSE ;
: MARK ( entry -- ) 2 + DUP @ IF DROP ELSE 1 SWAP ! THEN ;
: OURS? ( x -- x flag ) DUP KERNEL-END U< 0= OVER HERE U< AND ;
: CODE? ( addr -- flag ) DUP C@ $BD = IF 1+ @ CODES 6 AMONG? ELSE DROP FALSE THEN ;
\ Where a colon definition ends: after that any two bytes may be an address,
\ before it only the cells. Its start, if there is a cell that is no xt
: JSR? ( addr to -- flag ) OVER C@ $BD = IF SWAP 1+ @ = ELSE 2DROP FALSE THEN ;
: XT? ( x -- flag ) DUP IMAGE U< IF DROP FALSE EXIT THEN
  DUP KERNEL-END U< IF DROP TRUE EXIT THEN
  DUP $FE00 U< 0= IF DROP FALSE EXIT THEN  DUP CODE? IF DROP TRUE EXIT THEN
  DUP C@ $BD = IF 1+ @ DUP $FE00 U< IF DODOES JSR? EXIT THEN THEN
  DROP FALSE ;
CREATE JUMPS ' BRANCH , ' 0BRANCH , ' (?DO) , ' (LOOP) , ' (+LOOP) ,
VARIABLE FAR                    \ the farthest that a branch goes
VARIABLE START
: THREAD-END ( xt end -- addr ) OVER DOCOL JSR? 0= IF DROP EXIT THEN
  SWAP 3 + DUP FAR ! DUP START ! BEGIN 2DUP U> WHILE ( end addr )
    DUP DODOES JSR? IF 3 + ELSE
    DUP @ XT? 0= IF 2DROP START @ EXIT THEN  DUP 2 + SWAP @ ( end next xt )
    DUP ['] (S") = IF DROP COUNT + ELSE
    DUP ['] LIT = IF DROP 2 + ELSE
    DUP JUMPS 5 AMONG? IF DROP DUP @ DUP FAR @ U> IF DUP FAR ! THEN DROP 2 + ELSE
    ['] EXIT = IF DUP FAR @ U> IF NIP EXIT THEN THEN
    THEN THEN THEN THEN REPEAT 2DROP START @ ;
\ A number that falls into the middle of a header or of a colon definition's
\ code is no address
: INSIDE? ( x n -- flag ) 2DUP PIECE @ = IF 2DROP FALSE EXIT THEN
  DUP PIECE @ NAME>INT ( x n xt ) 2 PICK OVER = IF 2DROP DROP FALSE EXIT THEN
  2 PICK OVER 3 + U< IF 2DROP DROP TRUE EXIT THEN
  2 PICK OVER 3 + = IF 2DROP DROP FALSE EXIT THEN
  SWAP PIECE-END THREAD-END U< ;
: REACH ( x -- ) OURS? IF DUP WHICH DUP PIECE 2 + @ IF 2DROP EXIT THEN
  TUCK INSIDE? IF DROP ELSE PIECE MARK THEN EXIT THEN
  BY-NAME 8 AMONG? IF TRUE ALL ! THEN ;
: EXACT ( x -- ) OURS? IF DUP WHICH PIECE TUCK @ NAME>INT - DUP 0= SWAP 3 = OR
  IF MARK EXIT THEN THEN DROP ;
: CELLS-OF ( xt end -- ) SWAP BEGIN 2DUP U> WHILE DUP CODE? IF 3 + ELSE
  DUP @ DUP REACH SWAP 2 + SWAP ['] (S") = IF COUNT + THEN THEN REPEAT 2DROP ;
\ A word begins with a jsr; after a DOES> it goes into the middle of the code of
\ the word that made it
: MAKER ( xt -- xt' ) DUP C@ $BD = IF 1+ DUP @ OURS? IF WHICH PIECE MARK
  ELSE DROP THEN 2 + THEN ;
: SCAN ( header end -- ) SWAP NAME>INT DUP MAKER 2 PICK CELLS-OF
  OVER THREAD-END 2DUP U> IF ?DO I @ EXACT LOOP ELSE 2DROP THEN ;
: TRACE PIECES 4 0 DO IMAGE 7 + I CELLS + @ REACH LOOP SCAN-OVERLAYS
  BEGIN 0 #PIECES @ 0 ?DO I PIECE 2 + DUP @ 1 = IF 2 SWAP !
    I PIECE @ I PIECE-END SCAN DROP 1 ELSE DROP THEN LOOP 0= ALL @ OR UNTIL ;

\ What to write: address and end of each segment
: SEG ( n -- entry ) #PIECES @ + PIECE ;
: +SEG ( addr end -- ) #SEGS @ ?DUP IF 1- SEG 2 + >R OVER R@ @ - 8 U< IF
  R> ! DROP EXIT THEN R> DROP THEN
  #SEGS @ SEG TUCK 2 + ! ! 1 #SEGS +! ;
: PLAN ( all -- ) ALL ! 0 #SEGS ! 0 #PIECES ! ALL @ 0= IF TRACE THEN
  ALL @ IF IMAGE HERE +SEG LATEST @ ELSE IMAGE KERNEL-END +SEG
    #PIECES @ 0 ?DO I PIECE 2 + @ IF I PIECE @ I PIECE-END +SEG THEN LOOP
    KERNEL-LATEST THEN IMAGE 5 + ! ;
: SEG-SIZES 0 #SEGS @ 0 DO I SEG 2@ - + 4 + LOOP 2 + ;
: OUT-CELL ( x -- ) PAD ! PAD 2 OUT ;
: OUT-SEGS #SEGS @ 0 DO I SEG 2@ SWAP OVER - DUP OUT-CELL OVER OUT-CELL OUT
  LOOP 0 OUT-CELL ;

\ The table is full of addresses: they must not end up in the next array
: FORGET-IT 0 PIECE #PIECES @ #SEGS @ + 4 * ERASE ;
: MODULE ( a u main all -- ) >R IMAGE 7 + ! 2DUP SAVE-OVERLAYS
  HERE IMAGE 3 + ! R> PLAN
  DUP STUB NIP + SEG-SIZES + 17 + ROOM U> IF UNSAVE FORGET-IT
    TRUE ABORT" too big: no room for its overlays when it runs" THEN
  DUP 1 31 WITHIN 0= IF -19 THROW THEN
  2DUP >CR $062F (CREATE) THROW MFD !
  -1 MCRC ! -1 MCRC 2 + !
  $87CD MHEAD ! 13 MHEAD 4 + ! $1181 MHEAD 6 + !
  DUP 14 + STUB NIP + SEG-SIZES + 3 + MHEAD 2 + !
  PARITY MHEAD 8 + C!
  DUP 14 + MHEAD 9 + !
  HERE $800 + MEMORY 2DUP U< IF SWAP THEN DROP MHEAD 11 + !
  TUCK MHEAD 13 + SWAP MOVE
  MHEAD OVER 12 + + DUP C@ $80 OR SWAP C! 1 MHEAD 2 PICK 13 + + C!
  MHEAD SWAP 14 + OUT STUB OUT OUT-SEGS
  MCRC @ INVERT MCRC ! MCRC 2 + DUP C@ INVERT SWAP C!
  MCRC 3 MFD @ (WRITE) THROW MFD @ (CLOSE) FORGET-IT ;
: SAVE PARSE-NAME 0 TRUE MODULE ;
: TURNKEY PARSE-NAME ROT FALSE MODULE ;

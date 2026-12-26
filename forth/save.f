\ Save the Forth, or a program in it, as an OS-9 command in the execution
\ directory. A command that is there already is left alone (error 218).
\   SAVE name          the whole Forth, to go on from here
\   ' word TURNKEY name   runs the word, then ends; PARSE-NAME and the like
\                      read the command line
$6000 VALUE MEMORY              \ data memory it asks for, at least
: MCRC PAD 64 + ;               \ not in the image: it changes as that is written
CREATE MHEAD 48 ALLOT           \ the module's header and name
VARIABLE MFD
: >CR ( a u -- pad ) DUP >R PAD SWAP MOVE 13 PAD R> + C! PAD ;
: OUT ( a u -- ) 2DUP MCRC (CRC) MFD @ (WRITE) THROW ;
: PARITY 0 8 0 DO MHEAD I + C@ XOR LOOP INVERT ;
DEFER SAVE-OVERLAYS ( a u -- )  \ ovsave.f does it
:NONAME 2DROP OVERLAYS @ ABORT" INCLUDE ovsave.f to save overlays" ;
IS SAVE-OVERLAYS
: MODULE ( a u main -- ) IMAGE 7 + ! 2DUP SAVE-OVERLAYS
  HERE IMAGE 3 + ! LATEST @ IMAGE 5 + ! HERE IMAGE - STUB DROP !
  DUP 1 31 WITHIN 0= IF -19 THROW THEN
  2DUP >CR $062F (CREATE) THROW MFD !
  -1 MCRC ! -1 MCRC 2 + !
  $87CD MHEAD ! 13 MHEAD 4 + ! $1181 MHEAD 6 + !
  DUP 14 + STUB NIP + HERE IMAGE - + 3 + MHEAD 2 + !
  PARITY MHEAD 8 + C!
  DUP 16 + MHEAD 9 + !
  HERE $800 + MEMORY 2DUP U< IF SWAP THEN DROP MHEAD 11 + !
  TUCK MHEAD 13 + SWAP MOVE
  MHEAD OVER 12 + + DUP C@ $80 OR SWAP C! 1 MHEAD 2 PICK 13 + + C!
  MHEAD SWAP 14 + OUT STUB OUT IMAGE HERE OVER - OUT
  MCRC @ INVERT MCRC ! MCRC 2 + DUP C@ INVERT SWAP C!
  MCRC 3 MFD @ (WRITE) THROW MFD @ (CLOSE) ;
: SAVE PARSE-NAME 0 MODULE ;
: TURNKEY PARSE-NAME ROT MODULE ;

\ Saving programs that have overlays: INCLUDE after save.f and overlay.f.
\ SAVE and TURNKEY then also write name.ovl, with what is in the overlays,
\ into the execution directory; the program reads it from there when it starts.
CREATE ONAME 32 ALLOT  ONAME 32 ERASE   \ the file's name, with its CR
VARIABLE OFD
: EACH ( xt -- ) >R OVERLAYS @ BEGIN ?DUP WHILE R@ OVER >R EXECUTE R> @ REPEAT
  R> DROP ;                     \ xt is ( overlay -- )
: SHOWN ( overlay -- ) DUP >BLOCK @ SWAP >WINDOW @ (WINDOW) ;
: HIDDEN ( overlay -- ) 0 SWAP >WINDOW @ (WINDOW) ;
: PLACED ( overlay -- addr u ) DUP >WINDOW @ 4 + @ SWAP >LENGTH @ ;
: PUT-OVERLAY DUP SHOWN DUP PLACED OFD @ (WRITE) THROW HIDDEN ;
: GET-OVERLAY ( overlay -- ) ALLRAM 2DUP SWAP >BLOCK ! DUP OPEN-WINDOWS
  OVER >STUBS @ BEGIN ?DUP WHILE 2DUP ! 6 + @ REPEAT DROP
  DUP SHOWN DUP PLACED DUP OREGS 4 + ! ( overlay addr u )
  >R OFD @ 256 * $89 OCALL OREGS 4 + @ R> <> ABORT" the .ovl file is too short"
  HIDDEN ;
: NO-BLOCK 0 SWAP >BLOCK ! ;
: GET-OVERLAYS ['] NO-BLOCK EACH 0 FILLS ! ['] FREE-OVERLAYS ATBYE !
  ONAME 5 (OPEN) ABORT" its .ovl file is not in the execution directory" OFD !
  ['] GET-OVERLAY EACH OFD @ (CLOSE) ;
: PUT-OVERLAYS ( a u -- ) OWIN ABORT" END-OVERLAY first"
  OVERLAYS @ 0= IF 2DROP 0 IMAGE 9 + ! EXIT THEN
  HERE $800 + MEMTOP U> ABORT" too big for its data memory" MEMTOP TO MEMORY
  0 MEMTOP - #WINDOWS $2000 * - $200 - TO ROOM   \ what the 64K have left
  DUP 1 25 WITHIN 0= IF -19 THROW THEN
  TUCK ONAME SWAP MOVE ONAME + S" .ovl" >R OVER R@ MOVE R> + 13 SWAP C!
  ONAME $062F (CREATE) THROW OFD ! ['] PUT-OVERLAY EACH OFD @ (CLOSE)
  ['] GET-OVERLAYS IMAGE 9 + ! ;
' PUT-OVERLAYS IS SAVE-OVERLAYS
:NONAME OVERLAYS @ IF ONAME $400 $90 OCALL THEN ; IS UNSAVE
: SCAN-OVERLAY ( overlay -- ) DUP SHOWN DUP PLACED OVER + ( overlay low end )
  2 PICK >LATEST @ BEGIN 2 PICK OVER U> 0= WHILE ( overlay low end header )
  TUCK SWAP SCAN DUP @ REPEAT 2DROP DROP HIDDEN ;
:NONAME ['] SCAN-OVERLAY EACH ; IS SCAN-OVERLAYS

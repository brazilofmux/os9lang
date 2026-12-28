\ Blocks: 1K pages of text or data, 16 lines of 64 characters, in an OS-9
\ file: "blocks" in the data directory, or the one named with USING.
\   n LIST   n LOAD   m n THRU   n BLOCK   UPDATE   FLUSH
UVARS CONSTANT BFD              \ the file's path; 0 when it is not open
VARIABLE SCR
VARIABLE BCUR                   \ the buffer used last
2 CONSTANT #BUFS                \ buffer: block number or -1, updated, text
CREATE BUFS #BUFS 1028 * ALLOT
BUFS #BUFS 1028 * ERASE         \ chance numbers there would keep words in TURNKEY
CREATE BNAME 40 ALLOT  BNAME 40 ERASE
: >BNAME ( a u -- ) DUP 38 > IF -38 THROW THEN DUP BNAME C! BNAME 1+
  2DUP + 13 SWAP C! SWAP MOVE ;
S" blocks" >BNAME
: BUF ( n -- buf ) 1028 * BUFS + ;
: EMPTY-BUFFERS #BUFS 0 DO -1 I BUF ! 0 I BUF 2 + ! LOOP 0 BUF BCUR ! ;
: OPEN-BLOCKS BFD @ ?DUP IF EXIT THEN BNAME 1+ 3 (OPEN)
  IF BNAME COUNT TYPE -33 THROW THEN DUP BFD ! EMPTY-BUFFERS ;
: PATH ( -- d ) OPEN-BLOCKS 256 * ;
: SIZE ( -- blocks ) 0 PATH 2 + $8D OCALL
  OREGS 2 + @ 64 * OREGS 6 + @ 10 RSHIFT + ;
: SEEK ( block -- ) DUP 10 LSHIFT OREGS 6 + ! 6 RSHIFT PATH $88 OCALL ;
: BWRITE ( addr u -- ) OPEN-BLOCKS (WRITE) THROW ;
\ New blocks up to this one are written blank
: EXTEND ( block -- ) SIZE 2DUP U> IF DUP SEEK PAD 64 BLANK
  ?DO 16 0 DO PAD 64 BWRITE LOOP LOOP ELSE 2DROP THEN ;
: BREAD ( addr block -- ) DUP SIZE U< IF SEEK 1024 OREGS 4 + ! PATH $89 OCALL
  ELSE DROP 1024 BLANK THEN ;
: PUT ( buf -- ) DUP 2 + @ IF DUP @ DUP EXTEND SEEK DUP 4 + 1024 BWRITE
  0 SWAP 2 + ! ELSE DROP THEN ;
: HIT ( block -- buf | 0 ) #BUFS 0 DO I BUF @ OVER = IF DROP I BUF DUP BCUR !
  UNLOOP EXIT THEN LOOP DROP 0 ;
\ Neither the newest buffer nor the one that is being loaded from; if these
\ are both, the newest
: VICTIM ( -- buf ) BCUR @ #BUFS 0 DO I BUF DUP BCUR @ =
  SWAP 4 + 'SOURCE @ = BLK @ 0<> AND OR 0= IF DROP I BUF LEAVE THEN LOOP
  DUP PUT DUP BCUR ! ;
: BUFFER ( block -- addr ) OPEN-BLOCKS DROP DUP HIT ?DUP 0= IF
  VICTIM 2DUP ! THEN NIP 4 + ;
: BLOCK ( block -- addr ) OPEN-BLOCKS DROP DUP HIT ?DUP 0= IF
  VICTIM -1 OVER ! 2DUP 4 + SWAP BREAD 2DUP ! THEN NIP 4 + ;
: UPDATE -1 BCUR @ 2 + ! ;
: SAVE-BUFFERS BFD @ IF #BUFS 0 DO I BUF PUT LOOP THEN ;
: FLUSH SAVE-BUFFERS EMPTY-BUFFERS ;
: CLOSE-BLOCKS FLUSH BFD @ ?DUP IF (CLOSE) 0 BFD ! THEN ;
: USING ( "file" -- ) CLOSE-BLOCKS PARSE-NAME >BNAME ;
: CREATE-BLOCKS ( "file" -- ) USING BNAME 1+ $030B (CREATE) THROW BFD !
  EMPTY-BUFFERS ;

\ Blocks as source
: BFRESH BCUR @ BLK @ BLOCK 'SOURCE ! BCUR ! ;
' BFRESH IMAGE 13 + !
: FROM-BLOCK ( block -- ) BLK ! 0 >IN ! 1024 #SOURCE ! 0 'SOURCE-ID ! FRESH ;
: LOAD ( block -- ) DUP 0= IF -35 THROW THEN
  SOURCE>R FROM-BLOCK INTERPRET R>SOURCE FRESH ;
: THRU 1+ SWAP ?DO I LOAD LOOP ;
: --> BLK @ 1+ FROM-BLOCK ; IMMEDIATE
: REFILL BLK @ ?DUP IF 1+ DUP SIZE U< IF FROM-BLOCK TRUE ELSE DROP FALSE THEN
  ELSE REFILL THEN ;
: \ BLK @ IF >IN @ 63 + -64 AND >IN ! ELSE POSTPONE \ THEN ; IMMEDIATE
: SAVE-INPUT >IN @ BLK @ 2 ;
: RESTORE-INPUT 2 <> IF TRUE EXIT THEN BLK @ OVER <> OVER 0<> AND IF
  FROM-BLOCK ELSE DROP THEN >IN ! FALSE ;
: LIST ( block -- ) DUP SCR ! CR ." Block " DUP . 16 0 DO CR I 2 .R SPACE
  DUP BLOCK I 64 * + 64 -TRAILING TYPE LOOP DROP CR ;

\ Overlays: words in 8K blocks outside the process's 64K, that take turns in
\ a few windows of its address space.
\   OVERLAY name   what follows goes into a new block
\   PUBLIC word    makes a word in it callable from everywhere
\   END-OVERLAY    back to the resident dictionary
\ A call that finds its block in the window costs little; another block costs
\ about 4200 cycles. Overlays with different windows do not get in each
\ other's way. An address in an overlay means nothing to another one in the
\ same window, and its variables keep their values.
: ALLRAM ( -- block ) 0 1 $39 OCALL OREGS @ ;
: DELRAM ( block -- ) 1 $51 OCALL ;
: CLRBLK ( addr -- ) OREGS 6 + ! 0 1 $50 OCALL ;
2 VALUE #WINDOWS                \ up to 4; the first OVERLAY makes them
VARIABLE OTURN
: IN-WINDOW ( n -- ) OTURN ! ;  \ for the next OVERLAY; else they take turns
CREATE OKEEP 0 , 0 , 0 , 0 ,    \ HERE, LATEST, TOP and the window meanwhile
: WINDOW ( n -- window ) 6 * WINDOWS + ;
\ An overlay: link, block, window, the stubs of its words, its length, LATEST
: >BLOCK 2 + ; : >WINDOW 4 + ; : >STUBS 6 + ; : >LENGTH 8 + ; : >LATEST 10 + ;
: MAPBLK ( block -- addr ) 1 $4F OCALL OREGS 6 + @ ;

\ The windows are the 8K areas right above the data memory, window 0 the
\ highest, so that the module, at the top, may grow. OS-9 maps a block at the
\ highest free address; fillers take what is above the windows.
S0 @ $1FFF + $E000 AND CONSTANT MEMTOP
CREATE FILLS 0 , 12 ALLOT  FILLS 14 ERASE       \ count and addresses
: WANTED ( n -- addr ) #WINDOWS 1- SWAP - $2000 * MEMTOP + ;
: FILLER ( addr -- ) 1 FILLS +! FILLS DUP @ CELLS + ! ;
: PLACE ( block n -- ) SWAP OVER WANTED >R BEGIN DUP MAPBLK DUP R@ <> WHILE
  DUP FILLER R@ U< ABORT" no room for the windows" REPEAT
  R> DROP ROT WINDOW TUCK 4 + ! 2 + ! ;
: OPEN-WINDOWS ( block -- ) WINDOWS 4 + @ IF DROP EXIT THEN
  #WINDOWS 0 DO DUP I PLACE LOOP DROP ;
\ The blocks are not the process's own: OS-9 does not free them at its end
: FREE-OVERLAYS 4 0 DO I WINDOW 0 OVER ! DUP >BLOCK @ IF DUP 4 + @ CLRBLK
  0 OVER >BLOCK ! 0 OVER 4 + ! THEN DROP LOOP
  BEGIN FILLS @ WHILE FILLS DUP @ CELLS + @ CLRBLK -1 FILLS +! REPEAT
  OVERLAYS @ BEGIN ?DUP WHILE DUP >BLOCK DUP @ ?DUP IF DELRAM THEN 0 SWAP !
  @ REPEAT ;
: SWITCH ( here latest top -- ) TOP ! LATEST ! DP ! ;
: KEEP HERE OKEEP ! LATEST @ OKEEP 2 + ! TOP @ OKEEP 4 + ! ;
: KEPT OKEEP @ OKEEP 2 + @ OKEEP 4 + @ ;
: OWIN ( -- window ) OKEEP 6 + @ ;
\ The end of the window; at $FE00 the hardware's own addresses begin
: OTOP ( -- addr ) OWIN 4 + @ $E000 = IF $FE00 ELSE OWIN 4 + @ $2000 + THEN ;
: OVERLAY OWIN ABORT" an overlay in an overlay" ['] FREE-OVERLAYS ATBYE !
  CREATE HERE OVERLAYS @ , OVERLAYS ! 0 , OTURN @ WINDOW , 0 , 0 , 0 ,
  ALLRAM DUP OVERLAYS @ >BLOCK ! OPEN-WINDOWS
  OTURN @ 1+ #WINDOWS MOD OTURN ! KEEP
  OVERLAYS @ >WINDOW @ OKEEP 6 + ! OVERLAYS @ >BLOCK @ OWIN (WINDOW)
  OWIN 4 + @ LATEST @ OTOP SWITCH ;
VARIABLE OXT 2VARIABLE OHERE
\ A stub: jsr DOOVL, block, window, xt, the next stub
: PUBLIC PARSE-NAME 2DUP FIND-NAME DUP 0= IF -13 THROW THEN NAME>INT OXT !
  HERE LATEST @ OHERE 2! KEPT SWITCH
  HEADER $BD C, DOOVL , HERE OVERLAYS @ >BLOCK @ , OWIN , OXT @ ,
  OVERLAYS @ >STUBS DUP @ , !
  KEEP OHERE 2@ OTOP SWITCH ;
: END-OVERLAY HERE OWIN 4 + @ - OVERLAYS @ >LENGTH !
  LATEST @ OVERLAYS @ >LATEST !
  KEPT SWITCH 0 OWIN (WINDOW) 0 OKEEP 6 + ! ;

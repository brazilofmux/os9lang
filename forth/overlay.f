\ Overlays: words in 8K blocks outside the process's 64K, that take turns in
\ a few windows of its address space.
\   OVERLAY name   what follows goes into a new block
\   PUBLIC word    makes a word in it callable from everywhere
\   END-OVERLAY    back to the resident dictionary
\ A call that finds its block in the window costs little; another block costs
\ about 4200 cycles. Overlays with different windows do not get in each
\ other's way. An address in an overlay means nothing to another one in the
\ same window, and its variables keep their values.
CREATE OREGS 8 ALLOT
: OCALL ( x n call -- ) >R OREGS ! OREGS 2 + ! OREGS R> SYSCALL THROW ;
: ALLRAM ( -- block ) 0 1 $39 OCALL OREGS @ ;
: DELRAM ( block -- ) 1 $51 OCALL ;
: CLRBLK ( addr -- ) OREGS 6 + ! 0 1 $50 OCALL ;
2 VALUE #WINDOWS                \ up to 4, if so much address space is free
VARIABLE OTURN
CREATE OKEEP 0 , 0 , 0 , 0 ,            \ HERE, LATEST, TOP and the window meanwhile
: WINDOW ( n -- window ) 6 * WINDOWS + ;
\ The blocks are not the process's own: OS-9 does not free them at its end
: FREE-OVERLAYS 4 0 DO I WINDOW 0 OVER ! 2 + DUP @ IF DUP 2 + @ CLRBLK
  0 SWAP ! ELSE DROP THEN LOOP
  OVERLAYS @ BEGIN ?DUP WHILE DUP 2 + @ DELRAM @ REPEAT 0 OVERLAYS ! ;
: SWITCH ( here latest top -- ) TOP ! LATEST ! DP ! ;
: KEEP HERE OKEEP ! LATEST @ OKEEP 2 + ! TOP @ OKEEP 4 + ! ;
: KEPT OKEEP @ OKEEP 2 + @ OKEEP 4 + @ ;
: OWIN ( -- window ) OKEEP 6 + @ ;
: OTOP ( -- addr ) OWIN 4 + @ $2000 + ;
: OVERLAY OWIN ABORT" an overlay in an overlay" ['] FREE-OVERLAYS ATBYE !
  CREATE HERE OVERLAYS @ , ALLRAM , OVERLAYS ! OTURN @ WINDOW ,
  OTURN @ 1+ #WINDOWS MOD OTURN ! KEEP
  OVERLAYS @ 2 + 2@ SWAP DUP OKEEP 6 + ! (WINDOW)
  OWIN 4 + @ LATEST @ OTOP SWITCH ;
VARIABLE OXT 2VARIABLE OHERE
: PUBLIC PARSE-NAME 2DUP FIND-NAME DUP 0= IF -13 THROW THEN NAME>INT OXT !
  HERE LATEST @ OHERE 2! KEPT SWITCH
  HEADER $BD C, DOOVL , OVERLAYS @ 2 + @ , OWIN , OXT @ ,
  KEEP OHERE 2@ OTOP SWITCH ;
: END-OVERLAY KEPT SWITCH 0 OWIN (WINDOW) 0 OKEEP 6 + ! ;

\ keep is right whatever it is; tiny, an ordinary program, is small, too
INCLUDE core.f
INCLUDE save.f
CREATE PADDING 0 ALLOT
INCLUDE keeping.f
MAIN
: UNUSED1 ." not needed" ; : HUGE [ HERE 3000 DUP ALLOT ERASE ] ;
' MAIN TURNKEY first
CREATE ARRAY 3000 ALLOT
: MAIN2 MAIN ;
' MAIN2 TURNKEY keep
: HI 42 . ;
' HI TURNKEY tiny
ALL @ . .( = all)
BYE

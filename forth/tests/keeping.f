\ What TURNKEY must not leave out: every word here is needed, one way or another
: W1 ." one " ; : W2 ." two " ; : W3 ." three " ; : W4 ." four " ;
: W5 ." five " ; : W6 ." six " ; : W7 ." seven " ; : W8 ." eight " ;
: W9 ." nine " ; : W10 ." ten " ; : W11 ." eleven " ; : W12 ." twelve " ;
: W13 ." thirteen " ; : W14 ." fourteen " ; : W15 ." fifteen " ;
CREATE ODD 7 C, ' W1 , ' W2 ,   \ xts at an odd distance
DEFER D1 ' W3 IS D1
\ A byte, then an xt, inside code
: (BX) R> COUNT . DUP @ SWAP 2 + >R EXECUTE ;
: BX POSTPONE (BX) 5 C, ' , ; IMMEDIATE
: INLINE BX W4 BX W5 ;
\ A string inside code, by a word of ours
: (SAY) R> COUNT 2DUP + >R TYPE SPACE ;
: SAY" POSTPONE (SAY) [CHAR] " PARSE S, ; IMMEDIATE
: SAYS SAY" a" W6 SAY" bcd" W7 SAY" ef" ;
\ Code and data without a name behind a definition
: FIRST. ." first " ;
:NONAME W8 ; CONSTANT N1
: SECOND. ." second " ;
HERE 1 C, ' W9 , CONSTANT N2
: DOER CREATE , DOES> @ DUP IF EXECUTE EXIT THEN DROP ." none " ;
' W10 DOER GO10  0 DOER GO0
\ Branches past an EXIT, loops, CASE
: PATHS ( n -- ) DUP 0= IF DROP W11 EXIT THEN  DUP 1 = IF DROP EXIT THEN
  0 ?DO I 2 = IF LEAVE THEN I . LOOP W12 ;
: PICKS ( n -- ) CASE 1 OF W13 ENDOF 2 OF W14 ENDOF ." other " ENDCASE ;
\ An address in the middle of data, in a literal
CREATE TABLE 11 , 22 , ' W15 , 33 ,
: MIDDLE [ TABLE 4 + ] LITERAL @ EXECUTE ;
HERE 64 , CONSTANT N3           \ data behind other data
: MAIN ODD 1+ @ EXECUTE ODD 3 + @ EXECUTE D1 INLINE SAYS FIRST. N1 EXECUTE
  SECOND. N2 1+ @ EXECUTE GO10 GO0 0 PATHS 1 PATHS 5 PATHS 1 PICKS 2 PICKS 3 PICKS
  MIDDLE N3 @ . S\" q\q" TYPE CR ;

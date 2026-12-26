INCLUDE core.f
INCLUDE block.f
CREATE-BLOCKS testblocks
UNUSED U.
CREATE-BLOCKS blocks
SIZE .
: TX ( a u line block -- ) BLOCK SWAP 64 * + SWAP MOVE UPDATE ;
S" .( in one ) 2 LOAD .( back in one) \ comment" 0 1 TX
S" : THRICE DUP DUP + + ; 5 THRICE ." 1 1 TX
S" .( in two )" 3 2 TX
S" ( a comment ) : A2 .( compiling) 22 ; A2 ." 4 2 TX
S" .( three ) 1 0 /" 0 3 TX
SIZE . FLUSH SIZE .
1 LOAD
1 3 THRU
2 LIST
3 SIZE . .
0 LOAD
USING nofile 1 LIST
USING blocks 7 BLOCK DROP 1 LOAD
BYE

* shared by brun and its functions
* ours, in the direct page, after what is shared
OCNT    rmb     2               what waits in OUTBUF
POS     rmb     2               the column, from 0
WID     rmb     2               columns; 0: no end
TTY     rmb     1               standard output is a terminal
* SINGLE's
SRET    rmb     2               where a routine goes back to
KRET    rmb     2               and those that call others
FRET    rmb     2
SEXP    rmb     2               the result's sign and exponent
SEXB    rmb     2
SDIF    rmb     1
SIP     rmb     2
STMP    rmb     4
STMP2   rmb     6
SCNT    rmb     1
SLOST   rmb     1
SLOW    rmb     2
SVH     rmb     2
SVL     rmb     2
SVB     rmb     4
SQ1     rmb     2
SQ2     rmb     2
FM      rmb     4
FR      rmb     4
FZ      rmb     4
FTMP    rmb     4               a SINGLE as memory has it
USAV    rmb     2               U, while it is used for something else
PX      rmb     2
PEND    rmb     2
CY      rmb     2
DPT     rmb     2
EXPN    rmb     2
QUAD    rmb     1
INV     rmb     1
ADD4    rmb     1
PSGN    rmb     1
SBITS   rmb     1
LIBB    rmb     2               where the functions are
ENDDP   equ     .
SEED    rmb     3               RND's last number
E.OVF   equ     6               errors of the shared part, by QuickBASIC's
E.ZERO  equ     11              numbers
E.IDX   equ     9
E.VAL   equ     5
E.NIL   equ     51
E.STACK equ     28
E.MEM   equ     7
TRUE    equ     -1

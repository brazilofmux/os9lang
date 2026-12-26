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
LIBB    rmb     2               the window with the native code of the program's
SPTR    rmb     2               the string space's end
TDES    rmb     2               the descriptor of the string made last
SLEN    rmb     2
FP      rmb     2               INPUT's next field, and the end of its line
FEND    rmb     2
EKO     rmb     1               the keyboard's echo is off
LIBP    rmb     1               the page at LIBB
LIBC    rmb     2               the window with a second such page
ENDDP   equ     .
* and what startup does not clear
SEED    rmb     3               RND's last number
SBOT    rmb     2               the string space's start
TSP     rmb     2               the next of TEMPS
ARRB    rmb     2               where the arrays' memory begins, and ends
ATOP    rmb     2
DPAGE   rmb     1               the next DATA: its page + 1 (0: none), its place
DOFF    rmb     2
* LONG's and DOUBLE's
XS      rmb     1               the result's sign
YE      rmb     2               two DOUBLEs as on the stack: sign and exponent,
YM      rmb     8               64 bits
XE      rmb     2
XM      rmb     8
XG      rmb     2               and what is under x's: 16 bits, the last for any more
PR      rmb     16              a product
AW      rmb     2
MW      rmb     2
CNT     rmb     1
DB      rmb     2               a decimal number, see decimal.asm
DN      rmb     2
STICKY  rmb     1
ANY     rmb     1
DRET    rmb     2               where to go back to
ERET    rmb     2
TPTR    rmb     2
YSAV    rmb     10              an operand put aside
LEFT    rmb     2               characters of a number still to come
ENDDP2  equ     .               (at most $100)
TEMPS   equ     $0500           descriptors of strings in an expression
TEND    equ     TEMPS+24*4
E.OVF   equ     6               errors of the shared part, by QuickBASIC's
E.ZERO  equ     11              numbers
E.IDX   equ     9
E.VAL   equ     5
E.NIL   equ     51
E.STACK equ     28
E.MEM   equ     7
TRUE    equ     -1

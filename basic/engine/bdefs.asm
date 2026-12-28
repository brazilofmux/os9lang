* shared by brun and its functions
* ours, in the direct page, after what is shared
OCNT    rmb     2               what waits in OUTBUF
POS     rmb     2               the column, from 0
WID     rmb     2               columns; 0: no end
TTY     rmb     1               standard output is a terminal
* the last four are a file's while PRINT # goes to it, and so are these
OUTA    rmb     2               the buffer
OUTP    rmb     1               the path; 1: standard output, $80: a record in memory
LIBF    rmb     1               the page with files.asm + 1, or 0; that with extra.asm
LIBX    rmb     1
FPGE    rmb     1               the program's page, while that one is current
LIBG    rmb     1               as LIBF: that with graph2.asm (three behind it: see libs)
LIBM    rmb     1               and that with music.asm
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
LIBB    rmb     2               the window with brunlib's first part
SPTR    rmb     2               the string space's end
TDES    rmb     2               the descriptor of the string made last
SLEN    rmb     2
FP      rmb     2               INPUT's next field, and the end of its line
FEND    rmb     2
EKO     rmb     1               the keyboard's echo is off
INMEM   rmb     1               a program in memory: CODE is its control block
LIBC    rmb     2               and the one with its second
TRAPV   rmb     2               where a run-time error goes (0: the program ends)
BUSY    rmb     1               one is being handled
ONPG    rmb     1               the handler: its page + 1 (0: none), its place
ONPL    rmb     2
        ifdef   M6809
T8      rmb     2               a 6309's registers: see ../../engine/to9.py. ERR and ERL are elsewhere there
P9      rmb     2
        else
ERRV    rmb     2               ERR, ERL
ERLV    rmb     2
        endc
RDIP    rmb     2               IPSAV when an item of DATA was taken
GRAFW   rmb     2               the window with graph.asm
SCR     rmb     2               its hooks, while a screen is open: 0, a pause; 3, on; 6, the end; 9, CLS
FARV    rmb     2               far.asm's code for large arrays, when there is one
ENDDP   equ     .
* and what startup does not clear
SEED    rmb     3               RND's last number
SBOT    rmb     2               the string space's start
TSP     rmb     2               the next of TEMPS
ARRB    rmb     2               where the arrays' memory begins, and ends
ATOP    rmb     2
DPAGE   rmb     1               the next DATA: its page + 1 (0: none), its place
DOFF    rmb     2
LPG     rmb     1               the page of brunlib's first part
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
LEFT    rmb     2               characters of a number still to come
ENDSCR  equ     .
ENDDP2  equ     .               (at most $100)
        ifgt    ENDDP2-$100
        error   the direct page is full
        endc
TEMPS   equ     $0500           descriptors of strings in an expression
TEND    equ     TEMPS+24*4
* and behind them, for errors: the frame, S, the statement, and the next
TRU     equ     TEND
TRS     equ     TEND+2
TRPG    equ     TEND+4
TRPL    equ     TEND+5
TNPG    equ     TEND+7
TNPL    equ     TEND+8
TM6     equ     TEND+10         the main program's -6,u to -1,u
TM2     equ     TEND+14
OLDPG   equ     TEND+16         where that item of DATA is
OLDOF   equ     TEND+17
LOW     equ     TEND+19         a part of the stack
HIGH    equ     TEND+21
RDEND   equ     TEND+23         IPSAV when that item is in its variable's form
MAINU   equ     TEND+25         the main program's frame
        ifdef   M6809
W9      equ     FREEL           what is W on a 6309
T9      equ     WWID            scratch, for a moment
J       equ     OUTF            jmp [TAB+instruction]: NEXT puts it there (5 bytes)
ERRV    equ     TEND+27
ERLV    equ     TEND+29
        endc
E.OVF   equ     6               errors of the shared part, by QuickBASIC's
E.ZERO  equ     11              numbers
E.IDX   equ     9
E.VAL   equ     5
E.NIL   equ     51
BREAK   equ     255             (for basic: a signal)
E.STACK equ     28
E.MEM   equ     7
TRUE    equ     -1
* The header's word at 20 is the memory that a program needs, but its lower byte is the upper one of
* the most that it may have without that need: $A0, and a window's $20 less for each of dbls.asm
* and graph.asm, so that the engine, brunlib's first part and a page of the program fit, too.
* a program in memory: the control block, which the one who starts us has filled. Our
* parameter is * and its number, four digits of 4 bits + $40. In it are the header as in a file,
C.ERR   equ     26              what we leave there: the error (0: none), its page and place
C.PAGE  equ     27
C.OFF   equ     28
C.CMD   equ     30              what to do next, after a pause: 1 a statement, 2 one that goes into the
*                               program, 3 on after STOP, 4 end. And: is the program another one?
C.NEW   equ     31
C.BLKS  equ     32              the blocks of the pages, 2 bytes each: LIBPG of the program,
C.DATA  equ     256             and brunlib's 7; the static data
        ifdef   M6809
LIBPG   equ     54              (it has ten)
        else
LIBPG   equ     56
        endc
FARX    equ     12              its entry for the end
GENTRY  equ     126             where graph.asm goes on to its routines
BLKS    equ     PARMS           (where we keep them: 128 bytes)
* A program has at most 32 pages there. So these are in the control block, too:
PARNT   equ     BLKS+80         the process to tell when we pause; 0: we end instead
WAKE    equ     BLKS+81
DIRF    equ     BLKS+82         it is a statement without a line
CONTS   equ     BLKS+84         S after STOP or Break: see pstop. 0: no way on
RETA    equ     BLKS+86
SLPT    equ     BLKS+88         SLEEP was interrupted
STOPPED equ     254             (for basic, as BREAK)
BRKAT   equ     253             Break, and the place is the next instruction
LIBTMP  equ     $2000           (a program has at least 24K, and the stack is above)
        ifdef   M6809           what a 6809's brun needs besides
AUXR    equ     BLKS+90         where a routine in funcs.asm's page goes back to, its place in AUXF or AUXS, the page before
AUXO    equ     BLKS+92
AUXP    equ     BLKS+94
LIBA    equ     BLKS+95         as LIBF: funcs.asm, DOUBLE's functions, and more of graph2.asm
LIBD    equ     BLKS+96
LIBH    equ     BLKS+97
LMASK   equ     BLKS+98         the parts of brunlib still to be loaded
AUXF    equ     114             behind the jumps of links.asm
AUXS    equ     116
AUXI    equ     118
AUXZ    equ     120
AUXE    equ     122
LIBVER  equ     $0906
        else
LIBVER  equ     6               brunlib's first word; pasm.py puts it there
        endc

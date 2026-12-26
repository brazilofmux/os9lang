* what graph.asm and graph2.asm share
BASIC   equ     1
        include defs.asm
        include bdefs.asm
I$Dup   equ     $82
SS.ScInf equ    $8F             the screen: A blocks, from B on, X the offset there; Y, U: its size
MMU     equ     $FFA8           a process's registers
LINES   equ     200
BATCH   equ     8               dots drawn with interrupts masked, and bytes filled
FILLED  equ     128

* scratch, in place of LONG's and DOUBLE's, which nothing needs over a statement
        org     XS              while the arguments are read
FLG     rmb     2               what the statement has, see its routine
RET     rmb     2
RET2    rmb     2
TFM     rmb     4               a SINGLE as memory has it
FRC     rmb     2
STK     rmb     1
RET3    rmb     2
PTX     rmb     2               a point, on the screen
PTY     rmb     2
        org     XS              and while we draw
COL     rmb     1               the colour, in all dots of a byte
NM      rmb     1               the bits of a byte that stay
DOT     rmb     1               the dot in the byte, from the left
BLK     rmb     1               the block, and the window's own
OWN     rmb     1
WEND    rmb     2               the window's end
MAJ4    rmb     2               four times the longer side, and the other
MIN4    rmb     2
NDOT    rmb     2               dots, or bytes, to come
SB      rmb     2               a row down or up, in bytes
BAT     rmb     1
YMAJ    rmb     1               the longer side is Y's
EE      rmb     2
CA      rmb     2               clipping: this end, the other one
        org     XS+24
STY     rmb     2               the style
FLH     rmb     1               FLG's first byte
GC      rmb     2               the colour as it was given
X0      rmb     2               the first point, and the second
Y0      rmb     2
X1      rmb     2
Y1      rmb     2
AX      rmb     2               the line that is drawn: its ends. The order is used
AY      rmb     2
BX      rmb     2
BY      rmb     2
CB      rmb     2
CBIT    rmb     1
CN      rmb     2
CD      rmb     2
CDEN    rmb     2
        ifgt    .-ENDSCR
        error   too much scratch
        endc
* CIRCLE's and PAINT's, in place of SINGLE's
        org     SRET
KX      rmb     2               the point of the circle that is not squeezed: KX >= KY
KY      rmb     2
CERR    rmb     4
XFX     rmb     6               KX times the factor of X, of Y; KY so: 16 bits, 32 behind the point
XFY     rmb     6
YFX     rmb     6
YFY     rmb     6
RXX     rmb     2               and rounded, in the same order
RXY     rmb     2
RYX     rmb     2
RYY     rmb     2
RPX     rmb     2               a point, y going up
RPY     rmb     2
PTI     rmb     1               its number, its octant
PTK     rmb     1
        ifgt    .-USAV
        error   too much scratch
        endc
        org     SRET
PLIM    rmb     2               the last column to look at
PEND1   rmb     2               the end of the row in RB
PE      rmb     1               what a dot must not be
PNUM    rmb     2               spans to do
PROW    rmb     2
PFST    rmb     1               the first one
PBP     rmb     1               the border's colour, in all dots of a byte
PCH     rmb     1
PX1     rmb     2
PDST    rmb     2
PRB     rmb     2               where the row is

* ours, while a screen is open; Y points here. The masks must be first
        org     0
V.NM    rmb     8               by dot: the bits that stay
V.LM    rmb     8               those of the dots before it
V.RM    rmb     8               those of the dots after it
* a mode's: as in modes
V.MODE  rmb     1
V.TYPE  rmb     1               the window's type
V.CHRS  rmb     1               characters in a row
V.W     rmb     2               the last column
V.BPR   rmb     1               bytes in a row
V.S2    rmb     1               more than 2 dots in a byte? more than 4?
V.S3    rmb     1
V.PM    rmb     1               dots in a byte - 1
V.LAST  rmb     1               the last colour
V.MUL   rmb     1               a colour in all dots of a byte is it times this
V.BITS  rmb     1               bits in a dot
V.FG    rmb     1
V.PATH  rmb     1
V.SBLK  rmb     1
V.SOFF  rmb     2
V.OWN   rmb     1
V.REG   rmb     2
V.VX1   rmb     2               what can be drawn on
V.VX2   rmb     2
V.VY1   rmb     2
V.VY2   rmb     2
V.OX    rmb     2               where coordinates count from
V.OY    rmb     2
V.VIEW  rmb     1               there is a VIEW
V.WIN   rmb     1               there is a WINDOW: 1, or 3 if Y goes down (SCREEN)
V.WX1   rmb     4               it: SINGLEs
V.WY1   rmb     4
V.WX2   rmb     4
V.WY2   rmb     4
* points as the program has them: two INTEGERs, or, with a WINDOW, two SINGLEs
V.LP    rmb     8               the last one
V.PT    rmb     8               the one just read
V.BS    rmb     8               what STEP counts from
V.P2    rmb     8
V.NW    rmb     16              WINDOW's arguments
V.SOFT  rmb     2               S, if an overflow is not an error
V.RF    rmb     6               CIRCLE's: the radius
V.ASP   rmb     6               the aspect
V.S     rmb     18              the start: cosine, sine, angle; the end
V.E     rmb     18
V.R     rmb     2
V.FX    rmb     6               the factors, as XFX
V.FY    rmb     6
V.NEG   rmb     1               a negative aspect
V.ARC   rmb     1               0: all of it; 1 to 3, see onarc
V.SK    rmb     1               the octants of the ends, and the points there
V.SX    rmb     2
V.SY    rmb     2
V.SL    rmb     1               it has a line to the middle
V.EK    rmb     1
V.EX    rmb     2
V.EY    rmb     2
V.EL    rmb     1
V.FULL  rmb     1               it ends at 2 pi
V.SAV   rmb     3               the standard paths that were the text's, + 1
V.WID   rmb     2
V.J     rmb     2*32            where graph2.asm finds what it needs of graph.asm
VSIZE   equ     .
MSIZE   equ     V.FG-V.MODE
GENTRY2 equ     114
SECOND  equ     6               the first routine of graph2.asm

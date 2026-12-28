* crun's own part of the direct page, after what is shared
        include ../../engine/defs.asm
PGW     rmb     2               the current page's number, and its address's first byte: what a
*                               call keeps to come back
NEG2    rmb     2               (the signs of a and b)
STDIN   rmb     2               these FILEs
STDOUT  rmb     2
ERRP    rmb     2               where errno is
* the numbers': see ../../engine/single.asm, double.asm and decimal.asm
SRET    rmb     2
SEXP    rmb     2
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
XS      rmb     1
YE      rmb     2
YM      rmb     8
XE      rmb     2
XM      rmb     8
XG      rmb     2
PR      rmb     16
AW      rmb     2
MW      rmb     2
CNT     rmb     1
DB      rmb     2
DN      rmb     2
DPT     rmb     2
EXPN    rmb     2
CY      rmb     2
STICKY  rmb     1
ANY     rmb     1
QUAD    rmb     1
INV     rmb     1
ADD4    rmb     1
PSGN    rmb     1
DRET    rmb     2
ERET    rmb     2
FRET    rmb     2
KRET    rmb     2
TPTR    rmb     2
LEFT    rmb     2
DRES    rmb     8               a function's result, if it is a double
* and between crun and crunlib, the page with the doubles' arithmetic
LIBP    rmb     1               its number
PGWS    rmb     2               PGW of the program, while it is current
LEND    rmb     2               where an instruction of crunlib's ends,
LERR    rmb     2               with run-time error B
LRET    rmb     2               and a routine, with D
LSP     rmb     2               S when a routine began; 0: it is an instruction
LFILE   rmb     2               an error's file
FBLK    rmb     1               see fastmap: the block with our process descriptor
FOFF    rmb     2               and where in it the blocks we have are; 0: ask the system
PICT    rmb     1               a picture covers the terminal that errors go to (c/lib/window.c)
EFR     rmb     2               U when an error came
ATERR   rmb     2               a function that is called after one, or 0 (../../pascal/lib/rt.c)
        ifdef   M6809
PMAP    equ     WORK+61         (crunlib has three pages there)
        else
PMAP    equ     WORK+63         where each page is: its address's first byte, or 0. 64 pages and crunlib (PARMS follows)
        endc
NVEC    equ     $F0             native code's ways into crun: five jmp's (c/src/native.c knows where, and
*                               where PGW and HLIM are)
        ifne    PGW-$3D
        error   native.c has another PGW
        endc
        ifne    HLIM-5
        error   native.c has another HLIM
        endc
        ifne    WINS-$18        so do lib/gfx.asm's, and that this is scratch
        error   gfx.asm has another WINS
        endc
        ifne    SRET-$47
        error   gfx.asm has another SRET
        endc
        ifne    DRES-$B2
        error   gfx.asm has another DRES
        endc
        ifne    PICT-$CA
        error   window.c has another PICT
        endc
        ifne    ATERR-$CD
        error   pascal/lib/rt.c has another ATERR
        endc
        ifgt    .-NVEC
        error   the direct page is full
        endc
* The versions. A program's file says for which crun it was made; crun runs those up to its own, and says so if it is too old.
* tools/build.sh stops if the instructions, the layout of memory or crunlib are others than versions.txt has for these numbers
FVER    equ     '5              programs: '3 is C 0.1 to 0.5, ISLISP 0.1 and 0.2, xBase 0.1; '4 is xBase 0.2 and os9lang 0.2 and 0.3
LIBVER  equ     2               crunlib's first word
        ifdef   M6809
ERRSIZE equ     1200
        else
ERRSIZE equ     1100            at most: what is behind its page (crunerr.asm)
        endc
E.ZERO  equ     3
E.OVF   equ     6
E.INT   equ     7
E.RNG   equ     8
        ifdef   M6809
        include m6809.asm
        endc

* crun: runs C's P-code under NitrOS-9 Level 2 on a 6309
*   crun file [parameters]
* ../docs/design.md describes it, pcode.txt the instructions. In short:
*   D  the top of the evaluation stack      S  the rest of it
*   Y  the next instruction                 U  the frame
*   E  always 1, the page of the jump table; W is an instruction's address
* A frame, from U: PGW and Y of the caller, its U; from 6 up the arguments, the first one lowest.
* Below U the local variables. After a call instruction there is a byte: how much the arguments
* take, which the return takes away
CC      equ     1
FASTMAP equ     1               setpage changes the blocks itself
        include defs.asm
MAGIC   equ     $6363           ccP4: the file's first bytes; the 4 is FVER
MAGIC2  equ     $5000
E.PTR   equ     4
E.MEM   equ     9
MAXERR  equ     25              the last of errors.txt
E.STACK equ     25

        mod     eom,name,$11,$81,start,MEMORY
name    fcs     /crun/
        fcb     1

        include start.asm
        include code.asm
        include arith.asm
        include long.asm
        include float.asm
        include single.asm
        include natives.asm
* ----------------------------------------------------------------- errors, the end
badzero ldb     #E.ZERO
operr   sty     <IPSAV
* run-time error B in the instruction before IPSAV: its line is found in the P-code file
rterr   stb     <ERRNO
        lbsr    flush
        lds     <STOP
        include errline.asm
ovf     ldb     #E.OVF
        lbra    operr
badnew  leax    m_new,pcr
        bra     bf1
badlib  leax    m_lib,pcr       (there is none, or it is of another version)
        bra     bf1
badfile leax    m_bad,pcr
bf1     pshs    x
        leax    m_err,pcr
        lbsr    errmsg
        puls    x
        ldy     #80
        lda     #2
        SYS     I$WritLn
        ldb     #1
        bra     quit
m_bad   fcc     "no program"
        fcb     13
m_new   fcc     "needs a newer crun"
        fcb     13
m_lib   fcc     "needs its crunlib"
        fcb     13
badmem  ldb     #$CF            E$MemFul
oserr   equ     *
* end with status B, and the blocks given back
quit    pshs    b
        lbsr    flush
        tst     <HAVE
        beq     qt9
        clr     <HAVE
        ldx     #WINS
qt1     tst     <NWIN
        beq     qt2
        ldu     1,x
        ldb     #1
        SYS     F$ClrBlk
        leax    3,x
        dec     <NWIN
        bra     qt1
qt2     ldx     <CODE
        ldb     <PAGES
        SYS     F$DelRAM
qt9     puls    b
        SYS     F$Exit
* a signal ends the program: Break and the like
sig     bra     quit
        include inexec.asm
        include digits.asm

        include tables.inc

        emod
eom     equ     *

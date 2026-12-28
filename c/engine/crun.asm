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
MAGIC   equ     $6363           ccP5: the file's first bytes; the 5 is FVER
        ifdef   M6809
MAGIC2  equ     $3900           (cc95: made with a library for a 6809. The others have the 6309's instructions)
        else
MAGIC2  equ     $5000
        endc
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
        ifndef  M6809
        include single.asm
        endc
        include natives.asm
* ----------------------------------------------------------------- errors, the end
badzero ldb     #E.ZERO
operr   sty     <IPSAV
* run-time error B in the instruction before IPSAV: its line is found in the P-code file
rterr   stb     <ERRNO
        stu     <EFR
        lbsr    flush
        lda     #15             (if the program has all paths open there would be none for us)
        SYS     I$Close
        tfr     s,d             behind crunlib's page is what says where it was. It goes on the stack, if
        subd    #ERRSIZE+64-256 there is room
        cmpd    <HLIM
        bhs     er2
        lds     <STOP
er2     lbsr    openlib
        bcs     noline
        ldx     #0
        ifdef   M6809
        ldu     #LPAGES*PGSIZE
        else
        ldu     #PGSIZE
        endc
        SYS     I$Seek
        leas    -ERRSIZE,s
        leax    ,s
        ldy     #ERRSIZE
        SYS     I$Read
        SYS     I$Close
        leax    ,s
        ldd     ,x++
        cmpd    #'E*256+FVER
        bne     noline
        jsr     ,x
aterr1  lds     <STOP           the program may want to close its files
        ldx     #0
        ldd     <ATERR
        stx     <ATERR
        tstd
        lbne    o_calli
        ldb     #2
        lbra    quit
noline  leax    m_noln,pcr
        bsr     say
        bra     aterr1
ovf     ldb     #E.OVF
        lbra    operr
badnew  leax    m_new,pcr
        bra     bf1
        ifndef  M6809
badcpu  leax    m_cpu,pcr
        bra     bf1
        endc
badlib  leax    m_lib,pcr       (there is none, or it is of another version)
        bra     bf1
badfile leax    m_bad,pcr
bf1     bsr     say
        ldb     #1
        bra     quit
say     pshs    x
        leax    m_err,pcr
        ldy     #6
        lda     #2
        SYS     I$Write
        puls    x
        ldy     #80
        SYS     I$WritLn
        rts
m_err   fcc     "crun: "
        ifdef   M6809
m_bad   fcc     "not a program for a 6809"
        else
m_bad   fcc     "not a program for a 6309"
        fcb     13
m_cpu   fcc     "needs a 6309"
        endc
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
m_noln  fcc     "run-time error (no crunlib)"
        fcb     13
        include inexec.asm
        include digits.asm

        include tables.inc

        emod
eom     equ     *

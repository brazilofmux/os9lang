* shared by prun and brun: stack, whole numbers, comparisons; run-time errors, the end
o_drop  puls    d
        NEXT
o_nip   leas    2,s
        NEXT
o_swp   ldx     ,s
        std     ,s
        tfr     x,d
        NEXT
o_pick  pshs    d
        ldb     ,y+
        clra
        lslb
        rola
        ldd     d,s
        NEXT

o_add   addd    ,s++
        lbvs     ovf
        NEXT
o_sub   tfr     d,w
        puls    d
        subr    w,d
        lbvs    ovf
        NEXTE
o_sqr   pshs    d
o_mul   muld    ,s++
        tstw
        bmi     mul1
        cmpd    #0
        lbne     ovf
        tfr     w,d
        NEXTE
mul1    cmpd    #-1
        lbne     ovf
        tfr     w,d
        NEXTE
o_div   std     <T0
        lbeq     badzero
        ldw     ,s++
        sexw
        divq    <T0
        ifdef   BASIC
        lbvs    badzero         -32768 \ -1, as on a PC
        else
        lbvs     ovf
        endc
        tfr     w,d
        NEXTE
        ifdef   BASIC           the remainder has the dividend's sign
o_mod   std     <T0
        lbeq    badzero
        ldw     ,s++
        sexw
        divq    <T0
        lbvs    badzero         -32768 mod -1, as on a PC
        lde     #TAB/256
        NEXT
        else
o_mod   std     <T0
        lble     badmod
        ldw     ,s++
        sexw
        divq    <T0
        tsta
        bpl     mod1
        addd    <T0
mod1    lde     #TAB/256
        NEXT
        endc
o_abs   tsta
        bpl     abs1
o_neg   negd
        ifdef   BASIC
        lbvs    ovf
        else
        bvs     ovf
        endc
abs1    NEXT
o_odd   andd    #1
        NEXT
        ifdef   BASIC
o_inv   comd
        NEXT
o_xor   eord    ,s++
        NEXT
o_eqv   eord    ,s++
        comd
        NEXT
o_imp   ldw     ,s++
        comw
        orr     w,d
        NEXTE
        else
o_not   eorb    #1
        NEXT
        endc
o_and   andd    ,s++
        NEXT
o_or    ord     ,s++
        NEXT
* a comparison: D is the right side, the stack has the left
true    ldd     #TRUE
        NEXT
o_eq    cmpd    ,s++
        beq     true
        clrd
        NEXT
o_ne    cmpd    ,s++
        bne     true
        clrd
        NEXT
o_lt    cmpd    ,s++
        bgt     true
        clrd
        NEXT
o_le    cmpd    ,s++
        bge     true
        clrd
        NEXT
o_gt    cmpd    ,s++
        blt     true
        clrd
        NEXT
o_ge    cmpd    ,s++
        ble     true
        clrd
        NEXT

* ----------------------------------------------------------------- errors
ovf     ldb     #E.OVF
        bra     operr
badzero ldb     #E.ZERO
        bra     operr
        ifndef  BASIC
badmod  ldb     #2
        bra     operr
        endc
badidx  ldb     #E.IDX
        bra     operr
badval  ldb     #E.VAL
        bra     operr
badnil  ldb     #E.NIL
operr   sty     <IPSAV
* run-time error B in the instruction before IPSAV: its line is found in the
* P-code file
rterr   stb     <ERRNO
        ifdef   BASIC
        ldd     <LIBF           in files.asm or extra.asm: back to the program's page
        deca
        decb
        cmpa    <PAGE
        beq     rterr2
        cmpb    <PAGE
        bne     rterr0
rterr2  lbsr    fback
rterr0  ldx     <TRAPV          ON ERROR
        beq     rterr1
        jmp     ,x
rterr1  equ     *
        endc
        lbsr    closeall        while the stack still holds them
        lds     <STOP
        ifdef   BASIC
        tst     <INMEM          a program in memory: who started us will tell
        beq     rterr3
        ldu     WINS+1          (there may be room only where a window is)
        ldb     #1
        SYS     F$ClrBlk
        lbsr    mapcb
        ldd     <IPSAV
        subd    <WBASE
        std     C.OFF,u
        lda     <ERRNO
        ldb     <PAGE
        std     C.ERR,u
        ldb     #2
        lbra    quit
rterr3  equ     *
        endc
        ldb     <ERRNO
        pshs    b
        ldd     #0
        std     <LFOUND
        ldd     <IPSAV
        subd    <WBASE
        std     <T0
        lbsr    openpc
        lbcs     re9
        pshs    a
        ldx     #WORK           the header again
        ldy     #22
        SYS     I$Read
        lda     ,s
        ldx     WORK+14
        ldu     WORK+16
        SYS     I$Seek
        ldd     #5
        muld    WORK+18
        addw    WORK+16
        adcd    WORK+14
        std     <T1
        stw     <T2
        ldu     WORK+18         the entries left
re1     cmpu    #0
        beq     re8
        lda     ,s
        ldx     #WORK
        ldy     #120            24 of them
        SYS     I$Read
        bcs     re8
        ldb     #24
re2     lda     ,x
        cmpa    <PAGE
        blo     re4
        bhi     re8
        pshs    d
        ldd     1,x
        cmpd    <T0
        puls    d
        bhs     re8
        pshs    d
        ldd     3,x
        std     <LFOUND
        puls    d
re4     leax    5,x
        leau    -1,u
        cmpu    #0
        beq     re8
        decb
        bne     re2
        bra     re1
re8     leax    m_err,pcr
        bsr    errmsg
        ldd     <LFOUND
        lbsr    digits
        clr     NUMEND
        bsr    errmsg
        leax    m_colon,pcr
        bsr    errmsg
        ldx     <T1             the messages, a line each, after the lines
        ldu     <T2
        lda     ,s
        SYS     I$Seek
        ifdef   BASIC
        lda     1,s
        cmpa    #MAXERR
        bls     re10
        clr     1,s             one without a text
        endc
re10    lda     ,s
        ldx     #WORK
        ldy     #100
        SYS     I$ReadLn
        dec     1,s
        bpl     re10
        lda     #2
        SYS     I$WritLn
re9     ldb     #2
        bra    quit
* write X, up to a 0, as an error message
errmsg  pshs    x
        ldy     #0
em1     tst     ,x+
        beq     em2
        leay    1,y
        bra     em1
em2     puls    x
        lda     #2
        SYS     I$WritLn
        rts
        ifdef   BASIC
m_err   fcc     "Error in line "
        else
m_err   fcc     "p7: run-time error at line "
        endc
        fcb     0
m_colon fcc     ": "
        fcb     0
badfile leax    m_bad,pcr
        bsr    errmsg
        ldb     #1
        bra     quit
        ifdef   BASIC
m_bad   fcc     "brun: not a BASIC program"
        else
m_bad   fcc     "prun: not a P-code program"
        endc
        fcb     13,0
badmem  ldb     #$CF            E$MemFul
oserr   equ     *
* end with status B, the files closed and the blocks given back
quit    pshs    b
        lbsr    closeall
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
r_halt  puls    d
        bra     quit
* a signal ends the program: Break and the like
sig     bsr    quit


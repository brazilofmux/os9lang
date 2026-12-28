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
        ifdef   M6809
        tst     <W9
        else
        tstw
        endc
        bmi     mul1
        cmpd    #0
        lbne     ovf
        tfr     w,d
        NEXTE
mul1    cmpd    #-1
        lbne     ovf
        tfr     w,d
        NEXTE
        ifdef   M6809           (this is BASIC's: prun is not made for a 6809)
o_div   bsr     sgdiv
        ldd     <W9
        NEXT
o_mod   bsr     sgdiv
        NEXT
* the word under the return place by D: W9, and D is what is left. -32768 by -1 is an error, as on a PC
sgdiv   puls    x
        std     <T0
        lbeq    badzero
        lda     ,s              the signs: of what is left, of the quotient
        sta     <STMP
        eora    <T0
        sta     <STMP+1
        ldd     <T0
        bpl     sv1
        negd
        std     <T0
sv1     ldd     ,s++
        bpl     sv2
        negd
sv2     std     <W9
        clrd
        divq    <T0
        tst     <STMP+1
        bpl     sv3
        com     <W9
        com     <W9+1
        inc     <W9+1
        bne     sv4
        inc     <W9
        bra     sv4
sv3     tst     <W9
        lbmi    badzero
sv4     tst     <STMP
        bpl     sv5
        negd
sv5     jmp     ,x
        else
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
        lda     <PAGE           in one of brunlib's: back to the program's
        cmpa    LPG
        blo     rterr0
rterr2  lbsr    fback
rterr0  ldx     <TRAPV          ON ERROR
        beq     rterr1
        jmp     ,x              9: out BYU
rterr1  tst     <INMEM          a program in memory: who started us will tell
        beq     rterr3
        tst     PARNT
        bne     rterr2a
        lbsr    closeall
rterr2a lbra    pend
rterr3  lbsr    closeall        while the stack still holds them
        lds     <STOP
        ifdef   M6809
        ldd     <IPSAV          the rest is in funcs.asm's page
        subd    <WBASE
        std     <IPSAV
        ldb     #AUXE
        lbra    auxrt
        else
        ldu     <LIBB           the rest is in strs.asm
        bne     rterr4
        leax    libname,pcr     the program uses none of brunlib: its first part comes now,
        lda     #5              where the program's data was
        SYS     I$Open
        bcs     oserr
        ldx     #LIBTMP
        ldy     #PGSIZE
        SYS     I$Read
        bcs     oserr
        ldu     #LIBTMP
        ldd     ,u
        cmpd    #LIBVER
        bne     badfile
        ldx     <IPSAV
        pshs    x
        ldd     4,u
        lbsr    link
        puls    x
        stx     <IPSAV
rterr4  leax    ,u
        ldd     RLINE,x
        jmp     d,x             9: out ABXYU
        endc
        else
        lbsr    closeall        while the stack still holds them
        lds     <STOP
        include errline.asm
        endc
badfile leax    m_bad,pcr
        ldy     #40
        lda     #2
        SYS     I$WritLn
        ldb     #1
        bra     quit
        ifdef   BASIC
m_bad   fcc     "brun: not a BASIC program"
        else
m_bad   fcc     "prun: not a P-code program"
        endc
        fcb     13
badmem  ldb     #$CF            E$MemFul
oserr   equ     *
        ifdef   BASIC
        cmpb    #2              a signal came while OS-9 did something
        blo     quit
        cmpb    #3
        bhi     quit
        tst     <INMEM
        beq     quit
        tst     PARNT
        beq     quit
        clrd
        std     <TRAPV
        ldb     #BREAK
        lbra    rterr
        endc
* end with status B, the files closed and the blocks given back
quit    pshs    b
        ifdef   BASIC
        stb     <ERRNO          (a picture stays after 0 only)
        endc
        lbsr    closeall
        ifdef   BASIC
        ldx     <FARV           the blocks of large arrays
        beq     qt0
        jsr     FARX,x
qt0     equ     *
        endc
        ifndef  BASIC
        lda     <CHILD          not without us
        beq     qt0
        clrb
        SYS     F$Send
qt0     equ     *
        endc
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
        ifdef   BASIC
sig     tst     <INMEM
        beq     quit
        tst     PARNT
        beq     quit
        tstb
        bmi     sg1
        leax    brk,pcr         all instructions are brk from now on
        tfr     x,d
        ldx     #TAB
sg0     std     ,x++
        cmpx    #TAB+256
        bne     sg0
        rti
sg1     inc     WAKE            basic has something to do for us
        rti
        else
sig     tst     <CATCH          has it asked for them?
        beq     quit
        tstb
        bmi     sg1
        stb     <SIGNO
        bra     sg2
sg1     stb     <CHSIG
* If it came between looking for one and waiting for one: look again. An interrupt can also come
* when F$Wait's SWI2 is done and the system has not masked them yet: we are at its vector then, and
* what SWI2 pushed is under this
sg2     ldd     12,s
        cmpa    #$FE
        blo     sg4
        ldd     26,s
        leax    ru5+2,pcr
        cmpr    x,d
        bne     sg3
        leas    14,s            no F$Wait
        bra     sg5
sg4     leax    ru4,pcr
        cmpr    x,d
        blo     sg3
        leax    ru5,pcr
        cmpr    x,d
        bhi     sg3
sg5     leax    ru4,pcr
        stx     12,s
sg3     rti
        endc

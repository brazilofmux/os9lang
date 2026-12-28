* crunlib: the doubles' arithmetic, functions and decimal numbers, as native code in a page of its own.
* crun reads it when a program needs it (bit 7 of the number of pages in the file's header), and
* maps it into a window as one of the program's pages: so it may be anywhere, and what is here
* comes back by LEND, LERR and LRET. It is memory of the program's own: DIGITS is in it
CC      equ     1
DEC64   equ     1
        include defs.asm
R1      equ     WORK+32         256 bits of a product
R2      equ     WORK+40
        org     0
        ifdef   M6809
* For a 6809 it is three pages, made one at a time, each with the arithmetic that it needs: LIB1 has the instructions, also the
* floats', LIB2 the functions, LIB3 reading and printing. crun reads each when it is first needed (float.asm)
NOD2L   equ     1
begin   fdb     LIBV9
        ifdef   LIB1
        lbra    badzero         (there is none here)
        include dops.inc
FLT9    equ     1
        lbra    l_fadd
        lbra    l_fsub
        lbra    l_fmul
        lbra    l_fdiv
        lbra    l_l2f
        lbra    l_ul2f
        lbra    l_f2l
        lbra    l_f2ul
        else
        lbra    num
        endc
        else
begin   fdb     LIBVER
        lbra    num
        include dops.inc
        endc

        ifdef   M6809
        else
LIB1    equ     1
LIB2    equ     1
LIB3    equ     1
        endc
        ifdef   LIB1
* ---------------------------------------------------------- the instructions
* They find their operands on the stack as they are in memory. (No interrupt may find anything of
* use under S)
d_dadd  leax    dadd,pcr
        bra     dbin
d_dsub  leax    dsub,pcr
        bra     dbin
d_dmul  leax    xmul,pcr
        bra     dbin
d_ddiv  leax    ddiv,pcr
dbin    stx     <KRET
        leax    8,s
        lbsr    dload
        leax    10,s
        lbsr    dload
        jsr     [KRET]
        leax    18,s
        lbsr    dstore
        lbcs    ovf
        leas    8,s
        jmp     [LEND]
d_l2d   puls    d
        pulsw
        leas    -8,s
        lbsr    l2d
dput    leax    10,s
        lbsr    dstore
        jmp     [LEND]
d_ul2d  puls    d
        pulsw
        leas    -8,s
        stq     <XM
        ldd     #EBIAS+31
        std     <XE
        clrd
        clrw
        stq     <XM+4
        std     <XG
dput1   lbsr    enorm
        lbsr    pushx
        bra     dput
d_f2d   puls    d
        pulsw
        leas    -8,s
        stq     <STMP
        orb     #$80            the mantissa to the top
        stb     <XM
        stw     <XM+1
        clr     <XM+3
        ldd     <STMP
        lsld
        tfr     a,b             (of it only the exponent)
        clra
        tstb
        bne     fd1
        aim     #$7F;<XM        0, or one below 1.18E-38
        incb
fd1     addd    #EBIAS-127
        tst     <STMP
        bpl     fd2
        ora     #$80
fd2     std     <XE
        clrd
        clrw
        stq     <XM+4
        std     <XG
        bra     dput1
* to 24 bits, a half to even
d_d2f   leax    ,s
        lbsr    dload
        lbsr    popx
        leas    4,s
        ldd     <XE
        lbeq    fe7
        anda    #$7F
        subd    #EBIAS-127
        bgt     fe1
        negd                    it will have fewer bits
        incd
        lbsr    shrx
        clrd
fe1     std     <T1             the exponent as memory has it
        lda     <XM+3
        cmpa    #$80
        blo     fe3
        bhi     fe2
        ldd     <XM+4
        ord     <XM+6
        ord     <XG
        bne     fe2
        tim     #1;<XM+2
        beq     fe3
fe2     ldd     <XM+1
        addd    #1
        std     <XM+1
        bcc     fe3
        inc     <XM
        bne     fe3
        lda     #$80
        sta     <XM
        ldd     <T1
        incd
        std     <T1
fe3     ldd     <T1
        bne     fe4
        tst     <XM             one that has just become large enough
        bpl     fe4
        incd
fe4     cmpd    #255
        bge     ovf
        tfr     b,a
        ldb     <XM
        andb    #$7F
        lsra
        bcc     fe5
        orb     #$80
fe5     tst     <XE
        bpl     fe6
        ora     #$80
fe6     std     ,s
        ldd     <XM+1
        std     2,s
        jmp     [LEND]
fe7     clrw
        stq     ,s
        jmp     [LEND]
* what is after the point goes. A negative one as an unsigned long is 2^32 more
d_d2ul  clr     <INV
        bra     gl0
d_d2l   lda     #1
        sta     <INV
gl0     leax    ,s
        lbsr    dload
        lbsr    popx
        leas    8,s
        ldd     <XE
        anda    #$7F
        std     <T0
        ldd     #EBIAS+63
        subd    <T0
        cmpd    #32
        blt     ovf
        lbsr    shrx
        ldq     <XM+4
        tst     <XE
        bpl     gl1
        lbsr    negq
gl1     tst     <INV
        beq     gl3
        tsta                    a long has its sign now, or is 0
        bne     gl2
        tst     <XE
        bpl     gl3
        tstd
        bne     ovf
        tstw
        bne     ovf
        bra     gl3
gl2     pshs    a
        eora    <XE
        bmi     ovf
        puls    a
gl3     pshsw
        pshs    d
        jmp     [LEND]

        endc
* too large: an error, or what a function says
ovf     ldx     <LSP
        bne     ov1
        ldb     #E.OVF
        jmp     [LERR]
ov1     lda     WHAT+1,x
        ldx     P1,x            the largest there is
        cmpa    #N.POW
        bne     ov2
        ldd     #$FFEF
        tst     <INV            (x ^ y may be negative)
        bne     ov3
ov2     ldd     #$7FEF
ov3     std     ,x++
        ldd     #-1
        std     ,x++
        std     ,x++
        std     ,x
        ldd     #1
        lbra    fret
badzero ldx     <LSP
        bne     fbad
        ldb     #E.ZERO
        jmp     [LERR]
* there is no such value
fbad    ldx     <LSP
        ldx     2,x
        clrd
        clrw
        stq     ,x
        stq     4,x
        ldd     #2
        lbra    fret

* ---------------------------------------------------------- the routines
* int _num(int what, void *p, void *q, int a, int b)
* 0 to 9: *p becomes a function of itself, 10 to 12 also of *q; 0, or 1: too large, 2: no such value
* 13: *p times 2 to the a. 14: *p becomes a number from 1/2 up, below 1, times 2 to the result
* 15: the digits of *p, not less than 0, are put aside: a of them, or, if b is not 0, those up to a places
*     after the point. The number is 0.DIGITS times 10 to the result
* 16: b of them, from number a on, go to p, as characters. The result is how many there are in all
* 17: the a characters at q, digits and perhaps a point, times 10 to the b become *p
N.POW   equ     10
WHAT    equ     0               the arguments, from LSP
P1      equ     2
P2      equ     4
P3      equ     6
P4      equ     8
        ifndef  LIB1
LIBN    equ     1
        endc
        ifndef  M6809
LIBN    equ     1
        endc
        ifdef   LIBN
num     sts     <LSP
        clrd
        std     <LEFT
        ldb     WHAT+1,s
        ifndef  LIB2
        cmpb    #16             here are only these
        blo     n_digs
        beq     n_copy
        lbra    n_real
        else
        cmpb    #13
        bhs     nu2
        ldx     P1,s
        lbsr    dload
        ldx     <LSP
        ldb     WHAT+1,x
        cmpb    #N.POW
        blo     nu1
        ldx     P2,x
        lbsr    dload
        ldx     <LSP
        ldb     WHAT+1,x
nu1     equ     *
nu2     leax    numtab,pcr
        lda     #3
        mul
        jmp     d,x
numtab  lbra    r_dsqr
        lbra    r_dsin
        lbra    r_dcos
        lbra    r_dtan
        lbra    r_datn
        lbra    r_dexp
        lbra    r_dlog
        lbra    n_floor
        lbra    n_fix
        lbra    n_log10
        lbra    r_dpow
        lbra    n_mod
        lbra    n_atn2
        lbra    n_scale
        lbra    n_split
        ifdef   LIB3
        lbra    n_digs
        lbra    n_copy
        lbra    n_real
        endc
n_floor lbsr    dint
        bra     dend
n_fix   lbsr    dfix
        bra     dend
        endc
        ifdef   LIB2
dnend   ldd     ,s              less than 0
        beq     dend
        eim     #$80;,s
        endc
* the result is on the stack
dend    equ     *
        ifdef   LIB2
        ldd     <LEFT
        bne     n_atn2b
        endc
dend1   ldx     <LSP
        ldx     P1,x
        lbsr    dstore
        lbcs    ovf
fret0   clrd
fret    lds     <LSP
        ldw     #0
        stw     <LSP
        jmp     [LRET]
        ifdef   LIB2
* log 10: that of 2, 10, 100 and so on is right by rounding
n_log10 lbsr    dlog
        leax    d_ln10,pcr
        lbsr    dcon
        lbsr    ddiv
        bra     dend
d_ln10  fdb     EBIAS+1
        fdb     $935D,$8DDD,$AAA8,$AC17
* atan2(y, x), neither of them 0
n_atn2  clrb
        lda     ,s
        anda    #$80
        std     <LEFT           (then the arctangent comes back to this)
        lbsr    ddiv
        lbra    r_datn
n_atn2b leax    d_pi,pcr        x is negative: pi more, or less
        lbsr    dcon
        ldx     <LSP
        ldx     P1,x
        tst     ,x
        bpl     an1
        eim     #$80;,s
an1     lbsr    dadd
        bra     dend1
d_pi    fdb     EBIAS+1
        fdb     $C90F,$DAA2,$2168,$C235
* what is left of x when y was taken away as often as possible: exact
n_mod   ldd     ,s
        lbeq    fbad
        ldd     10,s
        beq     nm9
        lbsr    popxy
        lda     <XE             the sign is x's
        sta     <XS
        ldd     <YE
        anda    #$7F
        std     <YE
        ldd     <XE
        anda    #$7F
        subd    <YE
        blo     nm8             x is the smaller one
        tfr     d,x
nm1     lbsr    cmpxy
        bcs     nm3
nm2     lbsr    subxy
nm3     leax    -1,x
        cmpx    #-1
        beq     nm4
        andcc   #$FE
        lbsr    shlx
        bcs     nm2
        bra     nm1
nm4     ldd     <YE
        std     <XE
        clrd
        std     <XG
        lbsr    enorm
        beq     nm5
nm8     aim     #$80;<XS
        lda     <XE
        anda    #$7F
        ora     <XS
        sta     <XE
nm5     lbsr    pushx
        lbra    dend
nm9     leas    10,s
        lbra    dend
n_scale ldx     P1,s
        lbsr    dload
        ldd     ,s
        lbeq    dend
        ldx     <LSP
        ldw     P3,x
        cmpw    #4500
        ble     ns1
        ldw     #4500
ns1     cmpw    #-4500
        bge     ns2
        ldw     #-4500
ns2     addr    w,d
        std     ,s
        lbra    dend
n_split ldx     P1,s
        lbsr    dload
        ldd     ,s
        lbeq    dend
        anda    #$7F
        subd    #EBIAS-1
        std     <EXPN
        lda     ,s
        anda    #$80
        ora     #(EBIAS-1)/256
        ldb     #(EBIAS-1)&255
        std     ,s
        ldx     <LSP
        ldx     P1,x
        lbsr    dstore
        ldd     <EXPN
        lbra    fret

        endc
        endc
        ifdef   LIB3
DMAX    equ     800
dstart  leax    DIGITS,pcr
        stx     <DB
        clrd
        std     <DN
        std     <DPT
        sta     <STICKY
        rts
n_digs  ldx     P1,s
        lbsr    dload
        lbsr    popx
        lbsr    dstart
        ldd     <XE
        beq     dg8             0 is 0.0E1
        anda    #$7F
        subd    #EBIAS+63
        std     <XE
        lbsr    dfrom
        ldx     <LSP
        ldd     P3,x
        ldw     P4,x
        beq     dg1
        addd    <DPT
dg1     lbsr    dround
        ldd     <DPT
        lbra    fret
dg8     ldd     #1
        lbra    fret
n_copy  leay    DIGITS,pcr
        ldw     P3,s
        ldx     P1,s
        lda     P4+1,s
        beq     nc4
nc1     ldb     #'0
        cmpw    <DN
        bhs     nc2
        addb    w,y
nc2     stb     ,x+
        incw
        deca
        bne     nc1
nc4     ldd     <DN
        lbra    fret
n_real  lbsr    dstart
        clr     <INV            after the point
        ldx     <LSP
        ldd     P3,x
        std     <LEFT
        ldx     P2,x
nr1     ldd     <LEFT
        beq     nr6
        decd
        std     <LEFT
        lda     ,x+
        suba    #'0
        bhs     nr2
        inc     <INV
        bra     nr1
nr2     ldw     <DN
        bne     nr3
        tsta
        bne     nr3
        tst     <INV            a 0 before the first other digit
        beq     nr1
        ldd     <DPT
        decd
        bra     nr5
nr3     cmpw    #DMAX
        blo     nr4
        ora     <STICKY
        sta     <STICKY
        bra     nr4a
nr4     ldy     <DB
        addr    w,y
        sta     ,y
        incw
        stw     <DN
nr4a    tst     <INV
        bne     nr1
        ldd     <DPT
        incd
nr5     std     <DPT
        bra     nr1
nr6     lbsr    dtrim
        ldd     <DN
        beq     nr0
        ldx     <LSP
        ldd     P4,x
        addd    <DPT
        std     <DPT
        cmpd    #400
        lbgt    ovf
        cmpd    #-400
        blt     nr0
        lbsr    dreal
        ldd     <XE
        addd    #EBIAS-1012
        std     <XE
        lbsr    enorm
        ldd     <XG
        beq     nr9
        oim     #1;<XM+7        (any digits below that)
nr9     lbsr    pushx
        lbra    dend
nr0     clrd
        std     <XE
        bra     nr9
        endc
        ifdef   LIB1
        ifndef  LIBN
fret    equ     *               (ovf is never a function's here)
        jmp     [LRET]
        endc
        endc
        include double.asm
        ifdef   LIB2
        include dfuncs.asm
        endc
        ifdef   M6809
        ifdef   LIB1
E.OVF1  equ     1
        include float.asm
        include single.asm
        endc
        endc
        ifdef   LIB3
        include decimal.asm
DIGITS  equ     *               9: run, before this
BUF     equ     DIGITS+DMAX+10  dec4.asm's
        ifgt    BUF-begin+2*BSIZE-PGSIZE
        error   crunlib is too large
        endc
        endc
        end

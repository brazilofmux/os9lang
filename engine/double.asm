* DOUBLE arithmetic for the 6309, shared by BASIC and C.
*
* In memory a DOUBLE is IEEE's, 8 bytes. On the stack it has 10:
*   0  the sign in bit 15, and the exponent + EBIAS; 0 if the number is 0
*   2  the mantissa, 64 bits, bit 63 set
* Rounding is as in single.asm: a result never comes to be just half way between two
* numbers for memory unless it is, so one operation, stored, is right to the last bit.
*
* The subroutines take their operands from the stack and put their result there. D, X, Y
* and W are lost, U stays. ovf and badzero are the includer's.
EBIAS   equ     $3FFF
* ------------------------------------------------------------ the core
* the top number to y and the one under it to x; x to the stack; from it
        ifdef   M6809
popxy   puls    d
        std     <T8
        puls    d,y
        std     <YE
        sty     <YM
        puls    d,y
        std     <YM+2
        sty     <YM+4
        puls    d,y
        std     <YM+6
        sty     <XE
        puls    d,y
        std     <XM
        sty     <XM+2
        puls    d,y
        std     <XM+4
        sty     <XM+6
        ldy     <T8
        jmp     ,y
        else
popxy   puls    y
        ldw     #20
        ldd     #YE
        tfm     s+,d+
        jmp     ,y
        endc
        ifdef   M6809
pushx   puls    y
        ldd     <XM+4
        ldx     <XM+6
        pshs    d,x
        ldd     <XM
        ldx     <XM+2
        pshs    d,x
        ldd     <XE
        pshs    d
        jmp     ,y
        else
pushx   puls    y
        leas    -10,s
        ldd     #XE
        tfr     s,x
        ldw     #10
        tfm     d+,x+
        jmp     ,y
        endc
        ifdef   M6809
popx    puls    y
        puls    d
        std     <XE
        puls    d
        std     <XM
        puls    d
        std     <XM+2
        puls    d
        std     <XM+4
        puls    d
        std     <XM+6
        else
popx    puls    y
        ldd     #XE
        ldw     #10
        tfm     s+,d+
        endc
        clrd
        std     <XG
        jmp     ,y
* the 10 bytes at X to the stack; the top number once more
        ifdef   M6809
dcon    puls    y
        ldd     8,x
        pshs    d
        ldd     6,x
        pshs    d
        ldd     4,x
        pshs    d
        ldd     2,x
        pshs    d
        ldd     ,x
        pshs    d
        leax    10,x
        jmp     ,y
        else
dcon    puls    y
        leas    -10,s
        tfr     s,d
        ldw     #10
        tfm     x+,d+
        jmp     ,y
        endc
ddup    puls    d
        tfr     s,x
        pshs    d
        bra     dcon
dswp    puls    d
        std     <DRET
        bsr     popxy
        ifdef   M6809
        ldx     #YE+10          (y is under x now)
        lda     #2
ds1a    ldb     #5
ds2a    ldy     ,--x
        pshs    y
        decb
        bne     ds2a
        ldx     #XE+10
        deca
        bne     ds1a
        jmp     [DRET]
        else
        leas    -20,s
        tfr     s,x
        ldd     #XE
        ldw     #10
        tfm     d+,x+
        ldd     #YE
        ldw     #10
        tfm     d+,x+
        jmp     [DRET]
        endc

* x to the left till its top bit is set, XE with it; Z and XE 0 if it is 0
enorm   ldd     <XM
        bmi     en9
        bne     en2
        ord     <XM+2
        ord     <XM+4
        ord     <XM+6
        ord     <XG
        beq     en0
en1     ldq     <XM+2           16 bits
        stq     <XM
        ldq     <XM+6
        stq     <XM+4
        clrd
        std     <XG
        ldd     <XE
        subd    #16
        std     <XE
        ldd     <XM
        beq     en1
        bmi     en9
en2     bsr     shlx1
        tst     <XM
        bpl     en2
en9     lda     #1
        rts
en0     std     <XE
        rts
shlx1   ldd     <XE
        decd
        std     <XE
        ldd     <XG
        lsld
        std     <XG
shl4    equ     *               decimal.asm's name for it
shlx    ldd     <XM+6           (with the carry in)
        rold
        std     <XM+6
        ldd     <XM+4
        rold
        std     <XM+4
        ldd     <XM+2
        rold
        std     <XM+2
        ldd     <XM
        rold
        std     <XM
        rts
* x, 80 bits with XG, to the right by D; the last bit stays 1 if a 1 went out
shrx    cmpd    #80
        blo     sx0
        clrd
        clrw
        stq     <XM
        stq     <XM+4
        incb
        std     <XG
        rts
sx0     stb     <CNT
sx1     ldb     <CNT
        subb    #16
        blo     sx3
        stb     <CNT
        ldx     <XG
        ldq     <XM+4
        stq     <XM+6
        ldq     <XM
        stq     <XM+2
        clrd
        std     <XM
        cmpx    #0
        beq     sx1
        oim     #1;<XG+1
        bra     sx1
sx3     tim     #8;<CNT
        beq     sx5
        lda     <XG+1
        ldx     #XM+8
        ldy     #XM+9
        ldw     #9
        tfm     x-,y-
        clr     <XM
        tsta
        beq     sx5
        oim     #1;<XG+1
sx5     aim     #7;<CNT
        beq     sx9
sx6     ldd     <XM
        lsrd
        std     <XM
        ldd     <XM+2
        rord
        std     <XM+2
        ldd     <XM+4
        rord
        std     <XM+4
        ldd     <XM+6
        rord
        std     <XM+6
        ldd     <XG
        rord
        bcc     sx7
        orb     #1
sx7     std     <XG
        dec     <CNT
        bne     sx6
sx9     rts
* x rounded to 64 bits by XG. Its last 11 bits are $400 half way between two DOUBLEs:
* it may not come to be that, nor stay
xround  ldd     <XG
        beq     xr9
        ifdef   CC
        ldx     <LSP
        bne     xr0
        oim     #1;<XM+7        in an instruction: see sround in single.asm
        rts
xr0     tsta
        endc
        bmi     xr3
xr1     ldd     <XM+6
        anda    #7
        cmpd    #$400
        bne     xr9
        inc     <XM+7
        rts
xr3     cmpd    #$8000
        bne     xr4
        tim     #1;<XM+7        half: to even
        beq     xr1
xr4     ldd     <XM+6
        anda    #7
        cmpd    #$3FF
        beq     xr9
        ldd     <XM+6
        addd    #1
        std     <XM+6
        bcc     xr9
        ldq     <XM+2
        addw    #1
        adcd    #0
        stq     <XM+2
        bcc     xr9
        ldd     <XM
        addd    #1
        std     <XM
        bcc     xr9
        lda     #$80
        sta     <XM
        ldd     <XE
        incd
        std     <XE
xr9     rts

dsub    puls    d
        std     <DRET
        ldd     ,s
        beq     da1
        eora    #$80
        std     ,s
        bra     da0
dadd    puls    d
        std     <DRET
        ldd     ,s
        beq     da1
da0     ldd     10,s
        bne     da2
        tfr     s,x             0 + y
        leay    10,s
        ldw     #10
        tfm     x+,y+
da1     leas    10,s
        jmp     [DRET]
da2     lbsr    popxy
        clrd
        std     <XG
        ldd     <XE
        anda    #$7F
        std     <T0
        ldd     <YE
        anda    #$7F
        subd    <T0
        bhs     da4
        pshs    d               y becomes the one with the larger exponent
        ldx     #YE
        ldb     #5
da3     ldw     ,x
        ldy     10,x
        sty     ,x++
        stw     8,x
        decb
        bne     da3
        puls    d
        negd
da4     lbsr    shrx
        lda     <XE
        eora    <YE
        bmi     ds1
        ldd     <YE
        std     <XE
        ldd     <XM+6
        addd    <YM+6
        std     <XM+6
        ldd     <XM+4
        adcd    <YM+4
        std     <XM+4
        ldd     <XM+2
        adcd    <YM+2
        std     <XM+2
        ldd     <XM
        adcd    <YM
        std     <XM
        bcc     dfin
        ldd     <XM             one more bit
        rord
        std     <XM
        ldd     <XM+2
        rord
        std     <XM+2
        ldd     <XM+4
        rord
        std     <XM+4
        ldd     <XM+6
        rord
        std     <XM+6
        ldd     <XG
        rord
        bcc     da5
        orb     #1
da5     std     <XG
        ldd     <XE
        incd
        std     <XE
dfin    lbsr    xround
dfin1   lbsr    pushx
        jmp     [DRET]
ds1     ldd     <YE
        std     <XE
        ldd     #0
        subd    <XG
        std     <XG
        ldd     <YM+6
        sbcd    <XM+6
        std     <XM+6
        ldd     <YM+4
        sbcd    <XM+4
        std     <XM+4
        ldd     <YM+2
        sbcd    <XM+2
        std     <XM+2
        ldd     <YM
        sbcd    <XM
        std     <XM
        bcc     ds2
        lda     <XE             x was larger: turned round. (The exponents were
        eora    #$80            equal and XG is 0)
        sta     <XE
        lbsr    negx
ds2     lbsr    enorm
        beq     dfin1
        bra     dfin
* 80 bits: 0 - x
negx    ldd     #0
        subd    <XG
        std     <XG
        ldd     #0
        sbcd    <XM+6
        std     <XM+6
        ldd     #0
        sbcd    <XM+4
        std     <XM+4
        ldd     #0
        sbcd    <XM+2
        std     <XM+2
        ldd     #0
        sbcd    <XM
        std     <XM
        rts

dzero   clrd                    the result is 0
        std     10,s
        leas    10,s
        jmp     [DRET]
xmul    puls    d
        std     <DRET
        ldd     ,s
        beq     dzero
        ldd     10,s
        beq     dzero
        lbsr    popxy
        lda     <XE
        eora    <YE
        anda    #$80
        sta     <XS
        ldd     <XE
        anda    #$7F
        tfr     d,w
        ldd     <YE
        anda    #$7F
        addr    w,d
        cmpd    #EBIAS+$100     far too small is 0
        blo     mm0
        cmpd    #$BE00
        lbhs    ovf
        subd    #EBIAS-1
        ora     <XS
        std     <XE
        bsr     mul64
        ldq     <PR
        stq     <XM
        ldq     <PR+4
        stq     <XM+4
        ldd     <PR+8
        std     <XG
        ldd     <PR+10
        ord     <PR+12
        ord     <PR+14
        beq     mm1
        oim     #1;<XG+1
mm1     tst     <XM
        lbmi    dfin
        lbsr    shlx1
        lbra    dfin
mm0     leas    -20,s
        bra     dzero
* PR = XM * YM, whole numbers of 64 bits; mulh: only the upper half, a few of its last
* units too small
mulh    lda     #1
        bra     mu0
mul64   clra
mu0     sta     <ANY
        clrd
        clrw
        stq     <PR
        stq     <PR+4
        stq     <PR+8
        stq     <PR+12
        pshs    u
        ldu     #YM+8
        ldy     #PR+16
        lda     #4
        sta     <CNT
mu1     ldd     ,--u
        std     <MW
        beq     mu5
        clrd
        std     <CY
        ldx     #XM+8
        lda     <ANY
        beq     mu2
        tfr     u,d             what is below that half is left out
        subd    #YM
        subr    d,x
        ldy     #PR+10
mu2     ldd     ,--x
        std     <AW
        muld    <MW             it takes both as signed
        tst     <AW
        bpl     mu3
        addd    <MW
mu3     tst     <MW
        bpl     mu4
        addd    <AW
mu4     addw    ,--y
        adcd    #0
        addw    <CY
        adcd    #0
        stw     ,y
        std     <CY
        cmpx    #XM
        bne     mu2
        std     ,--y
        leay    8,y
        bra     mu6
mu5     leay    -2,y
mu6     dec     <CNT
        bne     mu1
        puls    u,pc

ddiv    puls    d
        std     <DRET
        ldd     ,s
        bne     dv0
        ldd     10,s            0 / 0 is an overflow, as in QBasic
        lbeq    ovf
        lbra    badzero
dv0     ldd     10,s
        lbeq    dzero
        lbsr    popxy
        lda     <XE
        eora    <YE
        anda    #$80
        sta     <XS
        ldd     <YE
        anda    #$7F
        addd    #$100
        tfr     d,w
        ldd     <XE
        anda    #$7F
        addd    #EBIAS+$100
        subr    w,d
        lblo    mm0
        cmpd    #$100
        lblo    mm0
        cmpd    #$7E00
        lbhs    ovf
        ora     <XS
        std     <XE
        lbsr    cmpxy           from y up the first bit is 1
        lda     #0
        bcs     dv1
        lbsr    subxy
        lda     #$80
dv1     clrb
        std     <PR
        ldd     <YM
        lsrd
        std     <T0
        ldx     #PR             then 15 bits at a time, 5 times
dv2     ldq     <XM             x is below y: what is left, by y's top, may be a little
        lsrd                    too much
        rorw
        lsrd
        rorw
        divq    <T0
        ifndef  M6809
        bvs     dv3
        endc
        tstw
        bpl     dv4
dv3     ldw     #32767
dv4     stw     <MW
        ldd     <XM             x * 2^15
        lsrd
        std     <XM
        ldd     <XM+2
        rord
        std     <XM+2
        ldd     <XM+4
        rord
        std     <XM+4
        ldd     <XM+6
        rord
        std     <XM+6
        clrd
        rord
        std     <XG
        clrd
        std     <CY
        ldy     #YM+8           less that times y
        pshs    u
        ldu     #XG+2
dv5     ldd     ,--y
        std     <AW
        muld    <MW
        tst     <AW
        bpl     dv6
        addd    <MW
dv6     addw    <CY
        adcd    #0
        std     <CY
        ldd     ,--u
        subr    w,d
        std     ,u
        ldd     <CY
        adcd    #0
        std     <CY
        cmpy    #YM
        bne     dv5
        ldd     <XM
        subd    <CY
        std     <XM
        puls    u
        bcc     dv8
dv7     ldd     <MW             too much: y again
        decd
        std     <MW
        ldd     <XG
        addd    <YM+6
        std     <XG
        ldd     <XM+6
        adcd    <YM+4
        std     <XM+6
        ldd     <XM+4
        adcd    <YM+2
        std     <XM+4
        ldd     <XM+2
        adcd    <YM
        std     <XM+2
        ldd     <XM
        adcd    #0
        std     <XM
        bcc     dv7
dv8     ldq     <XM+2
        stq     <XM
        ldq     <XM+6
        stq     <XM+4
        ldd     <MW
        cmpx    #PR
        bne     dv9
        ora     <PR             the first digit, with the first bit
dv9     std     ,x++
        cmpx    #PR+10
        lbne    dv2
        ldq     <XM             is there more?
        ord     <XM+4
        ord     <XM+6
        orr     w,d
        std     <T0
        lda     #1              the digits have a bit 15 that is not theirs
        sta     <CNT
dv10    lda     <CNT
        ldy     #PR+10
        andcc   #$FE
dv11    ldw     ,--y
        rolw
        stw     ,y
        deca
        bne     dv11
        inc     <CNT
        lda     <CNT
        cmpa    #5
        bne     dv10
        ldq     <PR
        stq     <XM
        ldq     <PR+4
        stq     <XM+4
        ldd     <PR+8
        ldw     <T0
        beq     dv12
        orb     #1
dv12    std     <XG
        tst     <XM
        lbmi    dfin
        lbsr    shlx1
        lbra    dfin
* C if x's 64 bits are below y's; X, Y stay
cmpxy   ldd     <XM
        cmpd    <YM
        bne     cx9
        ldd     <XM+2
        cmpd    <YM+2
        bne     cx9
        ldd     <XM+4
        cmpd    <YM+4
        bne     cx9
        ldd     <XM+6
        cmpd    <YM+6
cx9     rts
subxy   ldd     <XM+6
        subd    <YM+6
        std     <XM+6
        ldd     <XM+4
        sbcd    <YM+4
        std     <XM+4
        ldd     <XM+2
        sbcd    <YM+2
        std     <XM+2
        ldd     <XM
        sbcd    <YM
        std     <XM
        rts

* D is -1, 0 or 1 as the lower of two is below, equal or above; both popped
dcmp    puls    y
        lda     10,s
        eora    ,s
        bmi     dc3
        ldd     10,s
        cmpd    ,s
        bne     dc1
        tstd
        beq     dc0
        leax    2,s
        ldb     #4
dc4     ldw     10,x
        cmpw    ,x++
        bne     dc1
        decb
        bne     dc4
dc0     clrd
        bra     dc9
dc1     blo     dc2
        tst     ,s
        bmi     dcless
        bra     dcmore
dc2     tst     ,s
        bmi     dcmore
dcless  ldd     #-1
        bra     dc9
dc3     tst     10,s
        bmi     dcless
dcmore  ldd     #1
dc9     leas    20,s
        jmp     ,y

* the DOUBLE at X to the stack
dload   puls    d
        std     <DRET
        ldq     1,x
        stq     <XM
        ldd     5,x
        std     <XM+4
        lda     7,x
        clrb
        std     <XM+6
        clrd
        std     <XG
        ldd     ,x
        anda    #$7F
        lsrd
        lsrd
        lsrd
        lsrd
        pshs    b
        ldb     <XM
        andb    #15
        tst     ,s+
        bne     lo1
        tsta
        bne     lo1
        stb     <XM             0, or a subnormal one
        ldd     #EBIAS-1022
        bra     lo2
lo1     orb     #16
        stb     <XM
        ldd     ,x
        anda    #$7F
        lsrd
        lsrd
        lsrd
        lsrd
        addd    #EBIAS-1023
lo2     tst     ,x
        bpl     lo3
        ora     #$80
lo3     std     <XE
        ldb     #3
lo4     pshs    b
        andcc   #$FE
        lbsr    shlx
        puls    b
        decb
        bne     lo4
        tst     <XM
        lbmi    dfin1
        lbsr    enorm
        lbra    dfin1
* the stack's to the DOUBLE at X, rounded; C if it is too large
dstore  puls    d
        std     <DRET
        stx     <TPTR
        lbsr    popx
        ldd     <XE
        lbeq    so0
        anda    #$7F
        subd    #EBIAS-1023
        std     <T1             its exponent there
        bgt     so2
        cmpd    #-60            subnormal
        lblt    so0
        negd
        incd
        lbsr    shrx
        ldd     <XG
        beq     so1
        oim     #1;<XM+7
so1     clrd
        incd
        std     <T1
so2     ldd     <XM+6           its last 11 bits
        anda    #7
        cmpd    #$400
        blo     so5
        bhi     so3
        tim     #8;<XM+6        half: to even
        beq     so5
so3     ldd     <XM+6
        addd    #$800
        std     <XM+6
        bcc     so5
        ldq     <XM+2
        addw    #1
        adcd    #0
        stq     <XM+2
        bcc     so5
        ldd     <XM
        addd    #1
        std     <XM
        bcc     so5
        lda     #$80
        sta     <XM
        ldd     <T1
        incd
        std     <T1
so5     ldb     #3              right by 11
        stb     <CNT
so6     ldd     <XM
        lsrd
        std     <XM
        ldd     <XM+2
        rord
        std     <XM+2
        ldd     <XM+4
        rord
        std     <XM+4
        ldd     <XM+6
        rord
        std     <XM+6
        dec     <CNT
        bne     so6
        ldy     <TPTR
        ldq     <XM+3
        stq     4,y
        ldw     <XM+1
        stw     2,y
        clra
        ldb     <XM             the leading 1, if there is one, adds 1 to the exponent
        tfr     d,w
        ldd     <T1
        decd
        cmpd    #$7FF
        bge     so9
        lsld
        lsld
        lsld
        lsld
        addr    w,d
        cmpd    #$7FF0
        bhs     so9
        tst     <XE
        bpl     so7
        ora     #$80
so7     std     ,y
        andcc   #$FE
        jmp     [DRET]
so0     ldy     <TPTR
        clrd
        clrw
        stq     ,y
        stq     4,y
        jmp     [DRET]          (C is clear)
so9     orcc    #1
        jmp     [DRET]

* the LONG in Q to the stack as a DOUBLE; and back in Q, rounded, a half to even
l2d     puls    x
        stx     <ERET
        ldx     #EBIAS+31
        tsta
        bpl     ld1
        ldx     #EBIAS+31+$8000
        bsr     negq
ld1     stq     <XM
        stx     <XE
        clrd
        clrw
        stq     <XM+4
        std     <XG
        lbsr    enorm
        lbsr    pushx
        jmp     [ERET]
negq    comd
        comw
        addw    #1
        adcd    #0
        rts
        ifndef  NOD2L
d2l     puls    d
        std     <ERET
        lbsr    popx
        ldd     <XE
        anda    #$7F
        std     <T0
        ldd     #EBIAS+63
        subd    <T0
        cmpd    #32
        lblt    ovf
        lbsr    shrx
        ldd     <XG
        cmpd    #$8000
        blo     dn2
        bhi     dn1
        tim     #1;<XM+7
        beq     dn2
dn1     ldq     <XM+4
        addw    #1
        adcd    #0
        lbcs    ovf
        bra     dn3
dn2     ldq     <XM+4
dn3     tst     <XE
        bmi     dn4
        tsta
        lbmi    ovf
        jmp     [ERET]
dn4     bsr     negq
        beq     dn5
        tsta
        lbpl    ovf
dn5     jmp     [ERET]
        endc
        ifdef   BASIC
* a SINGLE as a DOUBLE, and back
s2d     puls    d
        std     <DRET
        clrd
        clrw
        stq     <XM+4
        std     <XG
        ldd     ,s
        beq     sd1
        addd    #EBIAS-SBIAS
sd1     std     <XE
        ldq     2,s
        stq     <XM
        leas    6,s
        lbra    dfin1
d2s     puls    d
        std     <ERET
        lbsr    popx
        ldd     <XE
        beq     sd0
        anda    #$7F
        cmpd    #EBIAS-7000
        blo     sd0
        cmpd    #EBIAS+7000
        lbhs    ovf
        ldd     <XE
        subd    #EBIAS-SBIAS
        std     <SEXP
        lda     <XM+4
        sta     <SLOW
        lda     <XM+5
        ora     <XM+6
        ora     <XM+7
        sta     <SLOST
        ldq     <XM
        lbsr    sround
        pshsw
        pshs    d
        ldd     <SEXP
        pshs    d
        jmp     [ERET]
sd0     clrd
        clrw
        pshsw
        pshs    d
        pshs    d
        jmp     [ERET]
        endc

* the whole part: XE, XM; XG is not 0 if there was more
whole   ldd     <XE
        anda    #$7F
        std     <T0
        ldd     #EBIAS+63
        subd    <T0
        ble     wh9             it is whole
        lbsr    shrx
        lda     <XE
        anda    #$80
        ora     #(EBIAS+63)/256
        ldb     #(EBIAS+63)&255
        std     <XE
wh9     rts
dfix    puls    d
        std     <ERET
        lbsr    popx
        bsr     whole
di1     clrd
        std     <XG
        lbsr    enorm
        lbsr    pushx
        jmp     [ERET]
dint    puls    d
        std     <ERET
        lbsr    popx
        bsr     whole
        ldd     <XG
        beq     di1
        tst     <XE
        bpl     di1
        ldq     <XM+4
        addw    #1
        adcd    #0
        stq     <XM+4
        bcc     di1
        ldq     <XM
        addw    #1
        adcd    #0
        stq     <XM
        bra     di1

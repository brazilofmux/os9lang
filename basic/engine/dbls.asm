* LONG and DOUBLE: native code that pasm.py puts in a page of the program's, like
* funcs.asm and strs.asm, if the program uses them.
*
* A LONG is two words, the high one first, on the stack too. A DOUBLE is IEEE's in
* memory, 8 bytes. On the stack it has 10, so that it is unpacked only once, and what is
* worked out with it keeps 64 bits, as QBasic's 8087 did:
*   0  the sign in bit 15, and the exponent + EBIAS; 0 if the number is 0
*   2  the mantissa, 64 bits, bit 63 set
* Rounding is as in single.asm: a result never comes to be just half way between two
* numbers for memory unless it is, so one operation, stored, is right to the last bit.
*
* The subroutines, not those with r_, take their operands from the stack and put their
* result there. D, X, Y and W are lost, U stays.
BASIC   equ     1
        include defs.asm
        include bdefs.asm
SBIAS   equ     $207F           as in single.asm
EBIAS   equ     $3FFF
OUTS    equ     WORK+100        as in fops.asm
FBUF    equ     WORK            a DOUBLE as memory has it
R1      equ     WORK+32         256 bits of a product
R2      equ     WORK+40
        org     0
        include links.asm
* the routines, as in pcode.txt after %rr dbls
        fdb     r_i2l
        fdb     r_i2lu
        fdb     r_l2i
        fdb     r_l2f
        fdb     r_f2l
        fdb     r_l2d
        fdb     r_d2l
        fdb     r_i2d
        fdb     r_d2i
        fdb     r_f2d
        fdb     r_d2f
        fdb     r_sav4
        fdb     r_rst4
        fdb     r_sav10
        fdb     r_rst10
        fdb     r_lswp
        fdb     r_dswp
        fdb     r_ldl
        fdb     r_stl
        fdb     r_ldd
        fdb     r_std
        fdb     r_stdt
        fdb     r_ladd
        fdb     r_lsub
        fdb     r_lmul
        fdb     r_ldiv
        fdb     r_lmod
        fdb     r_lneg
        fdb     r_labs
        fdb     r_lsgn
        fdb     r_lcmp
        fdb     r_lpast
        fdb     r_land
        fdb     r_lor
        fdb     r_lxor
        fdb     r_leqv
        fdb     r_limp
        fdb     r_lnot
        fdb     r_dadd
        fdb     r_dsub
        fdb     r_dmul
        fdb     r_ddiv
        fdb     r_dneg
        fdb     r_dabs
        fdb     r_dsgn
        fdb     r_dcmp
        fdb     r_dpast
        fdb     r_dnxt
        fdb     r_dint
        fdb     r_dfix
        fdb     r_dsqr
        fdb     r_dsin
        fdb     r_dcos
        fdb     r_dtan
        fdb     r_datn
        fdb     r_dexp
        fdb     r_dlog
        fdb     r_dpow
        fdb     r_prl
        fdb     r_prd
        fdb     r_strl
        fdb     r_strd
        fdb     r_hexl
        fdb     r_octl
        fdb     r_dval
        fdb     r_dnum

ovf     ldb     #E.OVF
        lbra    rterr
badzero ldb     #E.ZERO
        lbra    rterr
fbad    ldb     #E.VAL
        lbra    rterr

* ------------------------------------------------------------ the core
* the top number to y and the one under it to x; x to the stack; from it
popxy   puls    y
        ldw     #20
        ldd     #YE
        tfm     s+,d+
        jmp     ,y
pushx   puls    y
        leas    -10,s
        ldd     #XE
        tfr     s,x
        ldw     #10
        tfm     d+,x+
        jmp     ,y
popx    puls    y
        ldd     #XE
        ldw     #10
        tfm     s+,d+
        clrd
        std     <XG
        jmp     ,y
* the 10 bytes at X to the stack; the top number once more
dcon    puls    y
        leas    -10,s
        tfr     s,d
        ldw     #10
        tfm     x+,d+
        jmp     ,y
ddup    puls    d
        tfr     s,x
        pshs    d
        bra     dcon
dswp    puls    d
        std     <DRET
        bsr     popxy
        leas    -20,s
        tfr     s,x
        ldd     #XE
        ldw     #10
        tfm     d+,x+
        ldd     #YE
        ldw     #10
        tfm     d+,x+
        jmp     [DRET]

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
        bvs     dv3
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

* ----------------------------------------------------- the instructions
r_i2l   puls    d
        tfr     d,w
        sexw
putl    pshsw
rtend1  pshs    d
        lbra    rtend
r_i2lu  ldq     ,s              the one under a LONG
        leas    -2,s
        stq     ,s
        ldw     #0
        tst     6,s
        bpl     iu1
        decw
iu1     stw     4,s
        lbra    rtend
popl    puls    x
        puls    d
        pulsw
        jmp     ,x
r_l2i   bsr     popl
        bsr     q2i
        pshs    d
        lbra    rtend
q2i     tsta
        bmi     qi1
        tstd
        lbne    ovf
        tstw
        lbmi    ovf
        bra     qi2
qi1     cmpd    #-1
        lbne    ovf
        tstw
        lbpl    ovf
qi2     tfr     w,d
        rts
r_l2f   bsr     popl
        lbsr    l2d
        bra     d2f1
r_f2l   lbsr    s2d
r_d2l   lbsr    d2l
        bra     putl
r_l2d   bsr     popl
        bra     l2d1
r_i2d   puls    d
        tfr     d,w
        sexw
l2d1    lbsr    l2d
        lbra    rtend
r_d2i   lbsr    d2l
        bsr     q2i
        pshs    d
        lbra    rtend
r_f2d   lbsr    s2d
        lbra    rtend
r_d2f   equ     *
d2f1    lbsr    d2s
        lbra    rtend
* an operand put aside while the one under it is converted, and back
r_sav4  bsr     popl
        stq     <YSAV
        lbra    rtend
r_rst4  ldq     <YSAV
        lbra    putl
r_sav10 ldw     #10
        ldd     #YSAV
        tfm     s+,d+
        lbra    rtend
r_rst10 ldx     #YSAV
        lbsr    dcon
        lbra    rtend
r_lswp  lbsr    popl
        stq     <YSAV
        lbsr    popl
        stq     <YSAV+4
        ldq     <YSAV
        pshsw
        pshs    d
        ldq     <YSAV+4
        lbra    putl
r_dswp  lbsr    dswp
        lbra    rtend
* ldl(address), stl(address, value); ldd, std the same; stdt(value, address)
r_ldl   ldq     [,s++]
        lbra    putl
r_stl   lbsr    popl
        stq     [,s++]
        lbra    rtend
r_ldd   puls    x
        lbsr    dload
        lbra    rtend
r_std   ldx     10,s
        lbsr    dstore
        lbcs    ovf
        leas    2,s
        lbra    rtend
r_stdt  puls    x
        lbsr    dstore
        lbcs    ovf
        lbra    rtend

r_ladd  ldw     6,s
        ldd     4,s
        addw    2,s
        adcd    ,s
        lbvs    ovf
        bra     putl4
r_lsub  ldw     6,s
        ldd     4,s
        subw    2,s
        sbcd    ,s
        lbvs    ovf
putl4   leas    4,s
putl0   stq     ,s
        lbra    rtend
* signs away: XS that of the product, ANY that of x; Q has y
signs   lda     6,s
        sta     <ANY
        eora    2,s
        sta     <XS
        ldq     6,s
        tsta
        bpl     si1
        lbsr    negq
si1     stq     <XM
        ldq     2,s
        tsta
        bpl     si2
        lbsr    negq
si2     stq     <YM
        rts
r_lmul  bsr     signs
        ldd     <XM             one of them must be below 2^16
        beq     lm1
        ldd     <YM
        lbne    ovf
        ldd     <YM+2
        std     <MW
        ldd     <XM
        bsr     umul
        tstd
        lbne    ovf
        stw     <PR
        ldd     <XM+2
        bra     lm2
lm1     ldd     <XM+2
        std     <MW
        ldd     <YM
        bsr     umul
        tstd
        lbne    ovf
        stw     <PR
        ldd     <YM+2
lm2     bsr     umul
        addd    <PR
        lbcs    ovf
* Q, no sign, with that of A
lsign   leas    4,s
lsigna  tst     <XS
        bmi     ls1
        tsta
        lbmi    ovf
        bra     putl0
ls1     lbsr    negq
        beq     putl0
        tsta
        lbpl    ovf
        bra     putl0
* Q = D * MW, no signs
umul    std     <AW
        muld    <MW
        tst     <AW
        bpl     um1
        addd    <MW
um1     tst     <MW
        bpl     um2
        addd    <AW
um2     rts
* XM divided by YM: the quotient in XM, what is left in PR
divl    clrd
        clrw
        stq     <PR
        ldd     <YM
        bne     dq2
        ldd     <YM+2
        lbeq    badzero
        bmi     dq2
        std     <MW             below 32768: a byte at a time
        ldx     #XM
        clrd
dq1     tfr     b,e
        ldf     ,x
        tfr     a,b
        clra
        divq    <MW
        stf     ,x+
        cmpx    #XM+4
        bne     dq1
        std     <PR+2
        rts
dq2     lda     #32
        sta     <CNT
dq3     ldq     <XM
        addr    w,w
        rold
        stq     <XM
        ldq     <PR
        rolw
        rold
        stq     <PR
        subw    <YM+2
        sbcd    <YM
        bcs     dq4
        stq     <PR
        oim     #1;<XM+3
dq4     dec     <CNT
        bne     dq3
        rts
r_ldiv  lbsr    signs
        bsr     divl
        ldq     <XM
        lbra    lsign
r_lmod  lbsr    signs
        bsr     divl
        lda     <ANY
        sta     <XS
        ldq     <PR
        lbra    lsign
r_labs  lda     ,s
        lbpl    rtend
r_lneg  ldq     ,s
        lbsr    negq
        beq     ln1
        cmpd    #$8000
        bne     ln1
        tstw
        lbeq    ovf
ln1     lbra    putl0
r_lsgn  ldd     ,s
        bmi     lgneg
        ord     2,s
        beq     lg1
        ldd     #1
        bra     lg1
lgneg   ldd     #-1
lg1     leas    2,s
        std     ,s
        lbra    rtend
* D: -1, 0, 1 for the LONGs at 2,S and 6,S
lcmp    ldd     6,s
        cmpd    2,s
        bne     lc1
        ldd     8,s
        cmpd    4,s
        beq     lc0
        blo     lc2
        bra     lc3
lc0     clrd
        rts
lc1     blt     lc2
lc3     ldd     #1
        rts
lc2     ldd     #-1
        rts
r_lcmp  bsr     lcmp
        leas    6,s
        std     ,s
        lbra    rtend
* lpast(x, limit, step): is x past it, by the step's sign?
r_lpast lda     ,s
        sta     <ANY
        leas    4,s
        bsr     lcmp
        leas    6,s
past    tst     <ANY
        bpl     lp1
        negd
lp1     tstd
        bgt     lp2
        clrd
        bra     lp3
lp2     ldd     #TRUE
lp3     std     ,s
        lbra    rtend
r_dpast lda     ,s
        sta     <ANY
        leas    10,s
        lbsr    dcmp
        leas    -2,s
        bra     past
* dnxt(variable, limit, step), their addresses: NEXT. The sum is compared before it is
* rounded, as QBasic did it; is it past the limit?
r_dnxt  ldx     ,s
        lda     ,x
        sta     <ANY
        lbsr    dload
        ldx     14,s
        lbsr    dload
        lbsr    dadd
        lbsr    ddup
        ldx     24,s
        lbsr    dstore
        lbcs    ovf
        ldx     12,s
        lbsr    dload
        lbsr    dcmp
        leas    4,s
        bra     past
r_land  ldd     ,s
        andd    4,s
        std     4,s
        ldd     2,s
        andd    6,s
lbits   std     6,s
        leas    4,s
        lbra    rtend
r_limp  com     4,s
        com     5,s
        com     6,s
        com     7,s
r_lor   ldd     ,s
        ord     4,s
        std     4,s
        ldd     2,s
        ord     6,s
        bra     lbits
r_leqv  com     ,s
        com     1,s
        com     2,s
        com     3,s
r_lxor  ldd     ,s
        eord    4,s
        std     4,s
        ldd     2,s
        eord    6,s
        bra     lbits
r_lnot  com     ,s
        com     1,s
        com     2,s
        com     3,s
        lbra    rtend

r_dadd  lbsr    dadd
        bra     dend
r_dsub  lbsr    dsub
        bra     dend
r_dmul  lbsr    xmul
        bra     dend
r_ddiv  lbsr    ddiv
        bra     dend
dnend   ldd     ,s              less than 0
        beq     dend
        eim     #$80;,s
* a result, to be on the stack as it would be in memory: so every operation is IEEE's
dend    ldd     ,s
        beq     de9
        anda    #$7F
        cmpd    #EBIAS+1023
        bhs     de5
        cmpd    #EBIAS-1022
        blo     de5
        ldd     8,s
        anda    #7
        cmpd    #$400
        blo     de2
        bhi     de1
        tim     #8;8,s          half: to even
        beq     de2
de1     ldd     8,s
        addd    #$800
        std     8,s
        bcc     de2
        ldq     4,s
        addw    #1
        adcd    #0
        stq     4,s
        bcc     de2
        ldd     2,s
        addd    #1
        std     2,s
        bcc     de2
        lda     #$80
        sta     2,s
        ldd     ,s
        incd
        std     ,s
de2     ldd     8,s
        andd    #$F800
        std     8,s
de9     lbra    rtend
de5     ldx     #FBUF           the largest and the smallest
        lbsr    dstore
        lbcs    ovf
        ldx     #FBUF
        lbsr    dload
        lbra    rtend
r_dneg  ldd     ,s
        lbeq    rtend
        eora    #$80
        sta     ,s
        lbra    rtend
r_dabs  aim     #$7F;,s
        lbra    rtend
r_dsgn  ldd     ,s
        beq     dg2
        bmi     dg1
        ldd     #1
        bra     dg2
dg1     ldd     #-1
dg2     leas    8,s
        std     ,s
        lbra    rtend
r_dcmp  lbsr    dcmp
        pshs    d
        lbra    rtend
r_dint  lbsr    dint
        lbra    rtend
r_dfix  lbsr    dfix
        lbra    rtend

        include dfuncs.asm
        include dtext.asm
        end

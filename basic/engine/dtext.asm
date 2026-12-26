* LONGs and DOUBLEs as text, and text as a DOUBLE

r_prl   bsr     fmtl
        bra     pr1
r_prd   lbsr    fmtd
pr1     lbsr    putstr
        lbra    rtend
r_strl  bsr     fmtl
        bra     st1
r_strd  lbsr    fmtd
st1     ldd     <WLEN           less the blank at its end
        decd
* the D characters at X are the result
st2     pshs    x
        lbsr    snew
        puls    y
        ldw     <SLEN
        tfm     y+,x+
        lbsr    sresult
        lbra    rtres
r_hexl  lda     #4
        bra     hx0
r_octl  lda     #3
hx0     sta     <CNT
        ldx     #OUTS+20
        lda     #15
        ldb     <CNT
        cmpb    #4
        beq     hx1
        lda     #7
hx1     sta     <T0
hx2     lda     3,s
        anda    <T0
        adda    #'0
        cmpa    #'9
        bls     hx3
        adda    #7
hx3     sta     ,-x
        ldb     <CNT
hx4     lsr     ,s
        ror     1,s
        ror     2,s
        ror     3,s
        decb
        bne     hx4
        ldd     ,s
        ord     2,s
        bne     hx2
        leas    4,s
        ldd     #OUTS+20
        subr    x,d
        bra     st2

* the LONG on the stack as text: WLEN characters at X
fmtl    puls    y
        puls    d
        pulsw
        sta     <NEG
        bpl     fl1
        lbsr    negq
fl1     stq     <PR
        ldx     #OUTS+24
        lda     #32
        sta     ,x
fl2     clrd
        ldw     <PR
        divq    #10
        stw     <PR
        tfr     b,e
        ldf     <PR+2
        clrd
        divq    #10
        stf     <PR+2
        tfr     b,e
        ldf     <PR+3
        clrd
        divq    #10
        stf     <PR+3
        addb    #'0
        stb     ,-x
        ldd     <PR
        ord     <PR+2
        bne     fl2
        lda     #32
        tst     <NEG
        bpl     fl3
        lda     #'-
fl3     sta     ,-x
        ldd     #OUTS+25
        subr    x,d
        std     <WLEN
        jmp     ,y
* the DOUBLE, to 16 digits
fmtd    puls    d
        std     <KRET
        ldd     ,s
        bne     fd1
        leas    10,s
        lbsr    fmti
        jmp     [KRET]
fd1     sta     <NEG
        ldx     #FBUF           as it would be stored
        lbsr    dstore
        lbcs    ovf
        ldx     #FBUF
        lbsr    dload
        lbsr    popx
        lbsr    dstart
        ldd     <XE
        beq     fd1a            (too small for that)
        anda    #$7F
        subd    #EBIAS+63
        std     <XE
        lbsr    dfrom
        ldd     #16
        lbsr    dround
        bra     fd1b
fd1a    leas    -2,s
        clrd
        lbsr    fmti
        leas    2,s
        jmp     [KRET]
fd1b    ldy     #OUTS
        ldx     <DB
        lda     #32
        tst     <NEG
        bpl     fd2
        lda     #'-
fd2     sta     ,y+
        ldd     <DPT
        cmpd    #16
        bgt     fe1
        ldd     <DN
        subd    <DPT
        cmpd    #16
        bgt     fe1
        ldw     <DPT
        bgt     fd5
        lda     #'.
        sta     ,y+
fd3     tstw                    zeros, then the digits
        beq     fd4
        lda     #'0
        sta     ,y+
        incw
        bra     fd3
fd4     bsr     dig
        bne     fd4
        bra     fd9
fd5     ldd     <DN             (W: digits before the point)
        beq     fd6
        bsr     dig
        bra     fd7
fd6     lda     #'0
        sta     ,y+
fd7     decw
        bne     fd5
        ldd     <DN
        beq     fd9
        lda     #'.
        sta     ,y+
        bra     fd4
* the next digit; Z if it was the last
dig     lda     ,x+
        adda    #'0
        sta     ,y+
        pshsw
        ldw     <DN
        decw
        stw     <DN
        pulsw
        ldd     <DN
        rts
* 1.234D+30
fe1     bsr     dig
        beq     fe3
        lda     #'.
        sta     ,y+
fe2     bsr     dig
        bne     fe2
fe3     lda     #'D
        sta     ,y+
        lda     #'+
        ldw     <DPT
        decw
        bpl     fe4
        lda     #'-
        comw
        incw
fe4     sta     ,y+
        cmpw    #100
        blo     fe5
        clrd
        divq    #100
        tfr     d,x
        tfr     w,d
        addb    #'0
        stb     ,y+
        tfr     x,w
fe5     clrd
        divq    #10
        addb    #'0
        stb     1,y
        tfr     f,a
        adda    #'0
        sta     ,y++
fd9     lda     #32
        sta     ,y+
        tfr     y,d
        ldx     #OUTS
        subr    x,d
        std     <WLEN
        jmp     [KRET]

* room for the digits, above the strings
DMAX    equ     800
dstart  bsr     dsr
        bcc     dst1
        lbsr    sgc
        bsr     dsr
        bcc     dst1
        ldb     #14
        lbra    rterr
dst1    ldd     <SPTR
        addd    #2
        std     <DB
        clrd
        std     <DN
        std     <DPT
        sta     <STICKY
        rts
dsr     ldd     <SPTR
        addd    #DMAX+10
        bcs     dsr9
        cmpd    <ARRB
        bhi     dsr8
        andcc   #$FE
        rts
dsr8    orcc    #1
dsr9    rts
        include decimal.asm

* dnum(address, length): READ's or INPUT's characters as a DOUBLE
r_dnum  lbsr    dstart
        pulsw
        puls    x
        tstw
        beq     dn00
        bsr     dtext
        bcs     dnbad
dnpush  lbsr    pushx
        lbra    dend
dnpush1 lbsr    pushx
        lbra    rtend
dn00    clrd
        std     <XE
        bra     dnpush1
dnbad   ldb     #2
        lbra    rterr
r_dval  lbsr    dstart
        ldx     ,s
        ldw     2,x
        ldx     ,x
        bsr     dtext
        ldx     ,s
        lbsr    spop
        leas    2,s
        bra     dnpush
* the W characters at X are a number: XE, XM. Blanks do not count. Carry if there is more
* than it, or none
dtext   stw     <LEFT
        clrd
        std     <T2             its exponent
        std     <INV            INV: after the point; ADD4: digits seen
        sta     <NEG
        bsr     nchar
        lbeq    dx20
        cmpa    #'+
        beq     dx1
        cmpa    #'-
        bne     dx2
        sta     <NEG
dx1     bsr     nchar
        lbeq    dx20
dx2     tst     <ADD4
        bne     dx3
        cmpa    #'&
        lbeq    dbase
dx3     cmpa    #'.
        bne     dx4
        tst     <INV
        lbne    dx18
        inc     <INV
        bra     dx1
dx4     suba    #'0
        lblo    dx18
        cmpa    #9
        bhi     dx10
        ldb     #1
        stb     <ADD4
        ldw     <DN
        bne     dx5
        tsta
        bne     dx5
        tst     <INV            a 0 before the first other digit
        beq     dx1
        bra     dx6
dx5     cmpw    #DMAX
        blo     dx7
        ora     <STICKY
        sta     <STICKY
        bra     dx8
dx7     ldy     <DB
        addr    w,y
        sta     ,y
        incw
        stw     <DN
dx8     tst     <INV
        bne     dx1
        ldd     <DPT
        incd
        bra     dx9
dx6     ldd     <DPT
        decd
dx9     std     <DPT
        bra     dx1
* the next character that is no blank, a capital, in A; Z if there is none. nraw: a
* blank too
nchar   bsr     nraw
        beq     nc9
        cmpa    #32
        beq     nchar
        cmpa    #9
        beq     nchar
        cmpa    #10
        beq     nchar
        rts
nraw    ldw     <LEFT
        beq     nc9
        decw
        stw     <LEFT
        lda     ,x+
        cmpa    #'a
        blo     nc1
        cmpa    #'z
        bhi     nc1
        suba    #32
nc1     tsta
        bne     nc9
        lda     #1              (no number has a 0)
nc9     rts
dx10    cmpa    #'E-'0
        beq     dx11
        cmpa    #'D-'0
        lbne    dx18
dx11    tst     <ADD4
        lbeq    dx18
        clrd
        std     <T1             its sign; are there digits
        bsr     nchar
        beq     dx15
        cmpa    #'+
        beq     dx12
        cmpa    #'-
        bne     dx13
        sta     <T1
dx12    bsr     nchar
        beq     dx15
dx13    suba    #'0
        blo     dx14
        cmpa    #9
        bhi     dx14
        ldb     #1
        stb     <T1+1
        pshs    a
        ldd     <T2
        cmpd    #1000
        bhs     dx13a
        muld    #10
        tfr     w,d
        addb    ,s
        adca    #0
        std     <T2
dx13a   leas    1,s
        bra     dx12
dx14    ldd     <LEFT             it is not the number's
        incd
        std     <LEFT
dx15    tst     <T1+1
        bne     dx16
        clrd                    an E and no digits: QBasic makes it all 0
        std     <DN
dx16    tst     <T1
        beq     dx20
        ldd     <T2
        negd
        std     <T2
        bra     dx20
dx18    lda     -1,x            a type's mark may end it
        cmpa    #'!
        beq     dx20
        cmpa    #'#
        beq     dx20
        cmpa    #'%
        beq     dx20
        cmpa    #'&
        beq     dx20
        ldd     <LEFT
        incd
        std     <LEFT
dx20    tst     <ADD4
        bne     dx21
        ldd     #$FFFF          no digits
        std     <LEFT
dx21    lbsr    dtrim
        clrd
        std     <XE
        ldd     <DN
        beq     dx29
        ldd     <DPT
        addd    <T2
        std     <DPT
        cmpd    #-400
        blt     dx29
        cmpd    #400
        lbgt    ovf
        lbsr    dreal
        ldd     <XE
        addd    #EBIAS-1012
        std     <XE
        lbsr    enorm
        lbsr    xround
dx28    tst     <NEG
        beq     dx29
        oim     #$80;<XE
dx29    clrd
        cmpd    <LEFT
        rts
* &H, &O
dbase   clrd
        clrw
        stq     <PR
        lda     #3
        sta     <CNT
        lbsr    nraw
        beq     db8
        cmpa    #'O
        beq     db1
        cmpa    #'H
        bne     db2
        lda     #4
        sta     <CNT
db1     lbsr    nraw
        beq     db8
db2     suba    #'0
        blo     db7
        cmpa    #9
        bls     db3
        suba    #7
        cmpa    #10
        blo     db7
db3     cmpa    #8              (a hexadecimal digit is below 16)
        blo     db4
        ldb     <CNT
        cmpb    #3
        beq     db7
        cmpa    #16
        bhs     db7
db4     pshs    a
        lda     #1
        sta     <ADD4
        lda     <CNT
db5     pshs    a
        ldq     <PR
        addr    w,w
        rold
        lbcs    ovf
        stq     <PR
        puls    a
        deca
        bne     db5
        puls    a
        ora     <PR+3
        sta     <PR+3
        bra     db1
db7     lda     -1,x
        cmpa    #'&             a LONG
        beq     db9
        cmpa    #'%
        beq     db8
        ldd     <LEFT
        incd
        std     <LEFT
db8     ldd     <PR             of 16 bits it is an INTEGER
        bne     db9
        ldw     <PR+2
        sexw
        stq     <PR
db9     ldq     <PR
        lbsr    l2d
        lbsr    popx
        lda     <NEG
        beq     db10
        ldd     <XE
        beq     db10
        eora    #$80
        std     <XE
db10    tst     <ADD4
        lbne    dx29
        ldd     #$FFFF
        std     <LEFT
        lbra    dx29

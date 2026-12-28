* The functions of DOUBLEs, as in funcs.asm, with 64 bits: a short polynomial worked out
* in fixed point. They are within about 1 in 2^62 of the truth.
*
* The tables are made by tools/coefd.py. A table: how many terms after the first, whether
* the signs change, and the terms, the highest first, in 2^-63.
* sin r / r in r^2 to (pi/4)^2: error 2^-68.9
t_dsin  fcb     7,1
        fdb     $0000,$0000,$006A,$A6F1
        fdb     $0000,$0000,$5848,$1F31
        fdb     $0000,$0035,$CC8A,$4DFA
        fdb     $0000,$171D,$E3A5,$3138
        fdb     $0006,$8068,$0680,$6221
        fdb     $0111,$1111,$1111,$109D
        fdb     $1555,$5555,$5555,$5552
        fdb     $8000,$0000,$0000,$0000
* cos r in r^2: error 2^-75.8
t_dcos  fcb     8,1
        fdb     $0000,$0000,$0006,$AA6F
        fdb     $0000,$0000,$064E,$4B33
        fdb     $0000,$0004,$7BB6,$30CC
        fdb     $0000,$024F,$C9F6,$EB02
        fdb     $0000,$D00D,$00D0,$0C22
        fdb     $002D,$82D8,$2D82,$D813
        fdb     $0555,$5555,$5555,$5554
        fdb     $4000,$0000,$0000,$0000
        fdb     $8000,$0000,$0000,$0000
* atn t / t in t^2 to tan(pi/8)^2: error 2^-69.0
t_datn  fcb     13,1
        fdb     $01A7,$1364,$C28A,$A4DC
        fdb     $03C7,$BD96,$929E,$C7C4
        fdb     $052F,$7AAE,$5D4E,$ACB3
        fdb     $0605,$8C98,$231D,$9445
        fdb     $06BA,$11F0,$E71B,$8BDC
        fdb     $0787,$4825,$4594,$2268
        fdb     $0888,$842E,$FDAE,$1BB6
        fdb     $09D8,$9D54,$50AE,$7E52
        fdb     $0BA2,$E8B8,$6DBF,$8389
        fdb     $0E38,$E38E,$2F57,$41C1
        fdb     $1249,$2492,$4905,$5A8A
        fdb     $1999,$9999,$9999,$643E
        fdb     $2AAA,$AAAA,$AAAA,$AA87
        fdb     $8000,$0000,$0000,$0000
* 2^f from 0 to 1: error 2^-70.2
t_dexp  fcb     13,0
        fdb     $0000,$0000,$0111,$0D3A
        fdb     $0000,$0000,$0D13,$D5B8
        fdb     $0000,$0000,$F65D,$1E17
        fdb     $0000,$000F,$2412,$303D
        fdb     $0000,$00DA,$94A1,$6E94
        fdb     $0000,$0B15,$FFE5,$27D1
        fdb     $0000,$7FF2,$FF91,$8B2D
        fdb     $0005,$0C24,$4BBE,$74AA
        fdb     $002B,$B0FF,$CF1B,$A0AD
        fdb     $013B,$2AB6,$FBA4,$0CAA
        fdb     $071A,$C235,$C128,$404B
        fdb     $1EBF,$BDFF,$82C5,$8E04
        fdb     $58B9,$0BFB,$E8E7,$BCD8
        fdb     $8000,$0000,$0000,$0000
* ln m / 2s in s^2, s = (m-1)/(m+1): error 2^-74.0
t_dlog  fcb     9,0
        fdb     $07B5,$251B,$FF68,$78D1
        fdb     $0777,$9557,$1368,$15D2
        fdb     $0889,$17AE,$4964,$AF97
        fdb     $09D8,$9A85,$5529,$FD76
        fdb     $0BA2,$E8C4,$3BEB,$8053
        fdb     $0E38,$E38E,$2489,$1CC6
        fdb     $1249,$2492,$493C,$3778
        fdb     $1999,$9999,$9999,$8BA9
        fdb     $2AAA,$AAAA,$AAAA,$AAAE
        fdb     $8000,$0000,$0000,$0000
d_pio2  fdb     EBIAS+0         pi/2
        fdb     $C90F,$DAA2,$2168,$C235
d_pio4  fdb     EBIAS-1         pi/4
        fdb     $C90F,$DAA2,$2168,$C235
d_ln2   fdb     EBIAS-1         ln 2
        fdb     $B172,$17F7,$D1CF,$79AC
d_one   fdb     EBIAS+0         1
        fdb     $8000,$0000,$0000,$0000
d_tan8  fdb     EBIAS-2         tan(pi/8)
        fdb     $D413,$CCCF,$E779,$9211
d_rt2   fdb     $B504,$F333,$F9DE,$6484  the root of 2
d_l2e   fdb     $B8AA,$3B29,$5C17,$F0BB  1/ln 2, 128 bits
        fdb     $BE87,$FED0,$691D,$3E88
* 2/pi, after 104 bits of 0
d_2opi  fcb     $00,$00,$00,$00,$00,$00,$00,$00
        fcb     $00,$00,$00,$00,$00,$A2,$F9,$83
        fcb     $6E,$4E,$44,$15,$29,$FC,$27,$57
        fcb     $D1,$F5,$34,$DD,$C0,$DB,$62,$95
        fcb     $99,$3C,$43,$90,$41,$FE,$51,$63
        fcb     $AB,$DE,$BB,$C5,$61,$B7,$24,$6E
        fcb     $3A,$42,$4D,$D2,$E0,$06,$49,$2E
        fcb     $EA,$09,$D1,$92,$1C,$FE,$1D,$EB
        fcb     $1C,$B1,$29,$A7,$3E,$E8,$82,$35
        fcb     $F5,$2E,$BB,$44,$84,$E9,$9C,$70
        fcb     $26,$B4,$5F,$7E,$41,$39,$91,$D6
        fcb     $39,$83,$53,$39,$F4,$9C,$84,$5F
        fcb     $8B,$BD,$F9,$28,$3B,$1F,$F8,$97
        fcb     $FF,$DE,$05,$98,$0F,$EF,$2F,$11
        fcb     $8B,$5A,$0A,$6D,$1F,$6D,$36,$7E
        fcb     $CF,$27,$CB,$09,$B7,$4F,$46,$3F
        fcb     $66,$9E,$5F,$EA,$2D,$75,$27,$BA
        fcb     $C7,$EB,$E5,$F1,$7B,$3D,$07,$39
        fcb     $F7,$8A,$52,$92,$EA,$6B,$FB,$5F
        fcb     $B1,$1F,$8D,$5D,$08,$56,$03,$30

* XM, in 2^-63, is the polynomial at X of YM, a fraction of 64 bits
poly    ldd     ,x++
        std     <DN
        ldq     ,x
        stq     <XM
        ldq     4,x
        stq     <XM+4
        leax    8,x
        stx     <TPTR
po1     lbsr    mulh
        ldx     <TPTR
        ldd     6,x
        tst     <DN+1
        bne     po2
        addd    <PR+6
        std     <XM+6
        ldd     4,x
        adcd    <PR+4
        std     <XM+4
        ldd     2,x
        adcd    <PR+2
        std     <XM+2
        ldd     ,x
        adcd    <PR
        bra     po3
po2     subd    <PR+6
        std     <XM+6
        ldd     4,x
        sbcd    <PR+4
        std     <XM+4
        ldd     2,x
        sbcd    <PR+2
        std     <XM+2
        ldd     ,x
        sbcd    <PR
po3     std     <XM
        leax    8,x
        stx     <TPTR
        dec     <DN
        bne     po1
        rts
* and that to the stack
polyx   bsr     poly
        ldd     #EBIAS
polyx1  std     <XE
        clrd
        std     <XG
        lbsr    enorm
        lbra    pushx
* YM = x squared as a fraction; x, without its sign, is below 1
sqz     ldq     <XM
        stq     <YM
        ldq     <XM+4
        stq     <YM+4
        lbsr    mulh
        ldq     <PR
        stq     <XM
        ldq     <PR+4
        stq     <XM+4
        ldd     <PR+8
        std     <XG
        ldd     <XE
        anda    #$7F
        std     <T0
        ldd     #EBIAS-1
        subd    <T0
        lsld
        lbsr    shrx
        ldq     <XM
        stq     <YM
        ldq     <XM+4
        stq     <YM+4
        rts

* x less so many times pi/2, from -pi/4 to pi/4; QUAD how many, PSGN x's sign
red     puls    d
        std     <ERET
        lbsr    popx
        lda     <XE
        sta     <PSGN
        clr     <QUAD
        ldd     <XE
        anda    #$7F
        std     <XE
        subd    #EBIAS
        cmpd    #-1
        bge     rd1
        lbsr    pushx           below a half
        jmp     [ERET]
* 192 bits of 2/pi, from where they make a part of the quotient that counts
rd1     addd    #39
        pshs    b
        lsrd
        lsrd
        lsrd
        leax    d_2opi,pcr
        leax    d,x
        ldy     #WORK
        ldw     #25
        tfm     x+,y+
        puls    a
        anda    #7
        beq     rd3
rd2     ldx     #WORK+25
        ldb     #25
        andcc   #$FE
rd2a    rol     ,-x
        decb
        bne     rd2a
        deca
        bne     rd2
* 128 bits of the product, R1 and R2: from the 2s of the whole part on
rd3     ldx     #WORK+16
        lbsr    rdmul
        ldq     <PR
        stq     R2
        ldq     <PR+4
        stq     R2+4
        ldx     #WORK+8
        lbsr    rdmul
        ldx     #R2
        lbsr    rdadd
        ldd     <PR+6
        adcd    #0
        std     R1+6
        ldd     <PR+4
        adcd    #0
        std     R1+4
        ldd     <PR+2
        adcd    #0
        std     R1+2
        ldd     <PR
        adcd    #0
        std     R1
        ldx     #WORK
        lbsr    rdmul
        ldx     #R1
        lbsr    rdadd
        lda     #2              the quadrant
rd4     ldx     #R1+16
        ldb     #16
        andcc   #$FE
rd4a    rol     ,-x
        decb
        bne     rd4a
        rol     <QUAD
        deca
        bne     rd4
        sta     <ANY
        tst     R1
        bpl     rd6
        lda     #$80            over a half: to the next one, less
        sta     <ANY
        inc     <QUAD
        ldx     #R1+16
        ldb     #16
        andcc   #$FE
rd5     lda     #0
        sbca    ,-x
        sta     ,x
        decb
        bne     rd5
rd6     ldd     #EBIAS-1
        std     <XE
        lda     #7
        sta     <CNT
rd7     ldd     R1
        bne     rd8
        ldx     #R1+2
        ldy     #R1
        ldw     #14
        tfm     x+,y+
        clrd
        std     ,y
        ldd     <XE
        subd    #16
        std     <XE
        dec     <CNT
        bne     rd7
rd8     ldq     R1
        stq     <XM
        ldq     R1+4
        stq     <XM+4
        ldd     R1+8
        std     <XG
        lbsr    enorm
        beq     rd9
        lda     <XE
        ora     <ANY
        sta     <XE
rd9     lbsr    pushx
        leax    d_pio2,pcr
        lbsr    dcon
        lbsr    xmul
        jmp     [ERET]
rdmul   ldq     ,x
        stq     <YM
        ldq     4,x
        stq     <YM+4
        lbra    mul64
* the product's low half added at X
rdadd   ldd     <PR+14
        addd    6,x
        std     6,x
        ldd     <PR+12
        adcd    4,x
        std     4,x
        ldd     <PR+10
        adcd    2,x
        std     2,x
        ldd     <PR+8
        adcd    ,x
        std     ,x
        rts

* sine and cosine from -pi/4 to pi/4
ksin    puls    d
        std     <ERET
        lbsr    ddup
        lbsr    popx
        lbsr    sqz
        leax    t_dsin,pcr
        lbsr    polyx
        lbsr    xmul
        jmp     [ERET]
kcos    puls    d
        std     <ERET
        lbsr    popx
        lbsr    sqz
        leax    t_dcos,pcr
        lbsr    polyx
        jmp     [ERET]
r_dcos  lbsr    red
        inc     <QUAD
        clr     <PSGN
        bra     sn1
r_dsin  lbsr    red
sn1     tim     #1;<QUAD
        bne     sn2
        bsr     ksin
        bra     sn3
sn2     bsr     kcos
sn3     tim     #2;<QUAD
        beq     psign
npsign  com     <PSGN
psign   tst     <PSGN           x's sign
        lbpl    dend
        lbra    dnend
r_dtan  lbsr    red
        lbsr    ddup
        bsr     kcos
        lbsr    dswp
        bsr     ksin
        tim     #1;<QUAD
        bne     tn1
        lbsr    dswp            sin / cos
        lbsr    ddiv
        bra     psign
tn1     lbsr    ddiv            - cos / sin
        bra     npsign

r_datn  lda     ,s
        sta     <PSGN
        anda    #$7F
        sta     ,s
        clr     <INV
        clr     <ADD4
        ldd     ,s
        cmpd    #EBIAS-33
        blo     psign
        cmpd    #EBIAS
        blo     at1
        inc     <INV            from 1 up: pi/2 less that of 1/x
        bsr     one
        lbsr    dswp
        lbsr    ddiv
at1     lbsr    ddup
        leax    d_tan8,pcr
        lbsr    dcon
        lbsr    dcmp
        tstd
        ble     at2
        inc     <ADD4           pi/4 and that of (x-1)/(x+1)
        lbsr    ddup
        bsr     one
        lbsr    dadd
        lbsr    dswp
        bsr     one
        lbsr    dsub
        lbsr    dswp
        lbsr    ddiv
at2     lbsr    ddup
        lbsr    popx
        lbsr    sqz
        leax    t_datn,pcr
        lbsr    polyx
        lbsr    xmul
        tst     <ADD4
        beq     at3
        leax    d_pio4,pcr
        lbsr    dcon
        lbsr    dadd
at3     tst     <INV
        lbeq    psign
        leax    d_pio2,pcr
        lbsr    dcon
        lbsr    dswp
        lbsr    dsub
        lbra    psign
one     leax    d_one,pcr
        lbra    dcon

r_dexp  bsr     dexp
        lbra    dend
dexp    puls    d
        std     <ERET
        lbsr    popx
        ldd     <XE
        anda    #$7F
        subd    #EBIAS
        cmpd    #12
        lbgt    ex8
        std     <EXPN
        leax    d_l2e+8,pcr     x / ln 2, 128 bits
        lbsr    rdmul
        ldq     <PR
        stq     R1
        ldq     <PR+4
        stq     R1+4
        leax    d_l2e,pcr
        lbsr    rdmul
        ldd     <PR+14
        addd    R1+6
        ldd     <PR+12
        adcd    R1+4
        ldd     <PR+10
        adcd    R1+2
        ldd     <PR+8
        adcd    R1
        std     <XG
        ldd     <PR+6
        adcd    #0
        std     <XM+6
        ldd     <PR+4
        adcd    #0
        std     <XM+4
        ldd     <PR+2
        adcd    #0
        std     <XM+2
        ldd     <PR
        adcd    #0
        std     <XM
        ldd     #14             its whole part to the first word
        subd    <EXPN
        lbsr    shrx
        tst     <XE
        bpl     ex1
        lbsr    negx
ex1     ldd     <XM
        addd    #EBIAS
        std     <XE
        ldq     <XM+2
        stq     <YM
        ldq     <XM+6
        stq     <YM+4
        leax    t_dexp,pcr
        lbsr    poly
        clrd
        std     <XG
ex2     lbsr    pushx
        jmp     [ERET]
ex8     tst     <XE
        lbpl    ovf
        clrd
        std     <XE
        bra     ex2

r_dlog  bsr     dlog
        lbra    dend
dlog    puls    d
        std     <FRET
        lbsr    popx
        ldd     <XE
        lble    fbad
        subd    #EBIAS
        std     <EXPN
        ldq     <XM
        stq     R1
        ldq     <XM+4
        stq     R1+4
        leax    d_rt2,pcr
        ldq     ,x
        stq     <YM
        ldq     4,x
        stq     <YM+4
        lbsr    cmpxy
        bcc     lg3
        aim     #$7F;<XM        m, from 1 to the root of 2: m - 1, m + 1
        ldd     #EBIAS
        std     <XE
        lbsr    enorm
        beq     lg5
        lbsr    pushx
        ldd     #EBIAS+1
        ldx     #$4000
        bra     lg4
lg3     ldd     <EXPN           or its half, from there to 1
        incd
        std     <EXPN
        lbsr    negx
        ldd     #EBIAS-1+$8000
        std     <XE
        lbsr    enorm
        lbsr    pushx
        ldd     #EBIAS
        ldx     #$8000
lg4     pshs    d,x
        ldq     R1
        stq     <XM
        ldq     R1+4
        stq     <XM+4
        clrd
        std     <XG
        incd
        lbsr    shrx
        puls    d,x
        std     <XE
        tfr     x,d
        addd    <XM
        std     <XM
        lbsr    pushx
        lbsr    ddiv
        lbsr    ddup
        lbsr    popx
        lbsr    sqz
        leax    t_dlog,pcr
        lbsr    poly
        ldd     #EBIAS+1        (twice)
        lbsr    polyx1
        lbsr    xmul
        bra     lg6
lg5     lbsr    pushx           0
lg6     ldd     <EXPN
        beq     lg9
        tfr     d,w
        sexw
        lbsr    l2d
        leax    d_ln2,pcr
        lbsr    dcon
        lbsr    xmul
        lbsr    dadd
lg9     jmp     [FRET]

* x ^ y
r_dpow  ldd     ,s
        bne     pw1
        leas    20,s
        lbsr    one
        lbra    dend
pw1     ldd     10,s
        bne     pw2
        tst     ,s              0 to a power
        lbmi    fbad
        leas    10,s
        lbra    dend
pw2     clr     <INV            the result's sign
        ifdef   M6809
        tfr     s,x             (not pulled: an interrupt would write over it)
        ldy     #XE
        lda     #5
        sta     <CNT
pw2b    ldd     ,x++
        std     ,y++
        dec     <CNT
        bne     pw2b
        else
        tfr     s,x
        ldd     #XE
        ldw     #10
        tfm     x+,d+
        endc
        clrd
        std     <XG
        std     <EXPN
        ldd     <XE
        anda    #$7F
        subd    #EBIAS
        lbmi    pw7             below 1
        cmpd    #63
        bgt     pw3             it is even
        negd
        addd    #63
        lbsr    shrx
        ldd     <XG
        bne     pw7
        tim     #1;<XM+7
        beq     pw2a
        lda     10,s
        anda    #$80
        sta     <INV
pw2a    ldq     <XM             up to 64?
        tstd
        bne     pw3
        tstw
        bne     pw3
        ldq     <XM+4
        tstd
        bne     pw3
        cmpw    #64
        bhi     pw3
        stw     <EXPN
pw3     aim     #$7F;10,s
        ldd     <EXPN
        beq     pw8
        ldd     10,s            and x not so large that a square might not fit
        subd    #EBIAS
        bpl     pw4
        negd
pw4     muld    <EXPN
        tstd
        bne     pw8
        cmpw    #16000
        bhs     pw8
        lda     ,s
        sta     <PSGN
        leas    10,s
        lbsr    one
pw5     lsr     <EXPN+1         the base is under the result
        bcc     pw6
        leax    10,s
        lbsr    dcon
        lbsr    xmul
pw6     tst     <EXPN+1
        beq     pw6a
        lbsr    dswp
        lbsr    ddup
        lbsr    xmul
        lbsr    dswp
        bra     pw5
pw6a    lbsr    dswp
        leas    10,s
        tst     <PSGN
        bpl     pw9
        lbsr    one
        lbsr    dswp
        lbsr    ddiv
        bra     pw9
pw7     tst     10,s
        lbmi    fbad
pw8     lbsr    dswp            e to the y ln x
        lbsr    dlog
        lbsr    xmul
        lbsr    dexp
pw9     tst     <INV
        lbpl    dend
        lbra    dnend

* the root: 14 bits by Newton's method in whole numbers, 28 with another digit, and twice
* more in DOUBLEs
RX      equ     WORK+38         x, from 1 up, below 4
r_dsqr  lbsr    popx
        ldd     <XE
        lbmi    fbad
        lbeq    sqzero
        subd    #EBIAS
        asrd
        std     <EXPN
        ldd     #EBIAS
        bcc     sq1
        incd
sq1     std     RX
        ldq     <XM+4
        stq     RX+6
        ldq     <XM
        stq     RX+2
        lsrd                    x / 2, of 29 bits; a root has 15
        rorw
        lsrd
        rorw
        lsrd
        rorw
        tim     #1;RX+1
        beq     sq2             (EBIAS is odd)
        lsrd
        rorw
sq2     stq     <STMP
        lsld
        addd    #14336
        std     <T0
        lda     #3
        sta     <CNT
sq3     ldq     <STMP
        divq    <T0
        lsr     <T0
        ror     <T0+1
        addw    <T0
        bpl     sq4
        ldw     #32767
sq4     stw     <T0
        dec     <CNT
        bne     sq3
        ldq     <STMP
        divq    <T0
        pshsw
        clrw                    15 bits more
        lsrd
        rorw
        divq    <T0
        addr    w,w
        ldd     <T0
        lsrd
        bcc     sq5
        addw    #$8000
sq5     adcd    ,s++
        stq     <XM
        clrd
        clrw
        stq     <XM+4
        std     <XG
        ldd     #EBIAS+1
        std     <XE
        lbsr    enorm
        lbsr    pushx
        bsr     newton
        bsr     newton
* is it so near half way between two DOUBLEs that it might be on the wrong side?
        ldd     8,s
        anda    #7
        subd    #$3FC
        cmpd    #8
        bhi     sq9
        lbsr    popx
        lda     <XM+6
        anda    #$F8
        ora     #4
        clrb
        std     <XM+6
        ldq     <XM
        stq     <YM
        ldq     <XM+4
        stq     <YM+4
        lbsr    mul64
        tim     #1;RX+1
        beq     sq6
        tst     <PR             x is below 2, and so is the square
        bmi     sq8
        ldx     #PR+10
        ldb     #10
        andcc   #$FE
sq5a    rol     ,-x
        decb
        bne     sq5a
sq6     ldx     #PR
        ldy     #RX+2
        ldb     #4
sq7     ldw     ,x++
        cmpw    ,y++
        blo     sq7a
        bne     sq8
        decb
        bne     sq7
sq8     ldd     <XM+6           (it is never just half way)
        decd
        bra     sq8a
sq7a    ldd     <XM+6
        incd
sq8a    std     <XM+6
        lbsr    pushx
sq9     ldd     ,s
        addd    <EXPN
        std     ,s
        lbra    dend
sqzero  lbsr    pushx
        lbra    dend
* y becomes (y + x/y) / 2
newton  puls    d
        std     <ERET
        ldx     #RX
        lbsr    dcon
        leax    10,s
        lbsr    dcon
        lbsr    ddiv
        lbsr    dadd
        ldd     ,s
        decd
        std     ,s
        jmp     [ERET]

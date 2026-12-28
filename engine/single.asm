* SINGLE arithmetic for the 6309 in native mode.
*
* In memory a SINGLE is IEEE's, 4 bytes. On the stack it has 6:
*   0  the sign in bit 15, and the exponent + SBIAS; 0 if the number is 0
*   2  the mantissa, 32 bits, bit 31 set
* Results are rounded to nearest, but never to what is just half way between two
* numbers for memory unless they are: so one operation on numbers from memory,
* stored, is right to the last bit, and none in a long expression leans one way.
*
* Each routine takes its operands from the stack, the second on top, and puts
* its result there. D, W and X are lost; Y and U stay.
SBIAS   equ     $207F           exponents may go far beyond a SINGLE's until
*                               the number is stored

* push the SINGLE at X
sload   puls    d
        std     <SRET
        ldd     2,x             the mantissa's low bytes
        tfr     b,a
        clrb
        pshs    d
        ldd     1,x
        ora     #$80
        pshs    d
        ldd     ,x              s eeeeeee e mmmmmmm
        aslb
        rola
        tfr     a,b
        lda     #$20
        bcc     sl1
        lda     #$A0
sl1     tstb
        beq     sl0
        pshs    d
        jmp     [SRET]
sl0     incb                    no leading 1: 0, or below 1.18E-38
        std     <SEXP
        puls    d
        pulsw
        anda    #$7F
        tstw
        bne     sl2
        tstd
        beq     sl3
sl2     lbsr    snorm
        pshsw
        pshs    d
        ldd     <SEXP
        pshs    d
        jmp     [SRET]
sl3     pshsw
        pshs    d
        pshs    d
        jmp     [SRET]

* pop into the SINGLE at X, rounded; carry if it is too large
sstore  puls    d
        std     <SRET
        ldd     ,s
        lbeq     ss0
        std     <SEXP
        anda    #$7F
        subd    #$2000          the exponent as memory has it
        ble     ssz             too small: 0
        cmpd    #255
        lbge    ssv             (nothing is stored then)
        ldq     2,s
        cmpf    #$80
        blo     ss2             down
        bne     ss1             up
        stw     <STMP           half way: to even
        tim     #1;<STMP
        beq     ss2
ss1     addw    #$100
        adcd    #0
        bcc     ss2
        ldb     <SEXP+1         all ones went over
        incb
        stb     <SEXP+1
        incb
        beq     ssv
        clrb
        lda     #$80
ss2     ste     3,x
        stb     2,x
        anda    #$7F
        sta     1,x
        lda     <SEXP           the exponent's lowest bit goes on
        asla                    the sign in carry
        ldb     <SEXP+1
        rorb
        bcc     ss3
        stb     ,x
        lda     1,x
        ora     #$80
        sta     1,x
        leas    6,s
        andcc   #$FE
        jmp     [SRET]
ss3     stb     ,x
        leas    6,s
        jmp     [SRET]
ssz     ldd     ,s              below 1.18E-38: with fewer bits
        anda    #$7F
        tfr     d,w
        ldd     #$2001
        subr    w,d
        cmpd    #32
        bhs     ss0
        sty     <SVH
        tfr     s,y
        lbsr    sshiftj
        ldy     <SVH
        cmpf    #$80
        blo     ss5
        bne     ss4
        stw     <STMP
        tim     #1;<STMP
        beq     ss5
ss4     addw    #$100
        adcd    #0
ss5     ste     3,x
        stb     2,x
        sta     1,x
        lda     ,s
        anda    #$80
        bra     ss6
ss0     clrd
        std     1,x
        stb     3,x
ss6     sta     ,x
        leas    6,s
        andcc   #$FE
        jmp     [SRET]
ssv     leas    6,s
        orcc    #1
        jmp     [SRET]

ssub    lda     2,s
        beq     sadd            (0 has no sign)
        eora    #$80
        sta     2,s
sadd    puls    d
        std     <SRET
        ldd     ,s
        lbeq     sa0             + 0
        std     <SEXB
        ldw     6,s
        lbeq     sa9             0 +
        eora    6,s
        sta     <SDIF           the signs differ: bit 7
        sty     <SIP
        leax    6,s             X the larger exponent, Y the other
        leay    ,s
        ldd     6,s
        anda    #$7F
        tfr     d,w
        ldd     <SEXB
        anda    #$7F
        subr    w,d             b's less a's
        beq     sa4
        bmi     sa1
        exg     x,y
        bra     sa2
sa1     negd
sa2     cmpd    #32
        bhs     sa3
        lbsr    sshift          Q: the smaller, shifted right by B
        bra     sa5
sa3     clr     <SLOW           only something is left of it
        clr     <SLOST
        inc     <SLOST
        cmpd    #40
        bhs     sa3b
        lda     2,y
        subb    #32
        beq     sa3a
sa3c    lsra
        decb
        bne     sa3c
sa3a    sta     <SLOW
sa3b    clrd
        clrw
        bra     sa5
sa4     clr     <SLOW
        clr     <SLOST
        ldq     2,y
sa5     ldy     ,x
        sty     <SEXP
        tst     <SDIF
        bmi     sa7
* the sum of the mantissas
        addw    4,x
        adcd    2,x
        bcc     sa6
        rord
        rorw
        ror     <SLOW
        bcc     sa5a
        inc     <SLOST
sa5a    leay    1,y
        sty     <SEXP
sa6     tst     <SLOW
        bne     sa6a
        tst     <SLOST
        beq     sa6b
sa6a    lbsr    sround
sa6b    stq     8,s
        ldd     <SEXP
        std     6,s
        leas    6,s
        ldy     <SIP
        jmp     [SRET]
* the difference: the larger less this
sa7     stq     <STMP
        ldq     2,x
        subw    <STMP+2
        sbcd    <STMP
        bcc     sa8
        comd                    it was larger after all, with one exponent
        comw
        addw    #1
        adcd    #0
        eim     #$80;<SEXP
        bra     sa8c
sa8     tst     <SLOST          less what is under it too
        beq     sa8a
        com     <SLOW
        bra     sa8b
sa8a    tst     <SLOW
        beq     sa8c
        neg     <SLOW
sa8b    subw    #1
        sbcd    #0
sa8c    tsta
        bmi     sa6
        asl     <SLOW
        rolw
        rold
        ldy     <SEXP
        leay    -1,y
        sty     <SEXP
        tsta
        bmi     sa6
        bsr     snorm           (nothing is under it now)
        bra     sa6b
sa9     ldd     ,s              the second is the sum
        std     6,s
        ldq     2,s
        stq     8,s
sa0     leas    6,s
        jmp     [SRET]

* Q shifted left till bit 31 is set, SEXP with it; both 0 if it is 0
snorm   tsta
        bmi     sn9
        ldx     <SEXP
sn1     tstd
        bne     sn2
        tstw
        beq     sn0
        tfr     w,d
        clrw
        leax    -16,x
        bra     sn3
sn2     tsta
        bne     sn3
        tfr     b,a             8 to the left
        tfr     e,b
        tfr     f,e
        clrf
        leax    -8,x
sn3     tsta
        bmi     sn8
sn4     leax    -1,x
        addr    w,w
        rold
        bpl     sn4
sn8     stx     <SEXP
sn9     rts
sn0     clrd
        std     <SEXP
        rts

* Q rounded to nearest by what is under it: SLOW, 8 bits, and SLOST, any more. But
* half way between two numbers for memory (F = $80) it may not come to be, nor
* stay, so that what is stored is rounded once and right. X is lost
        ifdef   CC
* For C another way: the last bit is 1 if anything is under it. Then any rounding to 30 bits or
* fewer is right, also that of a number below 1.18E-38, which has fewer bits
sround  tst     <SLOW
        bne     sr1
        tst     <SLOST
        beq     srx
sr1     stw     <STMP
        oim     #1;<STMP+1
        ldw     <STMP
srx     rts
        else
sround  tst     <SLOW
        bmi     sru
        bne     srd
        tst     <SLOST
        beq     srx
srd     cmpf    #$80
        bne     srx
        incf
srx     rts
sru     cmpf    #$7F
        beq     srx
        tst     <SLOST
        bne     sru1
        asl     <SLOW
        bne     sru1
        stf     <SLOW           half: to even
        tim     #1;<SLOW
        beq     srd
sru1    addw    #1
        adcd    #0
        bcc     srx
        lda     #$80
        ldx     <SEXP
        leax    1,x
        stx     <SEXP
        rts
        endc

* Y's mantissa shifted right by B, below 32; what is lost in SLOW and SLOST
sshift  stb     <SCNT
        clr     <SLOST
        clr     <SLOW
        ldq     2,y
        tim     #16;<SCNT
        beq     sh1
        ste     <SLOW
        tstf
        beq     sh0
        inc     <SLOST
sh0     tfr     d,w
        clrd
sh1     tim     #8;<SCNT
        beq     sh3
        tst     <SLOW
        beq     sh2
        inc     <SLOST
sh2     stf     <SLOW
        tfr     e,f
        tfr     b,e
        tfr     a,b
        clra
sh3     aim     #7;<SCNT
        beq     sh9
        tim     #$7F;<SLOW
        beq     sh4
        inc     <SLOST
sh4     lsrd
        rorw
        ror     <SLOW
        dec     <SCNT
        bne     sh4
sh9     rts
* the same, and bit 0 also has what is lost
sshiftj bsr     sshift
        tst     <SLOW
        bne     sj1
        tst     <SLOST
        beq     sh9
sj1     stw     <STMP
        oim     #1;<STMP+1
        ldw     <STMP
        rts

smul    puls    d
        std     <SRET
        ldd     6,s
        lbeq     sm0
        ldw     ,s
        lbeq     sm0
        eora    ,s
        anda    #$80
        sta     <SDIF           the product's sign
        ldd     ,s
        anda    #$7F
        tfr     d,w
        ldd     6,s
        anda    #$7F
        addr    w,d
        subd    #SBIAS-1
        lbsr     srange
        lbeq     sm0
        std     <SEXP
        ldd     2,s             high by high: both have bit 15 set, so what
        muld    8,s             MULD takes as signed wants both added
        addd    2,s
        addd    8,s
        stq     <STMP
        clr     <SLOST
        ldw     4,s
        beq     sm3
* a's high by b's low
        ldd     8,s
        muld    4,s
        addd    4,s             (a's high has bit 15 set)
        tst     4,s
        bpl     sm1
        addd    8,s
sm1     stw     <SLOW
        tfr     d,w
        clrd
        addw    <STMP+2
        adcd    <STMP
        stq     <STMP
        ldw     10,s
        beq     sm4
* both have low parts: low by low, of which the high half counts
        ldd     10,s
        muld    4,s
        tst     4,s
        bpl     sm1a
        addd    10,s
sm1a    tst     10,s
        bpl     sm1b
        addd    4,s
sm1b    tstw
        beq     sm1c
        inc     <SLOST
sm1c    addd    <SLOW
        std     <SLOW
        ldq     <STMP
        bcc     sm3a
        addw    #1
        adcd    #0
        stq     <STMP
        bra     sm3a
sm3     ldd     #0
        std     <SLOW
        ldw     10,s
        beq     sm4
* a's low by b's high
sm3a    ldd     2,s
        muld    10,s
        addd    10,s
        tst     10,s
        bpl     sm3b
        addd    2,s
sm3b    addw    <SLOW
        stw     <SLOW
        tfr     d,w
        bcc     sm3c
        incw
sm3c    clrd
        addw    <STMP+2
        adcd    <STMP
        stq     <STMP
sm4     ldq     <STMP
        bmi     sm6
        ldx     <SEXP
        leax    -1,x
        stx     <SEXP
        asl     <SLOW+1         one to the left, with the bit from below
        rol     <SLOW
        rolw
        rold
sm6     tst     <SLOW+1
        beq     sm7
        inc     <SLOST
sm7     tst     <SLOW
        bne     sm7a
        tst     <SLOST
        beq     sm8
sm7a    lbsr     sround
sm8     stq     8,s
        ldd     <SEXP
        ora     <SDIF
        std     6,s
        leas    6,s
        jmp     [SRET]
* exponents in a long expression: far too large stays so, far too small is 0
srange  cmpd    #$5F00
        blo     sr9
        tsta
        bmi     sr0
        ldd     #$5F00
sr9     rts                     (it is not 0)
sr0     clrd
        rts
sm0     clrd
        std     6,s
        std     8,s
        std     10,s
        leas    6,s
        jmp     [SRET]

* carry if the divisor is 0
sdiv    puls    d
        std     <SRET
        ldw     ,s
        lbeq     sdz
        ldd     6,s
        lbeq     sd0
        eora    ,s
        anda    #$80
        sta     <SDIF
        ldd     ,s
        anda    #$7F
        tfr     d,w
        ldd     6,s
        anda    #$7F
        subr    w,d
        addd    #SBIAS+2
        bsr     srange
        lbeq     sd0a
        std     <SEXP
* the divisor's upper 30 bits in two parts of 15
        ldd     2,s
        lsrd
        std     <SVH
        ldd     4,s
        rord
        lsrd
        std     <SVL
* the dividend / 16, so that no quotient is over 15 bits
        ldq     8,s
        lsrd
        rorw
        lsrd
        rorw
        lsrd
        rorw
        lsrd
        rorw
        lbsr     sdig            15 bits
        ldx     <STMP2
        stx     <SQ1
        lbsr     sdig            and the next
        ldx     <STMP2
        stx     <SQ2
* the bits of both that were not in it yet: more for the dividend's, less for the
* divisor's by the quotient
        stq     <STMP
        lda     11,s
        anda    #15
        beq     sd2
        lsla
        lsla
        clrb
        addd    <STMP
        std     <STMP
sd2     lda     5,s
        anda    #3
        beq     sd4
        sta     <SCNT
        ldd     <SQ1
        ldw     <SQ2
        addr    w,w
        lsrd
        rorw
        lsrd
        rorw                    half the quotient
        tim     #2;<SCNT
        beq     sd3
        lbsr     sdless
sd3     lsrd
        rorw
        tim     #1;<SCNT
        beq     sd4
        lbsr     sdless
sd4     ldq     <STMP
        tsta
        bpl     sd5
        lbsr     sdback          the last bit of the quotient was too much
        stq     <STMP
        ldx     <SQ2
        leax    -1,x
        bra     sd4a
sd5     lbsr     sdcmp           or too little
        blo     sd6
        subw    <STMP2+4
        sbcd    <STMP2+2
        stq     <STMP
        ldx     <SQ2
        leax    1,x
sd4a    stx     <SQ2            (-1 and 32768 are put right by the sum below)
        bra     sd4
sd6     clr     <SLOST
        lbsr     sdig            15 more, under it
        tstd
        bne     sd6a
        tstw
        beq     sd6b
sd6a    inc     <SLOST
sd6b    ldw     <STMP2
        addr    w,w
        stw     <SLOW
        ldd     <SQ2            quotient * 2
        lsld
        tfr     d,w
        ldd     <SQ1
        bcc     sd6d
        tim     #$40;<SQ2       bit 15 is set: -1, or 32768
        beq     sd6c
        decd
        bra     sd6d
sd6c    incd
sd6d    asl     <SLOW+1
        rol     <SLOW
        bcc     sd6e
        incw
sd6e    ldx     <SEXP
sd7     leax    -1,x
        asl     <SLOW+1
        rol     <SLOW
        rolw
        rold
        bpl     sd7
        stx     <SEXP
        tst     <SLOW+1
        beq     sd8
        inc     <SLOST
sd8     lbsr    sround
        stq     8,s
        ldd     <SEXP
        ora     <SDIF
        std     6,s
        leas    6,s
        andcc   #$FE
        jmp     [SRET]
sd0a    clrd
        std     6,s
        std     8,s
        std     10,s
sd0     leas    6,s
        andcc   #$FE
        jmp     [SRET]
sdz     leas    6,s
        orcc    #1
        jmp     [SRET]
* STMP less Q, which stays
sdless  stq     <SVB
        ldq     <STMP
        subw    <SVB+2
        sbcd    <SVB
        stq     <STMP
        ldq     <SVB
        rts
* is Q, which stays, below the divisor's 30 bits? Carry clear if not
sdcmp   stq     <SVB
        ldd     <SVH
        clrw
        lsrd
        rorw
        addw    <SVL
        stq     <STMP2+2
        ldq     <SVB
        cmpd    <STMP2+2
        bne     sdc1
        cmpw    <STMP2+4
sdc1    rts
* the next digit, 15 bits: Q * 2^15 by the divisor is STMP2, and Q what is left
sdig    tfr     d,x
        stw     <STMP+2
        divq    <SVH
        ifndef  M6809
        bvs     sg6
        endc
        tstw                    (32768 itself: no matter if V tells it)
        bmi     sg6
sg3     bsr     sdrem
        bpl     sg5
        ldx     <STMP2
sg4     leax    -1,x
        bsr     sdback
        bmi     sg4
        stx     <STMP2
sg5     rts
* it would not fit in 15 bits and a sign: it is the largest
sg6     tfr     x,d             what is left is more by (32767 divisors' tops)
        ldw     <STMP+2
        stq     <STMP
        ldd     #32767
        muld    <SVH
        comd
        comw
        addw    #1
        adcd    #0
        addw    <STMP+2
        adcd    <STMP
        tfr     w,d
        ldw     #32767
        bra     sg3
* D is what DIVQ left and W the quotient: D * 2^15 - W * low part
sdrem   stw     <STMP2
        clrw
        lsrd
        rorw
        stq     <STMP
        ldd     <STMP2
        muld    <SVL
        comd
        comw
        addw    #1
        adcd    #0
        addw    <STMP+2
        adcd    <STMP
        tsta
        rts
* the divisor added again
sdback  stq     <STMP
        ldd     <SVH
        clrw
        lsrd
        rorw
        addw    <SVL
        adcd    #0
        addw    <STMP+2
        adcd    <STMP
        tsta
        rts

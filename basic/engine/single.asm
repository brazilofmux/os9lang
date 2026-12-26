* SINGLE arithmetic for the 6309 in native mode.
*
* In memory a SINGLE is IEEE's, 4 bytes. On the stack it has 6:
*   0  the sign in bit 15, and the exponent + SBIAS; 0 if the number is 0
*   2  the mantissa, 32 bits, bit 31 set
* The mantissa's bit 0 is also set if bits below it were lost. That makes one
* operation on numbers from memory, stored, round as if it had been exact.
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
sl0     clrd                    (numbers without a leading 1 are 0)
        std     ,s
        std     2,s
        pshs    d
        jmp     [SRET]

* pop into the SINGLE at X, rounded; carry if it is too large
sstore  puls    d
        std     <SRET
        ldd     ,s
        beq     ss0
        std     <SEXP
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
        lda     #$80            all ones went over
        inc     <SEXP+1
        bne     ss2
        inc     <SEXP
ss2     ste     3,x
        stb     2,x
        anda    #$7F
        sta     1,x
        ldd     <SEXP
        anda    #$7F
        subd    #$2000          the exponent as memory has it
        ble     ssz             too small: 0
        cmpd    #255
        bge     ssv
        lda     <SEXP           B: e; its lowest bit goes on
        asla                    the sign in carry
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
ss0     equ     *
ssz     clrd
        std     ,x
        std     2,x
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
sa3     clrd                    only something is left of it
        ldw     #1
        bra     sa5
sa4     ldq     2,y
sa5     tst     <SDIF
        bmi     sa7
* the sum of the mantissas
        addw    4,x
        adcd    2,x
        bcc     sa6
        rord
        rorw
        stq     8,s
        bcc     sa5a
        oim     #1;11,s
sa5a    equ     *
        ldd     ,x
        incd
        std     6,s
        leas    6,s
        ldy     <SIP
        jmp     [SRET]
sa6     stq     8,s
        ldd     ,x
        std     6,s
        leas    6,s
        ldy     <SIP
        jmp     [SRET]
* the difference: the larger less this
sa7     stq     <STMP
        ldy     ,x
        sty     <SEXP
        ldq     2,x
        subw    <STMP+2
        sbcd    <STMP
        bcc     sa8
        comd                    it was larger after all
        comw
        addw    #1
        adcd    #0
        com     <SEXP           (bit 7 is what counts)
        pshs    d
        lda     <SEXP
        anda    #$80
        sta     <SEXP
        ldd     ,x
        anda    #$7F
        ora     <SEXP
        std     <SEXP
        puls    d
sa8     bsr     snorm
        stq     8,s
        ldd     <SEXP
        std     6,s
        leas    6,s
        ldy     <SIP
        jmp     [SRET]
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

* Y's mantissa shifted right by B, below 32; bit 0 also has what is lost
sshift  stb     <SCNT
        clr     <SLOST
        ldq     2,y
        tim     #16;<SCNT
        beq     sh1
        tstw
        beq     sh0
        inc     <SLOST
sh0     tfr     d,w
        clrd
sh1     tim     #8;<SCNT
        beq     sh3
        tstf
        beq     sh2
        inc     <SLOST
sh2     tfr     e,f
        tfr     b,e
        tfr     a,b
        clra
sh3     aim     #7;<SCNT
        beq     sh5
        clr     <SBITS
sh4     lsrd
        rorw
        ror     <SBITS          (at most 7 of them)
        dec     <SCNT
        bne     sh4
        tst     <SBITS
        bne     sh6
sh5     tst     <SLOST
        beq     sh9
sh6     stw     <STMP
        oim     #1;<STMP+1
        ldw     <STMP
sh9     rts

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
sm6     stq     8,s
        ldx     <SLOW
        bne     sm7
        tst     <SLOST
        beq     sm8
sm7     oim     #1;11,s
sm8     ldd     <SEXP
        ora     <SDIF
        std     6,s
        leas    6,s
        jmp     [SRET]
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
        divq    <SVH
        stw     <SQ1
        lbsr     sdrem
        bpl     sd2
        ldx     <SQ1
sd1     leax    -1,x
        lbsr     sdback
        bmi     sd1
        stx     <SQ1
sd2     tfr     d,x             the next 15 bits
        stw     <STMP+2
        divq    <SVH
        bvs     sd6
        tstw                    (32768 itself: no matter if V tells it)
        bmi     sd6
sd3     stw     <SQ2
        lbsr     sdrem
        bpl     sd5
        ldx     <SQ2
sd4     leax    -1,x
        lbsr     sdback
        bmi     sd4
        stx     <SQ2
sd5     clr     <SLOST
        tstd
        bne     sd5a
        tstw
        beq     sd5b
sd5a    inc     <SLOST
sd5b    ldd     <SQ1
        ldw     <SQ2
        addr    w,w
        ldx     <SEXP
sd7     leax    -1,x
        addr    w,w
        rold
        bpl     sd7
        stq     8,s
        tst     <SLOST
        beq     sd8
        oim     #1;11,s
sd8     equ     *
        tfr     x,d
        ora     <SDIF
        std     6,s
        leas    6,s
        andcc   #$FE
        jmp     [SRET]
* the quotient would not fit in 15 bits and a sign: it is the largest
sd6     tfr     x,d             what is left is more by (32767 divisors' tops)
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
        bra     sd3
sd0     leas    6,s
        andcc   #$FE
        jmp     [SRET]
sdz     leas    6,s
        orcc    #1
        jmp     [SRET]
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

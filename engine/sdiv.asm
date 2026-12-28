* part of single.asm: SINGLE's division
* carry if the divisor is 0
sdiv    puls    d               9: gives c
        std     <SRET
        ldw     ,s
        lbeq     sdz
        ldd     6,s
        lbeq     sdv0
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
        lbeq     sdv0a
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
        beq     sdv2
        lsla
        lsla
        clrb
        addd    <STMP
        std     <STMP
sdv2    lda     5,s
        anda    #3
        beq     sdv4
        sta     <SCNT
        ldd     <SQ1
        ldw     <SQ2
        addr    w,w
        lsrd
        rorw
        lsrd
        rorw                    half the quotient
        tim     #2;<SCNT
        beq     sdv3
        lbsr     sdless
sdv3    lsrd
        rorw
        tim     #1;<SCNT
        beq     sdv4
        lbsr     sdless
sdv4    ldq     <STMP
        tsta
        bpl     sdv5
        lbsr     sdback          the last bit of the quotient was too much
        stq     <STMP
        ldx     <SQ2
        leax    -1,x
        bra     sdv4a
sdv5    lbsr     sdcmp           or too little
        blo     sdv6
        subw    <STMP2+4
        sbcd    <STMP2+2
        stq     <STMP
        ldx     <SQ2
        leax    1,x
sdv4a   stx     <SQ2            (-1 and 32768 are put right by the sum below)
        bra     sdv4
sdv6    clr     <SLOST
        lbsr     sdig            15 more, under it
        tstd
        bne     sdv6a
        tstw
        beq     sdv6b
sdv6a   inc     <SLOST
sdv6b   ldw     <STMP2
        addr    w,w
        stw     <SLOW
        ldd     <SQ2            quotient * 2
        lsld
        tfr     d,w
        ldd     <SQ1
        bcc     sdv6d
        tim     #$40;<SQ2       bit 15 is set: -1, or 32768
        beq     sdv6c
        decd
        bra     sdv6d
sdv6c   incd
sdv6d   asl     <SLOW+1
        rol     <SLOW
        bcc     sdv6e
        incw
sdv6e   ldx     <SEXP
sdv7    leax    -1,x
        asl     <SLOW+1
        rol     <SLOW
        rolw
        rold
        bpl     sdv7
        stx     <SEXP
        tst     <SLOW+1
        beq     sdv8
        inc     <SLOST
sdv8    lbsr    sround
        stq     8,s
        ldd     <SEXP
        ora     <SDIF
        std     6,s
        leas    6,s
        andcc   #$FE
        jmp     [SRET]
sdv0a   clrd
        std     6,s
        std     8,s
        std     10,s
sdv0    leas    6,s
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

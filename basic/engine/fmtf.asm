* part of fops.asm: a SINGLE as text
BIG     equ     WORK            the number: 16 bytes before the point and 24 after
DEND    equ     WORK+84         its digits: whole ones end here, others follow
OUTS    equ     WORK+100        the characters
* the SINGLE on the stack as text: WLEN characters at X
fmtf    puls    d
        std     <KRET
        ldx     #FTMP
        lbsr    sstore
        bcs     rtovf
        lbsr    fpush
        ldd     ,s
        bne     pf0
        leas    6,s
        ldx     <KRET
        pshs    x
        lbra    fmti
pf0     stu     <USAV
        sta     <NEG
        ldx     #BIG
        clrd
        clrw
        ldb     #10
        stb     <SCNT
        clrb
pf1     stq     ,x
        leax    4,x
        dec     <SCNT
        bne     pf1
        ldd     ,s
        anda    #$7F
        subd    #SBIAS
        sta     <DPT            minus if there is nothing before the point
        subd    #127
        negd                    the place of the first bit
        stb     <SCNT           (up to 276)
        aim     #7;<SCNT
        lsrd
        lsrb
        lsrb
        ldx     #BIG
        abx
        stx     <PX
        clr     <SBITS
        ldq     2,s
        tst     <SCNT
        beq     pf3
pf2     lsrd
        rorw
        ror     <SBITS
        dec     <SCNT
        bne     pf2
pf3     stq     ,x
        lda     <SBITS
        sta     4,x
        leas    6,s
        tfr     x,d             the end, to a whole word
        addd    #6
        andb    #$FE
        std     <PEND
* digits before the point, four at a time from the last
        ldu     #DEND
        tst     <DPT
        bmi     pf8
pf4     ldx     <PX
        clrd
pf5     tfr     b,e             a byte at a time, so no quotient has a sign
        ldf     ,x
        tfr     a,b
        clra
        divq    #10000
        stf     ,x+
        cmpx    #BIG+16
        blo     pf5
        lbsr     four
        ldx     <PX
pf6     tst     ,x
        bne     pf7
        leax    1,x
        cmpx    #BIG+16
        blo     pf6
        bra     pf7a
pf7     stx     <PX
        bra     pf4
pf7a    lda     ,u
        cmpa    #'0
        bne     pf8
        leau    1,u
        bra     pf7a
pf8     tfr     u,w
        ldd     #DEND
        subr    w,d
        std     <DPT
        ldd     #DEND
        std     <PX             U the first digit, PX after the last
* and after it, till there are 8
pf9     ldd     <PX
        subr    u,d
        cmpd    #8
        bhs     pf15
        clrd
        std     <CY
        ldx     <PEND
pf10    cmpx    #BIG+16
        bls     pf12
        ldd     ,--x
        muld    #10000
        tst     ,x
        bpl     pf11
        addd    #10000
pf11    addw    <CY
        bcc     pf11a
        incd
pf11a   stw     ,x
        std     <CY
        bra     pf10
pf12    pshs    u
        ldu     <PX
        leau    4,u
        ldd     <CY
        bsr     four
        puls    u
        cmpu    <PX
        bne     pf14
        ldb     #4              no digit yet: zeros move the point
pf13    lda     ,u
        cmpa    #'0
        bne     pf14
        leau    1,u
        ldw     <DPT
        decw
        stw     <DPT
        decb
        bne     pf13
        ldu     <PX
        bra     pf9
pf14    ldd     <PX
        addd    #4
        std     <PX
        bra     pf9
* D's four digits before U
four    tfr     d,w
        lda     #4
        sta     <SCNT
fo1     clrd
        divq    #10
        addb    #'0
        stb     ,-u
        dec     <SCNT
        bne     fo1
        rts
* rounded to 7
pf15    lda     7,u
        cmpa    #'5
        blo     pf18
        leax    7,u
pf16    lda     ,-x
        inca
        cmpa    #'9
        bls     pf17
        lda     #'0
        sta     ,x
        cmpr    u,x
        bne     pf16
        lda     #'1             all nines
        ldw     <DPT
        incw
        stw     <DPT
pf17    sta     ,x
pf18    ldb     #7              without zeros at the end
        leax    7,u
pf19    lda     ,-x
        cmpa    #'0
        bne     pf20
        decb
        bne     pf19
pf20    stb     <SCNT           at least 1
        ldy     #OUTS
        lda     #32
        tst     <NEG
        bpl     pf21
        lda     #'-
pf21    sta     ,y+
        ldd     <DPT
        cmpd    #7
        bgt     pfe
        ldb     <SCNT
        clra
        subd    <DPT
        cmpd    #7
        bgt     pfe
        ldd     <DPT
        bgt     pf24
        lda     #'.
        sta     ,y+
pf22    tst     <DPT+1          zeros, then the digits
        beq     pf23
        lda     #'0
        sta     ,y+
        inc     <DPT+1
        bra     pf22
pf23    lda     ,u+
        sta     ,y+
        dec     <SCNT
        bne     pf23
        bra     pf29
pf24    lda     #'0             (B: digits before the point)
        tst     <SCNT
        beq     pf25
        lda     ,u+
        dec     <SCNT
pf25    sta     ,y+
        decb
        bne     pf24
        tst     <SCNT
        beq     pf29
        lda     #'.
        sta     ,y+
        bra     pf23
* 1.234567E+08
pfe     lda     ,u+
        sta     ,y+
        dec     <SCNT
        beq     pfe2
        lda     #'.
        sta     ,y+
pfe1    lda     ,u+
        sta     ,y+
        dec     <SCNT
        bne     pfe1
pfe2    lda     #'E
        sta     ,y+
        lda     #'+
        ldw     <DPT
        decw
        bpl     pfe3
        lda     #'-
        comw
        incw
pfe3    sta     ,y+
        clrd
        divq    #10
        addb    #'0
        stb     1,y
        tfr     f,a
        adda    #'0
        sta     ,y++
pf29    lda     #32
        sta     ,y+
        tfr     y,d
        ldx     #OUTS
        subr    x,d
        std     <WLEN
        ldu     <USAV
        jmp     [KRET]

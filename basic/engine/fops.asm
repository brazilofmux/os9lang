* SINGLE in the engine: the instructions, and PRINT. A SINGLE on the stack is as
* single.asm has it, its first word in D
o_ldsg  pshs    d
        ldx     ,y++
        lbsr    sload
        puls    d
        NEXTE
o_stsg  pshs    d
        ldx     ,y++
        lbsr    sstore
        lbcs    ovf
        puls    d
        NEXTE
o_cons  pshs    d               the 4 bytes that follow
        tfr     y,x
        leay    4,y
        lbsr    sload
        puls    d
        NEXTE
o_fadd  pshs    d
        lbsr    sadd
        puls    d
        NEXTE
o_fsub  pshs    d
        lbsr    ssub
        puls    d
        NEXTE
o_fmul  pshs    d
        lbsr    smul
        puls    d
        NEXTE
o_fdiv  tstd
        beq     fdz
        pshs    d
        lbsr    sdiv
        puls    d
        NEXTE
fdz     ldd     4,s             0 / 0 is an overflow, as in QBasic
        lbeq    ovf
        lbra    badzero
o_fneg  tstd
        beq     fn1
        eora    #$80
fn1     NEXT
o_i2f   lbsr    i2fs
        puls    d
        NEXTE
o_i2f2  std     <STMP2          the integer under a SINGLE
        ldq     ,s
        stq     <FR
        ldd     4,s
        leas    6,s
        lbsr    i2fs
        ldq     <FR
        pshsw
        pshs    d
        ldd     <STMP2
        NEXTE
o_f2i   pshs    d
        lbsr    f2int
        NEXTE
o_fcmp  pshs    d
        lbsr     fcmp
        NEXTE
o_ldsi  tfr     d,x             a SINGLE by its address
        lbsr    sload
        puls    d
        NEXTE
o_stsi  pshs    d
        ldx     6,s
        lbsr    sstore
        lbcs    ovf
        leas    2,s
        puls    d
        NEXTE
o_ldsl  pshs    d               a variable in the frame
        ldf     ,y+
        leax    f,u
        lbsr    sload
        puls    d
        NEXTE
o_stsl  pshs    d
        ldf     ,y+
        leax    f,u
        lbsr    sstore
        lbcs    ovf
        puls    d
        NEXTE
* stst: a SINGLE to the address above it
r_stst  puls    x
        lbsr    sstore
        lbcs    ovf
        lbra    rtend
* fpst(step, limit, variable), by their addresses: is it past the limit?
r_fpst  tfr     s,y
        ldx     ,y
        lbsr    sload
        bra     fnx1
* fnxt, the same: on by a step first
r_fnxt  tfr     s,y
        ldx     ,y
        lbsr    sload
        ldx     4,y
        lbsr    sload
        lbsr    sadd
        lbsr    dup6
        ldx     ,y
        lbsr    sstore
        lbcs    ovf
fnx1    lbsr    past
        leas    6,s
        lbra    rtres
o_ftst  leas    4,s             not 0 unless the number is
        NEXT
* integer D pushed as a SINGLE
i2fs    puls    x
        stx     <SRET
        clrw
        tstd
        beq     i2f0
        ldx     #SBIAS+15
        tsta
        bpl     i2f1
        negd
        ldx     #SBIAS+15+$8000
i2f1    tsta
        bne     i2f2
        tfr     b,a
        clrb
        leax    -8,x
i2f2    tsta
        bmi     i2f4
i2f3    leax    -1,x
        lsld
        bpl     i2f3
i2f4    pshsw
        pshs    d
        pshs    x
        jmp     [SRET]
i2f0    pshsw
        pshs    d
        pshs    d
        jmp     [SRET]
* a SINGLE popped: the nearest integer in D, a half to even
f2int   ldd     2,s
        beq     f2i8
        sta     <NEG
        anda    #$7F
        tfr     d,w
        ldd     #SBIAS+15
        subr    w,d
        lbmi    ovf
        cmpd    #17
        bhs     f2i0
        sty     <SIP
        leay    2,s
        lbsr    sshiftj          D the whole part, W the rest
        ldy     <SIP
        tstd
        bmi     f2i5
        cmpw    #$8000
        blo     f2i3
        bhi     f2i2
        bitb    #1
        beq     f2i3
f2i2    incd
        bpl     f2i3
        tst     <NEG            32768 is one too many, -32768 is not
        lbpl    ovf
        bra     f2i8
f2i3    tst     <NEG
        bpl     f2i8
        negd
        bra     f2i8
f2i5    cmpd    #$8000
        lbne    ovf
        tst     <NEG
        lbpl    ovf
        cmpw    #$8000
        lbhi    ovf
        bra     f2i8
f2i0    clrd
f2i8    puls    x
        leas    6,s
        jmp     ,x
* two SINGLEs popped: D is -1, 0 or 1 as the first is below, equal or above
fcmp    puls    x
        lda     6,s
        eora    ,s
        bmi     fc3
        ldd     6,s             one sign: sizes
        cmpd    ,s
        bne     fc1
        ldd     8,s
        cmpd    2,s
        bne     fc1
        ldd     10,s
        cmpd    4,s
        bne     fc1
        clrd
        bra     fc9
fc1     blo     fc2
        tst     ,s
        bmi     fcless
        bra     fcmore
fc2     tst     ,s
        bmi     fcmore
fcless  ldd     #-1
        bra     fc9
fc3     tst     6,s             signs differ
        bmi     fcless
fcmore  ldd     #1
fc9     leas    12,s
        jmp     ,x
* NEXT with SINGLEs: the variable, its limit, the step, the loop's start. The sum
* is held to the limit before it is rounded into the variable
o_nxtf  pshs    d
        ldx     ,y
        lbsr    sload
        ldx     4,y
        lbsr    sload
        lbsr    sadd
        bsr     dup6
        ldx     ,y
        lbsr    sstore
        lbcs    ovf
        bsr     past
        lde     #TAB/256
        tstd
        beq     nxf1
        leay    8,y
        puls    d
        NEXT
nxf1    leay    6,y
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
* is the variable past its limit? The same three
o_pastf pshs    d
        ldx     ,y
        lbsr    sload
        bsr     past
        leay    6,y
        NEXTE
past    puls    d               a SINGLE is on the stack
        std     <FRET
        ldx     2,y
        lbsr    sload
        lbsr     fcmp
        tst     [4,y]           the step's sign
        bpl     pa1
        negd
pa1     tstd
        bgt     pa2
        clrd
        jmp     [FRET]
pa2     ldd     #TRUE
        jmp     [FRET]
dup6    puls    x
        ldq     2,s
        pshsw
        pshs    d
        ldd     4,s
        pshs    d
        jmp     ,x

* ------------------------------------------------- PRINT of a SINGLE
BIG     equ     WORK            the number: 16 bytes before the point and 24 after
DEND    equ     WORK+84         its digits: whole ones end here, others follow
OUTS    equ     WORK+100        the characters
rtovf   ldb     #E.OVF
        lbra    rterr
r_prf   bsr     fmtf
        lbsr    putstr
        lbra    rtend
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
fpush   ldx     #FTMP
        lbra    sload
* TAB(n): to column n, on the next line if that is behind us
r_tab   ldd     ,s
        ble     tb1
        decd
        ldw     <WID
        beq     tb2
        bsr     modw
        bra     tb2
tb1     clrd
tb2     cmpd    <POS
        bhs     tb3
        lbsr    newline
tb3     subd    <POS
tb4     tstd                    D blanks
        beq     tb9
        tfr     d,x
tb5     lda     #32
        lbsr    putcol
        leax    -1,x
        bne     tb5
tb9     lbra    drop2
r_spc   ldd     ,s
        ble     tb9
        ldw     <WID
        beq     tb4
        bsr     modw
        bra     tb4
* D mod W, neither with a sign
modw    cmpr    w,d
        blo     mw1
        subr    w,d
        bra     modw
mw1     rts

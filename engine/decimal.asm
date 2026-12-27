* shared by the reals of Pascal and the DOUBLEs of BASIC: decimal numbers with as many
* digits as it takes, each a byte from DB on, 0.DIGITS times 10 to the DPT
        ifdef   CC
        include dec4.asm
        else
* the last zeros go
dtrim   ldd     <DN
        beq     dt9
        ldx     <DB
        leax    d,x
dt2     tst     ,-x
        bne     dt9
        decd
        bne     dt2
dt9     std     <DN
        rts
* the number times B, to 64, with A added at the last digit
dmul    stb     <MW
        sta     <CY
        ldd     <DN
        beq     dm2
        tfr     d,y
        ldx     <DB
        leax    d,x
dm1     lda     ,-x
        ldb     <MW
        mul
        addb    <CY
        adca    #0
        divd    #10
        stb     <CY
        sta     ,x
        leay    -1,y
        bne     dm1
dm2     ldb     <CY             up to two more in front
        beq     dm9
        clra
        divd    #10
        std     <AW             the units, the tens
        ldw     #1
        tstb
        beq     dm3
        incw
dm3     ldd     <DN
        beq     dm4
        ldx     <DB
        leax    d,x
        leax    -1,x
        tfr     x,d
        addr    w,d
        tfr     d,y
        pshsw
        ldw     <DN
        tfm     x-,y-
        pulsw
dm4     ldx     <DB
        ldd     <AW
        tstb
        beq     dm5
        stb     ,x+
dm5     sta     ,x
        ldd     <DPT
        addr    w,d
        std     <DPT
        ldd     <DN
        addr    w,d
        std     <DN
        cmpd    #DMAX
        bls     dm9
        ldx     <DB             one or two too many
        leax    DMAX,x
        lda     ,x
        ldw     <DN
        cmpw    #DMAX+1
        beq     dm6
        ora     1,x
dm6     ora     <STICKY
        sta     <STICKY
        ldd     #DMAX
        std     <DN
dm9     rts
* the number divided by 256
dshr8   ldy     <DN
        beq     dm9
        pshs    u
        ldx     <DB
        tfr     x,u
        clrb
dr1     lda     #10
        mul
        addb    ,x+
        adca    #0
        bne     dr2
        cmpu    <DB
        beq     dr3
dr2     sta     ,u+
        bra     dr4
dr3     ldw     <DPT            no digit yet
        decw
        stw     <DPT
dr4     leay    -1,y
        bne     dr1
        ldx     <DB
        leax    DMAX,x
dr5     tstb
        beq     dr8
        lda     #10
        mul
        tsta
        bne     dr6
        cmpu    <DB
        bne     dr6
        ldw     <DPT
        decw
        stw     <DPT
        bra     dr5
dr6     pshs    x
        cmpu    ,s++
        bhs     dr7
        sta     ,u+
        bra     dr5
dr7     lda     #1              no more room
        sta     <STICKY
dr8     tfr     u,d
        subd    <DB
        std     <DN
        puls    u
        lbra    dtrim

* the digits of the work number x, not 0
dfrom   equ     *               times 2 to the XE
        ifndef  DEC64
        ldd     <XE
        subd    #1075
        std     <XE
        lda     #7
        else
        lda     #8              (all of its 64 bits can count)
        endc
        sta     <CNT
df1     tst     <XM+7           its last bytes, while they are 0, are left out
        bne     df2
        ldx     #XM+6
        ldy     #XM+7
        ldw     #7
        tfm     x-,y-
        clr     <XM
        ldd     <XE
        addd    #8
        std     <XE
        dec     <CNT
        bra     df1
df2     ldx     #XM+8
        ldb     <CNT
        negb
        leax    b,x
df3     lda     ,x+             half a byte at a time
        pshs    a,x
        lsra
        lsra
        lsra
        lsra
        ldb     #16
        lbsr    dmul
        lda     ,s
        anda    #15
        ldb     #16
        lbsr    dmul
        puls    a,x
        cmpx    #XM+8
        bne     df3
        lbsr    dtrim
* times 2 to the XE
df4     ldd     <XE
        beq     df9
        bmi     df6
        cmpd    #6
        blo     df5
        subd    #6
        std     <XE
        ldd     #64
        lbsr    dmul
        lbsr    dtrim
        bra     df4
df5     bsr    twoto
        clra
        lbsr    dmul
        lbra    dtrim
df6     addd    #8
        bgt     df7
        std     <XE
        lbsr    dshr8
        bra     df4
df7     cmpb    #7              -1 to -7: 7 to 1 up, then 8 down
        bne     df8
        ldd     #2
        lbsr    dmul
        ldb     #6
df8     bsr     twoto
        clra
        lbsr    dmul
        lbsr    dtrim
        lbra    dshr8
df9     rts
* B: 2 to the B
twoto   lda     #1
tw1     decb
        bmi     tw2
        lsla
        bra     tw1
tw2     tfr     a,b
        rts
        endc
* only the first D digits, rounded, a half away from 0; to even for BASIC
dround  tsta
        bpl     do1
        clrd
        std     <DN
        rts
do1     cmpd    <DN
        bhs     df9
        ifdef   DEC64
        ldw     <DN
        subr    d,w             how many go
        endc
        std     <DN
        ldx     <DB
        leax    d,x
        lda     ,x
        cmpa    #5
        lblo    dtrim
        ifdef   DEC64
        bne     do2
        decw                    just half: to even
        bne     do2
        cmpx    <DB
        ifdef   CC
        lbeq    dtrim           (nothing is left: even)
        else
        beq     do2
        endc
        lda     -1,x
        lsra
        lbcc    dtrim
        endc
do2     cmpx    <DB
        beq     do3
        lda     ,-x
        inca
        cmpa    #10
        beq     do2
        sta     ,x+
        tfr     x,d
        subd    <DB
        std     <DN
        rts
do3     lda     #1
        sta     ,x
        ldd     #1
        std     <DN
        ldd     <DPT
        incd
        std     <DPT
        rts

        ifndef  CC
* the decimal number, not 0, as work number x
dreal   ldd     #1021
        std     <XE
dl1     ldd     <DPT            down below 1
        ble     dl2
        lbsr    dshr8
        ldd     <XE
        addd    #8
        std     <XE
        bra     dl1
dl2     beq     dl4             and up to 0.5 or more
        cmpd    #-1
        beq     dl3
        ldb     #6
        bra     dl5
dl3     ldb     #3
        bra     dl5
dl4     lda     [DB]
        cmpa    #5
        bhs     dl6
        ldb     #1
dl5     clra
        tfr     d,w
        pshs    d
        ldd     <XE
        subd    ,s++
        std     <XE
        tfr     w,d             (kept there)
        bsr    twoto2
        bra     dl1
dl6     clrd                    54 bits, 6 at a time
        clrw
        stq     <XM
        stq     <XM+4
        lda     #9
        sta     <CNT
dl7     ldd     #64
        lbsr    dmul
        lbsr    dtrim
        clr     <ANY
dl8     ldd     <DPT            what is before the point
        ble     dl10
        decd
        std     <DPT
        lda     <ANY
        ldb     #10
        mul
        ldw     <DN
        beq     dl9
        decw
        stw     <DN
        ldx     <DB
        addb    ,x+
        stx     <DB
dl9     stb     <ANY
        bra     dl8
dl10    ldy     #XM
        lda     #6
dl11    pshs    a
        andcc   #$FE
        lbsr    shl4
        puls    a
        deca
        bne     dl11
        ldb     <XM+7
        orb     <ANY
        stb     <XM+7
        dec     <CNT
        bne     dl7
        clrd
        ldw     <DN
        beq     dl12
        incb
dl12    tst     <STICKY
        beq     dl13
        ldb     #1
dl13    std     <XM+8
        rts
* the decimal number times 2 to the B
twoto2  lbsr    twoto
        clra
        lbsr    dmul
        lbra    dtrim
        endc

* decimal.asm's work for crun, faster: between it, a number is words of four digits, 0 to 9999, from BP on, BN of them; WP words
* are before the point. They are in a buffer from BB to BE and move in it as they need room
BP      equ     YM
BN      equ     YM+2
WP      equ     YM+4
BK      equ     YM+6
BB      equ     YE
BE      equ     AW
BSIZE   equ     216             in words
BCAP    equ     208             with more, the last ones go before it moves up
bstart  leax    BUF,pcr
        stx     <BB
        leay    2*BSIZE,x
        sty     <BE
        leax    BSIZE,x
        stx     <BP
        clrd
        std     <BN
        std     <WP
        rts
* the words that are 0 at the end go
btrim   ldd     <BN
        beq     bt9
        lsld
        addd    <BP
        tfr     d,x
bt1     ldd     ,--x
        bne     bt9
        ldd     <BN
        decd
        std     <BN
        bne     bt1
bt9     rts
* the number times MW, to 8192, with D added at the last word
bmul    std     <CY
        ldd     <BN
        beq     bm3
        tfr     d,y
        lsld
        addd    <BP
        tfr     d,x
bm1     ldd     ,--x
        muld    <MW
        addw    <CY
        adcd    #0
        divq    #10000
        std     ,x
        stw     <CY
        leay    -1,y
        bne     bm1
bm3     ldd     <CY             one more in front
        beq     bt9
        ldx     <BP
        cmpx    <BB
        bne     bm4
        bsr     bup
        ldd     <CY
bm4     std     ,--x
        stx     <BP
        ldd     <BN
        incd
        std     <BN
        ldd     <WP
        incd
        std     <WP
        rts
* to the end of the buffer; X: BP
bup     ldd     <BN
        cmpd    #BCAP
        bls     bu2
        decd
        std     <BN
        lsld
        addd    <BP
        tfr     d,x
        ldd     ,x
        beq     bup
        lda     #1
        sta     <STICKY
        bra     bup
bu2     lsld
        tfr     d,w
        addd    <BP
        decd
        tfr     d,x
        ldy     <BE
        leay    -1,y
        tfm     x-,y-
        leax    1,y
        stx     <BP
        rts
* the number times 2 to the D
btwo    std     <BK
bw1     ldd     <BK
        beq     bt9
        cmpd    #13
        bls     bw2
        ldd     #13
bw2     pshs    b
        ldd     <BK
        subb    ,s
        sbca    #0
        std     <BK
        ldd     #1
bw3     lsld
        dec     ,s
        bne     bw3
        leas    1,s
        std     <MW
        clrd
        lbsr    bmul
        lbsr    btrim
        bra     bw1
* the number divided by 65536
bdown   ldd     <BN
        lsld
        tfr     d,w
        addd    <BP
        addd    #8              up to four more
        cmpd    <BE
        bls     bd0
        ldx     <BP             to the beginning of the buffer
        ldy     <BB
        sty     <BP
        tfm     x+,y+
bd0     ldy     <BN
        ldx     <BP
        clrd
        std     <CY
bd1     bsr     bstep
        leay    -1,y
        bne     bd1
bd3     ldd     <CY
        beq     bd5
        cmpx    <BE
        bhs     bd4
        clrw
        stw     ,x
        bsr     bstep
        ldd     <BN
        incd
        std     <BN
        bra     bd3
bd4     lda     #1              no more room
        sta     <STICKY
bd5     ldx     <BP             words that are 0 in front go
bd6     ldd     ,x
        bne     bd7
        leax    2,x
        stx     <BP
        ldd     <BN
        decd
        std     <BN
        ldd     <WP
        decd
        std     <WP
        bra     bd6
bd7     lbra    btrim
* a word: with what is left, in CY, before it
bstep   ldd     <CY
        muld    #10000
        addw    ,x
        adcd    #0
        tst     <CY
        bpl     bs1
        addd    #10000          (muld has signs)
bs1     std     ,x++
        stw     <CY
        rts

* the digits of the work number x, not 0, times 2 to the XE; all of its 64 bits can count
dfrom   lbsr    bstart
        lda     #8
        sta     <CNT
        ldx     #XM+8
df1     tst     ,-x             its last bytes, while they are 0, are left out
        bne     df2
        ldd     <XE
        addd    #8
        std     <XE
        dec     <CNT
        bra     df1
df2     ldd     #256
        std     <MW
        ldx     #XM
df3     clra
        ldb     ,x+
        pshs    x
        lbsr    bmul
        puls    x
        dec     <CNT
        bne     df3
        lbsr    btrim
        ldd     <XE
        bpl     df5
        clra                    up to a multiple of 16, then down
        andb    #15
        pshs    d
        lbsr    btwo
        ldd     <XE
        subd    ,s++
        std     <XE
df4     lbsr    bdown
        ldd     <XE
        addd    #16
        std     <XE
        bne     df4
        bra     df6
df5     lbsr    btwo
df6     ldd     <WP             as bytes
        lsld
        lsld
        std     <DPT
        ldx     <BP
        ldy     <DB
        ldw     <BN
df7     ldd     ,x++
        divd    #100
        pshs    a
        bsr     dtwo
        puls    b
        bsr     dtwo
        decw
        bne     df7
        tfr     y,d
        subd    <DB
        std     <DN
        ldx     <DB             up to three 0 in front go
        tfr     x,y
        tst     ,x
        bne     dtrim
df8     ldd     <DPT
        decd
        std     <DPT
        ldd     <DN
        decd
        std     <DN
        leax    1,x
        tst     ,x
        beq     df8
        ldw     <DN
        tfm     x+,y+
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
dtwo    clra
        divd    #10
        stb     ,y+
        sta     ,y+
        rts

* the decimal number, not 0, as work number x, with XG
dreal   lbsr    bstart
        ldd     #1011
        std     <XE
        ldd     <DPT
        addd    #3
        asrd
        asrd
        std     <WP
        lsld
        lsld
        subd    <DPT            how many 0 before the first digit
        negb
        addb    #4
        stb     <CNT
        ldx     <DB
        ldy     <BB
        sty     <BP
        ldw     <DN
dl1     clrd
        std     <CY
dl2     ldd     <CY             times 10
        lsld
        std     <MW
        lsld
        lsld
        addd    <MW
        tstw
        beq     dl3
        addb    ,x+
        adca    #0
        decw
dl3     std     <CY
        dec     <CNT
        bne     dl2
        std     ,y++
        lda     #4
        sta     <CNT
        ldd     <BN
        incd
        std     <BN
        tstw
        bne     dl1
        lbsr    btrim
dl4     ldd     <WP             down below 1
        beq     dl6
        bmi     dl5
        lbsr    bdown
        ldd     <XE
        addd    #16
        std     <XE
        bra     dl4
dl5     ldd     #13             and up to 0.0001 or more
        lbsr    btwo
        ldd     <XE
        subd    #13
        std     <XE
        bra     dl4
dl6     ldd     #256            80 bits, 8 at a time
        std     <MW
        ldx     #XM
dl7     pshs    x
        clrd
        lbsr    bmul
        lbsr    btrim
        puls    x
        clrb
        lda     <WP+1           what is before the point
        beq     dl8
        clr     <WP+1
        ldy     <BP
        ldb     1,y
        leay    2,y
        sty     <BP
        ldw     <BN
        decw
        stw     <BN
dl8     stb     ,x+
        cmpx    #XG+2
        bne     dl7
        ldd     <BN
        orb     <STICKY
        beq     df9
        oim     #1;<XG+1
df9     rts

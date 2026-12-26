* Strings. A string is known by the address of its descriptor: where its characters
* are and how many, 2 bytes each. That is a variable, an element of an array, or one of
* TEMPS, which are a stack: a string in an expression.
* The characters are in the string space, from SBOT to SPTR, each string in a block:
* its size, its owner (the descriptor; 0 if it is free), the characters. A string in an
* expression may also be in the code: a literal.

* a string of D characters, in the next of TEMPS (TDES): X where they go. Q is lost
snew    std     <SLEN
        ldx     <TSP
        cmpx    #TEND
        bhs     complex
        stx     <TDES
        leax    4,x
        stx     <TSP
        std     -2,x
        beq     snx0
        clrw                    nowhere yet, if there is no room
        stw     -4,x
        addd    #4
        bmi     nospace
        std     <T0
        addd    <SPTR
        bcs     snx2
        cmpd    <ARRB
        bhi     snx2
snx1     ldx     <SPTR
        std     <SPTR
        ldd     <SLEN
        std     ,x
        ldd     <TDES
        std     2,x
        leax    4,x
        stx     [TDES]
        rts
snx0     std     -4,x
        rts
snx2     bsr     sgc
        ldd     <T0
        addd    <SPTR
        bcs     nospace
        cmpd    <ARRB
        bls     snx1
nospace ldb     #14
        lbra    rterr
complex ldb     #16
        lbra    rterr
* the string space packed; what a string does not use of its block is given back
sgc     pshs    y,u
        ldx     <SBOT
        tfr     x,u
gc1     cmpx    <SPTR
        bhs     gc9
        ldw     ,x              its size
        ldy     2,x
        beq     gc4
        leax    4,x
        pshsw
        ldw     2,y             its length now
        stw     ,u++
        sty     ,u++
        stu     ,y
        ldd     ,s
        addr    x,d
        std     ,s              the next block
        tstw
        beq     gc2
        cmpr    u,x
        beq     gc3
        tfm     x+,u+
        bra     gc2
gc3     addr    w,u
gc2     puls    x
        bra     gc1
gc4     addr    w,x
        leax    4,x
        bra     gc1
gc9     stu     <SPTR
        puls    y,u,pc
* the string of descriptor X is not needed: its block is free
sfree   ldd     ,x
        cmpd    <SBOT
        bls     sf9
        cmpd    <SPTR
        bhs     sf9
        tfr     d,x
        clrd
        std     -2,x
        ldd     -4,x
        addr    x,d
        cmpd    <SPTR
        bne     sf9
        leax    -4,x            the last one
        stx     <SPTR
sf9     rts
* X has been used: no more, if it is one of TEMPS
spop    cmpx    #TEMPS
        blo     sf9
        cmpx    #TEND
        bhs     sf9
        stx     <TSP
        bra     sfree
* the string last made is the result, its operands popped: D its descriptor
sresult ldx     <TSP
        cmpx    <TDES
        beq     sr8
        blo     sr1
        ldd     <TDES           (nothing was popped)
        rts
sr1     ldy     <TDES
        ldq     ,y
        stq     ,x
        tstd
        beq     sr8
        tfr     d,y
        cmpd    <SBOT
        bls     sr8
        cmpd    <SPTR
        bhs     sr8
        stx     -2,y
sr8     tfr     x,d
        leax    4,x
        stx     <TSP
        rts
* a literal: its length and characters follow
o_lits  pshs    d
        ldx     <TSP
        cmpx    #TEND
        lbhs    complex
        ldb     ,y+
        clra
        std     2,x
        sty     ,x
        leay    d,y
        tfr     x,d
        leax    4,x
        stx     <TSP
        NEXT
* sasg(to, from): the string becomes to's
r_sasg  ldx     ,s
        cmpx    2,s
        lbeq    sa_9
        ldd     2,x
        beq     sa_0
        cmpx    #TEMPS
        blo     sa_3
        cmpx    #TEND
        bhs     sa_3
        ldd     ,x
        cmpd    <SBOT
        blo     sa_3
        cmpd    <SPTR
        bhs     sa_3
* it is in an expression: only its owner changes
        stx     <TSP
        ldy     2,x
sa_1    pshs    d,y
        ldx     6,s
        lbsr    sfree
        puls    d,y
        ldx     2,s
        std     ,x
        sty     2,x
        tfr     d,y
        stx     -2,y
        bra     sa_9
* a copy: over the old string, if there is room (its size is before it)
sa_3    ldy     2,s
        ldw     2,x
        ldx     ,y
        beq     sa_4
        cmpx    <SPTR           (one of FIELD's has its characters in the record)
        bhs     sa_4
        ldd     -4,x
        cmpr    w,d
        blo     sa_4
        stw     2,y
        ldy     ,y
        ldx     ,s
        ldx     ,x
        tfm     x+,y+
        ldx     ,s
        lbsr    spop
        bra     sa_9
sa_4    tfr     w,d
        lbsr    snew
        tfr     x,y
        ldx     ,s
        ldw     2,x
        ldx     ,x
        tfm     x+,y+
        ldx     ,s
        lbsr    spop            (what it owned is no temporary's block)
        ldx     <TDES           (it is above what was popped)
        ldd     ,x
        ldy     <SLEN
        cmpx    <TSP
        bhs     sa_1
        stx     <TSP
        bra     sa_1
* empty
sa_0    lbsr    spop
        ldx     2,s
        lbsr    sfree
        ldx     2,s
        clrd
        std     ,x
        std     2,x
sa_9    lbra    drop4
* scat(a, b): one after the other
r_scat  ldx     2,s
        ldy     ,s
        ldd     2,x
        addd    2,y
        bmi     nospac1
        lbsr    snew
        tfr     x,y
        ldx     2,s
        ldw     2,x
        ldx     ,x
        tfm     x+,y+
        ldx     ,s
        ldw     2,x
        ldx     ,x
        tfm     x+,y+
        ldx     ,s
        lbsr    spop
        ldx     2,s
        lbsr    spop
sret4   leas    4,s
        lbsr    sresult
        lbra    rtres
nospac1 lbra    nospace
* scmp(a, b): -1, 0 or 1
r_scmp  ldx     2,s
        ldy     ,s
        ldw     2,x
        cmpw    2,y
        bls     sc1
        ldw     2,y
sc1     ldx     ,x
        ldy     ,y
        tstw
        beq     sc3
sc2     lda     ,x+
        cmpa    ,y+
        bne     sc4
        decw
        bne     sc2
sc3     ldx     2,s             alike so far: the shorter is less
        ldy     ,s
        ldd     2,x
        cmpd    2,y
sc4     beq     sc5
        blo     sc6
        ldw     #1
        bra     sc7
sc5     clrw
        bra     sc7
sc6     ldw     #-1
sc7     pshsw
        ldx     2,s
        lbsr    spop
        ldx     4,s
        lbsr    spop
        puls    d
        leas    4,s
        lbra    rtres
* prs(s)
r_prs   ldx     ,s
        ldd     2,x
        std     <WLEN
        ldx     ,x
        lbsr    putstr
        ldx     ,s
        lbsr    spop
        lbra    drop2
* sfre(s): a procedure's string is given back
r_sfre  ldx     ,s
        lbsr    sfree
        lbra    drop2
* smov(s): what a variable has becomes a string in an expression
r_smov  puls    x
        ldy     <TSP
        cmpy    #TEND
        lbhs    complex
        ldq     ,x
        stq     ,y
        tstd
        beq     smv1
        cmpd    <SPTR
        bhs     smv1
        pshs    y
        tfr     d,y
        puls    d
        std     -2,y
        tfr     d,y
smv1    clrd
        std     ,x
        std     2,x
        tfr     y,d
        leay    4,y
        sty     <TSP
        lbra    rtres
* literals that wait in an expression go from the code to the string space: the page
* may not stay
r_fixs  ldy     #TEMPS
fx1     cmpy    <TSP
        bhs     fx9
        ldd     ,y
        cmpd    <STOP
        blo     fx3
        ldd     2,y
        beq     fx3
        pshs    y
        lbsr    snew
        ldy     ,s
        ldw     2,y
        ldy     ,y
        pshs    x
        tfm     y+,x+
        puls    x
        puls    y
        stx     ,y
        sty     -2,x
        ldx     <TDES
        stx     <TSP
fx3     leay    4,y
        bra     fx1
fx9     lbra    rtend

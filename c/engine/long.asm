* C's instructions in the second table: longs. The high word is in D, the low one under it
* (the number is 3 times the instruction's, and a signed byte: those from 43 on are before lops)
        ifdef   M6809
o_lop   stb     <T9
        ldb     ,y+
        stb     <W9+1           (o_dop wants it)
        leax    lops,pcr
        leax    b,x
        ldb     <T9
        jmp     ,x              9: go
        else
o_lop   ldf     ,y+
        leax    lops,pcr
        jmp     f,x
        endc
lops2   include lops2.inc
l_lld   tfr     d,x
        ldq     ,x
        pshsw
        NEXTE
l_lsa   tfr     d,x
        puls    d
        pulsw
        stq     ,x
        puls    d
        NEXTE
l_lsti  pulsw
        puls    x
        stq     ,x
        puls    d
        NEXTE
        zmb     lops2+127-*
lops    equ     *
        include lops.inc

l_ltei  pulsw
        puls    x
        stq     ,x
        pshsw
        NEXTE
l_ldup  ldx     ,s
        pshs    d
        pshs    x
        NEXT

l_ladd  ldw     ,s++
        addw    2,s
        adcd    ,s++
        stw     ,s
        NEXTE
l_lsub  std     <T0
        puls    x
        stx     <T1
        ldq     ,s
        subw    <T1
        sbcd    <T0
        leas    2,s
        stw     ,s
        NEXTE
l_land  std     <T0
        puls    d
        andd    2,s
        std     2,s
        ldd     <T0
        andd    ,s++
        NEXT
l_lor   std     <T0
        puls    d
        ord     2,s
        std     2,s
        ldd     <T0
        ord     ,s++
        NEXT
l_lxor  std     <T0
        puls    d
        eord    2,s
        std     2,s
        ldd     <T0
        eord    ,s++
        NEXT
l_lcom  com     ,s
        com     1,s
        comd
        NEXT
l_lneg  ldw     ,s
        bsr     negq
        stw     ,s
        NEXTE
negq    comd
        comw
        addw    #1
        adcd    #0
        rts
* a shift: how far is on top
l_lshl  bsr     shift
        beq     ls9
ls1     addr    w,w
        rold
        leax    -1,x
        bne     ls1
ls9     stw     ,s
        NEXTE
l_lshru bsr     shift
        beq     ls9
ls2     lsrd
        rorw
        leax    -1,x
        bne     ls2
        bra     ls9
l_lshr  bsr     shift
        beq     ls9
ls3     asrd
        rorw
        leax    -1,x
        bne     ls3
        bra     ls9
shift   andd    #63
        std     <T0
        ldd     2,s
        ldw     4,s
        ldx     ,s              our own return
        leas    4,s
        stx     <T1
        ldx     <T0             (this says whether it is 0)
        jmp     [T1]
l_lcmp  bsr     cmpq
        beq     lc0
        blt     lcm
lcp     ldd     #1
        NEXTE
l_lcmpu bsr     cmpq
        beq     lc0
        bhi     lcp
lcm     ldd     #-1
        NEXTE
lc0     clrd
        NEXTE
* the flags of two longs compared
cmpq    puls    x
        std     <T0
        ldd     ,s++
        std     <T1
        ldd     ,s++
        ldw     ,s++
        cmpd    <T0
        bne     cq9
        cmpw    <T1
        beq     cq9
        bhi     cqh             the low words have no sign: make it one that has
        ldd     #1
        cmpd    #2
cq9     jmp     ,x
cqh     ldd     #2
        cmpd    #1
        jmp     ,x
l_ltst  ord     ,s++
        NEXT
l_i2l   pshs    d
        tfr     d,w
        sexw
        NEXTE
* D is b's high word; b's low one, then a on the stack
l_lmul  muld    4,s             b high * a low
        stw     <T0
        ldd     ,s
        muld    2,s             b low * a high
        addw    <T0
        stw     <T0
        ldd     ,s
        muld    4,s             both low, as if they had no sign
        tst     ,s
        bpl     lm1
        addd    4,s
lm1     tst     4,s
        bpl     lm2
        addd    ,s
lm2     addd    <T0
        leas    4,s
        bra     lq9
LB      equ     NUM             what it is divided by
LA      equ     NUM+4           what is divided, then the result
l_ldivu bsr     divide
quot    ldq     <LA
lq9     stw     ,s
        NEXTE
l_lmodu bsr     divide
        bra     lq9
l_ldiv  bsr     signs
        lda     <NEG2
        eora    <NEG2+1
        bpl     quot
        ldq     <LA
        lbsr    negq
        bra     lq9
l_lmod  bsr     signs
        tst     <NEG2           it has the sign of what is divided
        bpl     lr1
        lbsr    negq
lr1     bra     lq9
* a and b taken, a's low word left for the result; divided without signs: what is left in Q
divide  puls    x
        stx     <T2
        lbsr    take
        bra     dv0
signs   puls    x
        stx     <T2
        lbsr    take
        lda     <LA
        ldb     <LB
        std     <NEG2
        bita    #$80
        beq     sg1
        ldq     <LA
        lbsr    negq
        stq     <LA
sg1     tst     <LB
        bpl     dv0
        ldq     <LB
        lbsr    negq
        stq     <LB
dv0     ldd     <LB
        bne     dv2
        lda     <LB+2
        bmi     dv2
        clrd                    a small b: two divisions of the machine's
        ldw     <LA
        divq    <LB+2
        stw     <LA
        ldw     <LA+2
        divq    <LB+2
        stw     <LA+2
        tfr     d,w
        clrd
        jmp     [T2]
dv2     clrd                    a bit at a time
        clrw
        ldx     #32
dv3     asl     <LA+3
        rol     <LA+2
        rol     <LA+1
        rol     <LA
        rolw
        rold
        bcs     dv5
        subw    <LB+2
        sbcd    <LB
        bcc     dv4
        addw    <LB+2
        adcd    <LB
        bra     dv6
dv5     subw    <LB+2
        sbcd    <LB
dv4     inc     <LA+3
dv6     leax    -1,x
        bne     dv3
        jmp     [T2]
take    puls    x
        std     <LB
        ldd     ,s++
        std     <LB+2
        ord     <LB
        lbeq    badzero
        ldq     ,s
        stq     <LA
        leas    2,s
        jmp     ,x
* D bytes from the address under it onto the stack
l_push  puls    x
        tfr     d,w
        tfr     s,d
        subr    w,d
        cmpd    <HLIM
        lblo    stkovf
        tfr     d,s
        ifdef   M6809
        pshs    y
        tfr     d,y
        lbsr    tfm_xpyp
        puls    y
        else
        tfm     x+,d+
        endc
        puls    d
        NEXTE
* what stops if a result does not fit
o_rng   subd    ,y++
        cmpd    ,y++
        bhs     l_erng
        NEXT
l_erng  ldb     #E.RNG
        bra     er1
l_mulv  muld    ,s++
        tstw
        bpl     mv1             the high word must be the sign
        incd
mv1     tstd
        bne     l_eovf
        tfr     w,d
        NEXTE
l_subv  tfr     d,w
        puls    d
        subr    w,d
        bvs     l_eovf
        NEXTE
l_negv  negd
        bra     av1
l_addv  addd    ,s++
av1     bvs     l_eovf
        NEXT
l_eovf  ldb     #E.INT
er1     lbra    operr

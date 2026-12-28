* C's instructions: whole numbers. Nothing is checked but a division by 0
* a pointer that is used (cc -g): below $0200 is what is ours, from HTOP to S nothing
o_chk   cmpa    #2
        blo     ck1
        cmpd    <HTOP
        blo     ck2
        cmpr    s,d
        blo     ck1
        cmpd    <STOP
        blo     ck2
ck1     ldb     #E.PTR
        lbra    operr
ck2     NEXT
o_dup   pshs    d
        NEXT
o_drop  puls    d
        NEXT
o_swp   ldx     ,s
        std     ,s
        tfr     x,d
        NEXT
o_adiw  addd    ,y++
        NEXT
o_addp  addd    ,s++
        NEXT
o_adl   ldx     ,y++            D and the address of a local variable
        leax    d,x
        tfr     u,d
        leax    d,x
        tfr     x,d
        NEXT
o_ixg2  lsld
        addd    ,y++
        NEXT
o_addl  ldf     ,y+
        addd    f,u
        NEXT
o_subl  ldf     ,y+
        subd    f,u
        NEXT
o_sub   subd    ,s++
        negd
        NEXT
        ifdef   M6809
o_mul   std     <T9             (only the low 16 bits)
        lda     1,s
        mul
        std     <W9
        lda     1,s
        ldb     <T9
        mul
        addb    <W9
        stb     <W9
        lda     ,s++
        ldb     <T9+1
        mul
        addb    <W9
        tfr     b,a
        ldb     <W9+1
        NEXT
        else
o_mul   muld    ,s++
        tfr     w,d
        NEXTE
        endc
o_div   bsr     sgdiv
        tfr     w,d
        NEXTE
o_mod   bsr     sgdiv
        NEXTE
* (-32768 / -1 is -32768, what is left 0)
sgdiv    puls    x
        std     <T0
        beq     zero
        ifdef   M6809
        lda     ,s              the signs: of what is left, of the quotient
        sta     <NEG2
        eora    <T0
        sta     <NEG2+1
        ldd     <T0
        bpl     sv1
        negd
        std     <T0
sv1     ldd     ,s++
        bpl     sv2
        negd
sv2     std     <W9
        clrd
        divq    <T0             (32768 by 1, too)
        tst     <NEG2
        bpl     sv3
        negd
sv3     tst     <NEG2+1
        bpl     sv4
        pshs    d
        ldd     <W9
        negd
        std     <W9
        puls    d
sv4     jmp     ,x
        else
        ldw     ,s++
        sexw
        divq    <T0
        jmp     ,x
        endc
zero    lbra    badzero
o_divu  bsr     udiv
        tfr     w,d
        NEXTE
o_modu  bsr     udiv
        NEXTE
udiv    puls    x
        std     <T0
        beq     zero
        bmi     ud1
        ldw     ,s++            (the quotient has 16 bits even if they are not a
        clrd                    signed number's: then only V is set)
        divq    <T0
        jmp     ,x
ud1     ldd     ,s++            by 32768 or more: 0 or 1
        clrw
        cmpd    <T0
        blo     ud2
        subd    <T0
        incw
ud2     jmp     ,x
o_neg   negd
        NEXT
o_com   comd
        NEXT
o_and   andd    ,s++
        NEXT
o_andi  andd    ,y++
        NEXT
o_or    ord     ,s++
        NEXT
o_xor   eord    ,s++
        NEXT
o_lsl1  lsld
        NEXT
o_shl   tfr     b,f
        puls    d
        tstf
        beq     sf9
sf1     lsld
        decf
        bne     sf1
sf9     NEXT
o_shr   tfr     b,f
        puls    d
        tstf
        beq     sf9
sf2     asrd
        decf
        bne     sf2
        NEXT
o_shru  tfr     b,f
        puls    d
        tstf
        beq     sf9
sf3     lsrd
        decf
        bne     sf3
        NEXT
o_sxt   sex
        NEXT
o_zxt   clra
        NEXT
o_not   tstd
        beq     true
        clrd
        NEXT
true    ldd     #1
        NEXT
* the variable at D changed
o_pinc  tfr     d,x
        ldd     ,x
        ldw     ,y++
        addr    d,w
        stw     ,x
        NEXTE
o_incm  tfr     d,x
        ldd     ,x
        addd    ,y++
        std     ,x
        NEXT
o_pincc tfr     d,x
        ldb     ,x
        lda     1,y
        leay    2,y
        addr    b,a
        sta     ,x
        sex
        NEXT
o_incmc tfr     d,x
        ldb     ,x
        addb    1,y
        leay    2,y
        stb     ,x
        sex
        NEXT

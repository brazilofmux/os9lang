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
o_mul   muld    ,s++
        tfr     w,d
        NEXTE
o_div   bsr     sgdiv
        tfr     w,d
        NEXTE
o_mod   bsr     sgdiv
        NEXTE
* (-32768 / -1 is -32768, what is left 0)
sgdiv    puls    x
        std     <T0
        beq     zero
        ldw     ,s++
        sexw
        divq    <T0
        jmp     ,x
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

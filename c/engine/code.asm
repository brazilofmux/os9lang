* C's instructions: loads and stores, jumps, calls
o_c0    pshs    d
        clrd
        NEXT
o_c1    pshs    d
        ldd     #1
        NEXT
o_conb  pshs    d
        ldb     ,y+
        clra
        NEXT
o_conw  pshs    d
        ldd     ,y++
        NEXT
o_ldl   pshs    d
        ldf     ,y+
        ldd     f,u
        NEXT
o_ldlw  pshs    d
        ldd     ,y++
        ldd     d,u
        NEXT
o_stl   ldf     ,y+
        std     f,u
        puls    d
        NEXT
o_stlw  ldw     ,y++
        std     w,u
        puls    d
        NEXTE
o_tel   ldf     ,y+             store and keep
        std     f,u
        NEXT
o_lal   pshs    d
        ldb     ,y+
        leax    b,u
        tfr     x,d
        NEXT
o_lalw  pshs    d
        tfr     u,d
        addd    ,y++
        NEXT
o_ldg   pshs    d
        ldd     [,y++]
        NEXT
o_stg   std     [,y++]
        puls    d
        NEXT
o_teg   std     [,y++]
        NEXT
o_ldlc  pshs    d
        ldf     ,y+
        ldb     f,u
        sex
        NEXT
o_stlc  ldf     ,y+
        stb     f,u
        puls    d
        NEXT
o_ldgc  pshs    d
        ldb     [,y++]
        sex
        NEXT
o_stgc  stb     [,y++]
        puls    d
        NEXT
o_ldc   tfr     d,x
        ldb     ,x
        sex
        NEXT
o_ldu   tfr     d,x
        clra
        ldb     ,x
        NEXT
o_ldi   tfr     d,x
        ldd     ,x
        NEXT
o_ldo   tfr     d,x
        ldb     ,y+
        abx
        ldd     ,x
        NEXT
o_sti   std     [,s++]
        puls    d
        NEXT
o_stc   stb     [,s++]
        puls    d
        NEXT
o_tei   std     [,s++]          the same, and the value stays
        NEXT
o_tec   stb     [,s++]
        NEXT
o_sai   tfr     d,x
        puls    d
        std     ,x
        puls    d
        NEXT
o_sao   tfr     d,x
        ldb     ,y+
        abx
        puls    d
        std     ,x
        puls    d
        NEXT
o_sac   tfr     d,x
        puls    d
        stb     ,x
        puls    d
        NEXT
o_mov   tfr     d,x             copy: from D, to the address under it
        puls    d
        ifdef   M6809
        pshs    d
        ldd     ,y++
        std     <W9
        sty     <IPSAV
        puls    y
        lbsr    tfm_xpyp
        ldy     <IPSAV
        else
        ldw     ,y++
        tfm     x+,d+
        endc
        puls    d
        NEXTE
* made of several
o_inl   ldf     ,y+
        leax    f,u
        inc     1,x
        bne     inl1
        inc     ,x
inl1    NEXT
o_incl  ldf     ,y+
        leax    f,u
        bra     inc1
o_incg  ldx     ,y++
inc1    ldw     ,x
        addw    ,y++
        stw     ,x
        NEXTE
o_sil   ldf     ,y+
        leax    f,u
        ldw     ,y++
        stw     ,x
        NEXTE
o_sig   ldx     ,y++
        ldw     ,y++
        stw     ,x
        NEXTE
o_mvl   ldf     ,y+
        ldx     f,u
        ldf     ,y+
        stx     f,u
        NEXT
o_ldl2  pshs    d
        ldf     ,y+
        ldx     f,u
        ldf     ,y+
        ldd     f,u
        pshs    x
        NEXT
o_lxc   pshs    d
        ldf     ,y+
        ldd     f,u
        ldx     ,y++
        ldb     d,x
        sex
        NEXT
o_lx2   pshs    d
        ldf     ,y+
        ldd     f,u
        lsld
        ldx     ,y++
        ldd     d,x
        NEXT
        ifdef   M6809
o_sxc   stb     <T9
        ldb     ,y+
        ldx     b,u
        ldd     ,y++
        leax    d,x
        ldb     <T9
        stb     ,x
        puls    d
        NEXT
o_sx2   std     <T9
        ldb     ,y+
        ldd     b,u
        lslb
        rola
        addd    ,y++
        tfr     d,x
        ldd     <T9
        std     ,x
        puls    d
        NEXT
        else
o_sxc   ldf     ,y+
        ldx     f,u
        ldw     ,y++
        stb     w,x
        puls    d
        NEXTE
o_sx2   ldf     ,y+
        ldx     f,u
        ldw     ,y++
        addr    x,w
        std     w,x
        puls    d
        NEXTE
        endc
o_ldcp  pshs    d
        ldf     ,y+
        ldx     f,u
        ldb     ,x+
        stx     f,u
        sex
        NEXT
o_stcp  ldf     ,y+
        ldx     f,u
        stb     ,x+
        stx     f,u
        puls    d
        NEXT
o_ldip  pshs    d
        ldf     ,y+
        ldx     f,u
        ldd     ,x++
        stx     f,u
        NEXT
o_ldcv  pshs    d
        ldf     ,y+
        ldb     [f,u]
        sex
        NEXT
o_ldpv  pshs    d
        ldf     ,y+
        ldd     [f,u]
        NEXT
o_ldov  pshs    d
        ldf     ,y+
        ldx     f,u
        ldb     ,y+
        abx
        ldd     ,x
        NEXT
        ifdef   M6809
o_avl   std     <T9
        ldb     ,y+
        ldd     b,u
        std     <T8
        ldb     ,y+
        leax    b,u
        ldd     ,x
        addd    <T8
        std     ,x
        ldd     <T9
        NEXT
o_zxc   std     <T9
        ldb     ,y+
        ldx     b,u
        ldd     ,y++
        clr     d,x
        ldd     <T9
        NEXT
o_zx2   std     <T9
        ldb     ,y+
        ldd     b,u
        lslb
        rola
        addd    ,y++
        tfr     d,x
        clr     ,x
        clr     1,x
        ldd     <T9
        NEXT
        else
o_avl   ldf     ,y+
        ldx     f,u
        ldf     ,y+
        exg     x,d
        addd    f,u
        std     f,u
        tfr     x,d
        NEXT
o_zxc   ldf     ,y+
        ldx     f,u
        ldw     ,y++
        clr     w,x
        NEXTE
o_zx2   ldf     ,y+
        ldx     f,u
        ldw     ,y++
        addr    x,w
        clr     w,x
        leax    1,x
        clr     w,x
        NEXTE
        endc

* jumps: from the operand's own address, a byte; or it is 0, and a word follows
jfar    ldd     1,y             (D is free here)
        leay    1,y
        leay    d,y
        puls    d
        NEXT
        ifdef   M6809
o_jmp   stb     <T9
        ldb     ,y
        beq     kfar9
        leay    b,y
        ldb     <T9
        NEXT
kfar9   ldb     <T9
        else
o_jmp   ldf     ,y
        beq     kfar
        leay    f,y
        NEXT
        endc
kfar    leay    1,y             (and here it is not)
        ldw     ,y
        leay    w,y
        NEXTE
o_jf    tstd
        beq     jgo
jskip   ldb     ,y+
        beq     jskip2
        puls    d
        NEXT
jskip2  leay    2,y
        puls    d
        NEXT
o_jt    tstd
        beq     jskip
jgo     ldb     ,y
        beq     jfar
        leay    b,y
        puls    d
        NEXT
* two compared: D is the right side. The branch is to where it goes on
CMPJ    macro
        cmpd    ,s++
        \1      jskip
        ldb     ,y
        lbeq    jfar
        leay    b,y
        puls    d
        NEXT
        endm
o_jeq   CMPJ    beq
o_jne   CMPJ    bne
o_jlt   CMPJ    bgt
o_jle   CMPJ    bge
o_jgt   CMPJ    lblt
o_jge   CMPJ    lble
o_jltu  CMPJ    lbhi
o_jleu  CMPJ    lbhs
o_jgtu  cmpd    ,s++            (seldom used: short)
        lbhs    jgo
        lbra    jskip
o_jgeu  cmpd    ,s++
        lbhi    jgo
        lbra    jskip
* one with a constant
CMPI    macro
        cmpd    ,y++
        \1      iskip
        ldb     ,y
        beq     ifar
        leay    b,y
        puls    d
        NEXT
        endm
o_jieq  CMPI    beq
o_jine  CMPI    bne
o_jilt  CMPI    blt
iskip   ldb     ,y+
        beq     iskip2
        puls    d
        NEXT
iskip2  leay    2,y
        puls    d
        NEXT
ifar    lbra    jfar
o_jile  CMPI    ble
o_jigt  CMPI    bgt
o_jige  CMPI    bge
o_caseq cmpd    ,y++            if equal, D goes too
        beq     cq1
        ifdef   M6809
        tst     ,y+
        else
        ldf     ,y+
        endc
        beq     cq2
        NEXT
cq2     leay    2,y
        NEXT
cq1     lbra    jgo
        ifdef   M6809
* a local variable with a constant; D stays: B is in T9 meanwhile
CMPL    macro
        stb     <T9
        ldb     ,y+
        ldx     b,u
        cmpx    ,y++
        \1      lskip
        ldb     ,y
        beq     lfar
        leay    b,y
        ldb     <T9
        NEXT
        endm
CMPV    macro
        stb     <T9
        ldb     ,y+
        ldx     b,u
        ldb     ,y+
        cmpx    b,u
        \1      lskip
        ldb     ,y
        beq     lfar
        leay    b,y
        ldb     <T9
        NEXT
        endm
NXTL    macro
        stb     <T9
        ldb     ,y+
        ldx     b,u
        leax    1,x
        stx     b,u
        cmpx    ,y++
        \1      lskip
        ldb     ,y
        beq     lfar
        leay    b,y
        ldb     <T9
        NEXT
        endm
NXTV    macro
        stb     <T9
        ldb     ,y+
        ldx     b,u
        leax    1,x
        stx     b,u
        ldb     ,y+
        cmpx    b,u
        \1      lskip
        ldb     ,y
        beq     lfar
        leay    b,y
        ldb     <T9
        NEXT
        endm
o_jleq  CMPL    beq
o_jlne  CMPL    bne
o_jllt  CMPL    blt
o_jlle  CMPL    ble
lskip   ldb     ,y+
        beq     lskip2
        ldb     <T9
        NEXT
lskip2  leay    2,y
        ldb     <T9
        NEXT
lfar    ldb     <T9
        lbra    kfar
o_jlgt  CMPL    bgt
o_jlge  CMPL    bge
o_jvlt  CMPV    blt
o_jvle  CMPV    ble
o_jvgt  CMPV    bgt
o_jvge  CMPV    bge
o_nlgt  NXTL    bgt
o_nlge  NXTL    bge
o_nvgt  NXTV    bgt
o_nvge  NXTV    bge
        else
* a local variable with a constant; D stays
CMPL    macro
        ldf     ,y+
        ldx     f,u
        cmpx    ,y++
        \1      lskip
        ldf     ,y
        beq     lfar
        leay    f,y
        NEXT
        endm
o_jleq  CMPL    beq
o_jlne  CMPL    bne
o_jllt  CMPL    blt
lskip   ldf     ,y+
        beq     lskip2
        NEXT
lskip2  leay    2,y
        NEXT
lfar    lbra    kfar
o_jlle  CMPL    ble
o_jlgt  CMPL    bgt
o_jlge  CMPL    bge
* two local variables
CMPV    macro
        ldf     ,y+
        ldx     f,u
        ldf     ,y+
        cmpx    f,u
        \1      vskip
        ldf     ,y
        beq     vfar
        leay    f,y
        NEXT
        endm
o_jvlt  CMPV    blt
o_jvle  CMPV    ble
vskip   ldf     ,y+
        beq     vskip2
        NEXT
vskip2  leay    2,y
        NEXT
vfar    lbra    kfar
o_jvgt  CMPV    bgt
o_jvge  CMPV    bge
* the first one more by 1
NXTL    macro
        ldf     ,y+
        ldx     f,u
        leax    1,x
        stx     f,u
        cmpx    ,y++
        \1      nskip
        ldf     ,y
        beq     nfar
        leay    f,y
        NEXT
        endm
o_nlgt  NXTL    bgt
o_nlge  NXTL    bge
nskip   ldf     ,y+
        beq     nskip2
        NEXT
nskip2  leay    2,y
        NEXT
nfar    lbra    kfar
NXTV    macro
        ldf     ,y+
        ldx     f,u
        leax    1,x
        stx     f,u
        ldf     ,y+
        cmpx    f,u
        \1      nskip
        ldf     ,y
        beq     mfar
        leay    f,y
        NEXT
        endm
mfar    lbra    kfar
o_nvgt  NXTV    bgt
o_nvge  NXTV    bge
        endc
* on in another page: a routine of several pages
o_far   std     <T1
        lda     ,y+
        ldx     ,y
        lbsr    setpage
        ldy     <WBASE
        addr    x,y
        ldd     <T1
        NEXTE

* native code, which c2n makes. Registers and stack are as P-code has them, but that E may be anything. By
* jsr <NVEC it has the P-code after that done, up to the next nat; by NVEC+3 a call, whose operands
* follow; and it returns by jmp <NVEC+6 or +9. So what a call comes back to is P-code: how much the
* arguments take, and nat. A native function in the same page is called without all this: see native.c;
* it comes to NVEC+12 if the stack is full
o_nat   jmp     ,y              9: out ABYU
n_esc   puls    y
        NEXTE
* calls
n_call  puls    y
        lde     #TAB/256
o_call  pshs    d
        ldx     <PGW
        ldb     ,y+
        cmpb    <PAGE
        bne     callf
        ldd     ,y++            (Y: the byte with the size of the arguments)
        pshs    x,y,u
        addd    <WBASE
        tfr     d,y
callg   leau    ,s
        tfr     s,d
        subd    ,y++            the frame
        blo     stkovf
        cmpd    <HLIM
        blo     stkovf
        tfr     d,s
        NEXT
callf   tfr     b,a
        ldw     ,y++
        pshs    x,y,u
callh   ldx     #PMAP           in a window? Then without setpage
        ldb     a,x
        beq     callm
        std     <PGW
        sta     <PAGE4
        stb     <WBASE
calln   ldy     <WBASE
        addr    w,y
        lde     #TAB/256
        bra     callg
callm   pshsw
        lbsr    setpage
        pulsw
        bra     calln
* D: the address of a function's page and place
o_calli tfr     d,w
        ldx     <PGW
        pshs    x,y,u
        lda     ,w
        ldw     1,w
        bra     callh
n_ovf   puls    y
stkovf  leay    1,y             in its first instruction
        ldb     #E.STACK        (there are 256 bytes under S)
        lbra    operr
* back; with a result, D
n_ret   lde     #TAB/256
o_ret   leas    ,u
        puls    x,y,u
        cmpx    <PGW
        bne     rt8
rt7     ldf     ,y+
        leas    f,s
        puls    d
        NEXT
rt8     bsr     again
        bra     rt7
n_retf  lde     #TAB/256
o_retf  leas    ,u
        puls    x,y,u
        cmpx    <PGW
        bne     rf8
rf7     ldf     ,y+
        leas    f,s
        NEXT
rf8     tfr     x,w             it is mostly where it was
        ldx     #PMAP
        ifdef   M6809
        std     <T8
        lda     <W9
        ldb     a,x
        cmpb    <W9+1
        bne     rf9
        std     <PGW
        sta     <PAGE4
        stb     <WBASE
        ldd     <T8
        bra     rf7
rf9     ldd     <T8
        ldx     <W9
        else
        cmpf    e,x
        bne     rf9
        stw     <PGW
        ste     <PAGE4
        stf     <WBASE
        lde     #TAB/256
        bra     rf7
rf9     tfr     w,x
        endc
        bsr     again
        bra     rf7
o_retl  ldx     ,s              the low word
        stx     <T2
        leas    ,u
        puls    x,y,u
        cmpx    <PGW
        bne     rl8
rl7     ldf     ,y+
        leas    f,s
        ldx     <T2
        pshs    x
        NEXT
rl8     bsr     again
        bra     rl7
* back to page and place X: Y was right when that was so. D stays
again   std     <T1
        tfr     x,d
        stb     <T0
        lbsr    setpage
        lda     <WBASE
        suba    <T0
        clrb
        leay    d,y
        ldd     <T1
        lde     #TAB/256
        rts

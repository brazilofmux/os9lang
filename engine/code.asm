* shared by prun and brun: the instructions: loads and stores, indexes, jumps, calls
* ------------------------------------------------------- the instructions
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
o_lal   pshs    d
        ldf     ,y+
        leax    f,u
        tfr     x,d
        NEXT
o_lalw  ldx     ,y++
        pshs    d
        tfr     u,d
        leax    d,x
        tfr     x,d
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
o_sto   puls    x
        tfr     d,w
        ldb     ,y+
        abx
        stw     ,x
        puls    d
        NEXTE
o_ldib  tfr     d,x
        ldb     ,x
        clra
        NEXT
o_stib  stb     [,s++]
        puls    d
        NEXT
o_ldg   pshs    d
        ldd     [,y++]
        NEXT
o_stg   std     [,y++]
        puls    d
        NEXT
        ifndef  BASIC
o_ldx   pshs    d
        bsr    link
        ldd     ,y++
        ldd     d,x
        NEXT
o_stx   bsr     link
        ldw     ,y++
        std     w,x
        puls    d
        NEXTE
o_lax   pshs    d
        bsr     link
        ldd     ,y++
        leax    d,x
        tfr     x,d
        NEXT
* X: the frame as many static links up as the next byte says; D stays
link    ldf     ,y+
        ldx     5,u
        decf
        beq     lk9
lk1     ldx     5,x
        decf
        bne     lk1
lk9     rts
        endc
o_adiw  addd    ,y++
        lbvs    ovf
        NEXT
o_adpw  addd    ,y++
        NEXT
o_adu   ldw     ,y++
        addw    ,s
        stw     ,s
        NEXTE
o_addp  addd    ,s++
        NEXT
badidx1 lbra    badidx
o_idx1  subd    ,y++
        cmpd    ,y++
        bhs     badidx1
        NEXT
o_idx2  subd    ,y++
        cmpd    ,y++
        bhs     badidx1
        lsld
        NEXT
* the same, and the address of the element: the array's is given
o_ixg1  subd    ,y++
        cmpd    ,y++
        bhs     badidx1
        addd    ,y++
        NEXT
o_ixg2  subd    ,y++
        cmpd    ,y++
        bhs     badidx1
        lsld
        addd    ,y++
        NEXT
* add the address of a variable further out, or here
        ifndef  BASIC
o_adx   bsr     link
        ldw     ,y++
        leax    w,x
        leax    d,x
        tfr     x,d
        NEXTE
        endc
o_adl   ldw     ,y++
        leax    w,u
        leax    d,x
        tfr     x,d
        NEXTE
o_ldag  tfr     d,x             what is this far from an address
        ldw     ,y++
        ldd     w,x
        NEXTE
o_stic  tfr     d,x             store a constant there
        ldd     ,y++
        ldw     ,y++
        stw     d,x
        puls    d
        NEXTE
o_sil   ldf     ,y+             and in a variable
        leax    f,u
        ldw     ,y++
        stw     ,x
        NEXTE
o_sig   ldx     ,y++
        ldw     ,y++
        stw     ,x
        NEXTE
o_mvl   ldf     ,y+             from one to another
        ldx     f,u
        ldf     ,y+
        stx     f,u
        NEXT
o_mvg   ldx     [,y++]
        stx     [,y++]
        NEXT
o_tel   ldf     ,y+             store and keep
        std     f,u
        NEXT
o_teg   std     [,y++]
        NEXT
o_incl  ldf     ,y+             a constant added to a variable
        leax    f,u
        bra     inc1
o_incg  ldx     ,y++
        ifdef   M6809
inc1    std     <T9
        ldd     ,x
        addd    ,y++
        lbvs    ovf
        std     ,x
        ldd     <T9
        NEXT
o_addl  std     <T9
        ldb     ,y+
        leax    b,u
        ldd     <T9
        addd    ,x
        lbvs    ovf
        NEXT
o_subl  std     <T9
        ldb     ,y+
        leax    b,u
        ldd     <T9
        subd    ,x
        lbvs    ovf
        NEXT
        else
inc1    ldw     ,x
        addw    ,y++
        lbvs    ovf
        stw     ,x
        NEXTE
o_addl  ldf     ,y+             a variable added to the top
        addd    f,u
        lbvs    ovf
        NEXT
o_subl  ldf     ,y+
        subd    f,u
        lbvs    ovf
        NEXT
        endc
o_addg  addd    [,y++]
        lbvs    ovf
        NEXT
o_subg  subd    [,y++]
        lbvs    ovf
        NEXT
o_idxn  subd    ,y++
        tsta
        lbne    badidx
        cmpb    ,y+
        lbhs    badidx
        lda     ,y+
        mul
        NEXT
o_idxw  subd    ,y++
        cmpd    ,y++
        lbhs    badidx
        muld    ,y++
        tfr     w,d
        NEXTE
        ifndef  BASIC
o_chk   cmpd    ,y++
        lblt    badval
        cmpd    ,y++
        lbgt    badval
        NEXT
o_chk2  cmpd    ,y
        lblt    badval
        cmpd    2,y
        lbgt    badval
        pshs    d
        ldd     2,s
        cmpd    ,y++
        lblt    badval
        cmpd    ,y++
        lbgt    badval
        puls    d
        NEXT
o_nil   cmpd    #0
        lbeq    badnil
        NEXT
        endc
o_mov   tfr     d,x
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

* jumps: from the operand's own address
o_jmp   ldf     ,y
        leay    f,y
        NEXT
o_jmpw  ldw     ,y
        leay    w,y
        NEXTE
* compare two, or one with a constant; on if it is so, a jump if not
o_jeq    cmpd    ,s++
        beq     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jne    cmpd    ,s++
        bne     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jlt    cmpd    ,s++
        bgt     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jle    cmpd    ,s++
        bge     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jgt    cmpd    ,s++
        blt     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jge    cmpd    ,s++
        ble     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
jskip   leay    2,y
        puls    d
        NEXT
o_jieq   cmpd    ,y++
        beq     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jine   cmpd    ,y++
        bne     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jilt   cmpd    ,y++
        blt     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jile   cmpd    ,y++
        ble     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jigt   cmpd    ,y++
        bgt     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jige   cmpd    ,y++
        bge     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jf    tstb
        beq     jshort
        leay    1,y
        puls    d
        NEXT
jshort  ldf     ,y
        leay    f,y
        puls    d
        NEXT
o_jfw   tstb
        beq     jlong
        leay    2,y
        puls    d
        NEXT
jlong   ldd     ,y
        leay    d,y
        puls    d
        NEXT
        ifndef  BASIC
o_jfk   tstb
        lbeq     o_jmp
        leay    1,y
        puls    d
        NEXT
o_jfkw  tstb
        lbeq     o_jmpw
        leay    2,y
        puls    d
        NEXT
o_jtk   tstb
        lbne     o_jmp
        leay    1,y
        puls    d
        NEXT
o_jtkw  tstb
        lbne     o_jmpw
        leay    2,y
        puls    d
        NEXT
* a for's first and last values: go on, or drop both and jump
o_forup cmpd    ,s
        blt     fskip
        leay    2,y
        NEXT
o_fordn cmpd    ,s
        bgt     fskip
        leay    2,y
        NEXT
fskip   leas    2,s
        bra     jlong
        endc
o_caseqw cmpd   ,y++
        lbeq     o_jmpw
        leay    2,y
        NEXT
* the address of a string that is here in the code. The page stays while
* what comes next uses it
o_lac   pshs    d
        clra
        ldb     ,y+
        tfr     y,x
        leay    d,y
        tfr     x,d
        NEXT
* a for's end: x and its last value; unless they are equal, on by one and
* round again
        ifndef  BASIC
o_nxtulw ldw    ,y++
        leax    w,u
        bra     nxup
o_nxtug ldx     ,y++
nxup    ldw     ,y++
        ldw     w,u
        cmpw    ,x
        beq     nxlend
        ldw     ,x
        incw
nxlgo   stw     ,x
        ldw     ,y
        leay    w,y
        NEXTE
nxlend  leay    2,y
        NEXTE
o_nxtdlw ldw    ,y++
        leax    w,u
        bra     nxdn
o_nxtdg ldx     ,y++
nxdn    ldw     ,y++
        ldw     w,u
        cmpw    ,x
        beq     nxlend
        ldw     ,x
        decw
        bra     nxlgo

        endc
* calls. A frame, from U up: the caller's U, its page, where to go on in
* it, the static link; then the arguments
        ifndef  BASIC
o_callx pshs    d
        lbsr    link
        bra     call2
        endc
o_call  pshs    d
        tfr     u,x
call2   pshs    x
        ldd     <RBASE
        addr    y,d
        pshs    d
        ldb     <PAGE
        pshs    b
        pshs    u
        cmpb    ,y+
        bne     callf
        ldx     ,y
callg   ldy     <WBASE
        addr    x,y
        leau    ,s
        tfr     s,d
        subd    ,y++            the frame
        blo     stkovf
        cmpd    <HLIM
        blo     stkovf
        tfr     d,s
        NEXT
callf   lda     -1,y
        ldx     ,y
callh   lbsr    setpage
        bra     callg
* the procedure whose descriptor is under its static link
        ifndef  BASIC
o_calli puls    x
        pshs    d
        ldd     <RBASE
        leay    -3,y
        addr    y,d
        pshs    d
        ldb     <PAGE
        pshs    b
        pshs    u
        lda     ,x
        ldx     1,x
        bra     callh
        endc
stkovf  leay    1,y             in its first instruction
        sty     <IPSAV
stkov2  ldb     #E.STACK             (there are 256 bytes under S)
        lbra    rterr
o_ret   ldf     ,y+
        leas    ,u
        puls    u
        puls    a,y             the page and the place
        cmpa    <PAGE
        bne     rt8
rt7     ldd     <WBASE
        leay    d,y
        leas    2,s
        leas    f,s
        puls    d
        NEXT
rt8     stf     <T0
        lbsr    setpage
        ldf     <T0
        bra     rt7
o_retf  ldf     ,y+
        ldx     -8,u
        leas    ,u
        puls    u
        puls    a,y
        cmpa    <PAGE
        bne     rf8a
rf7a    ldd     <WBASE
        leay    d,y
        leas    2,s
        leas    f,s
        tfr     x,d
        NEXT
rf8a    stf     <T0
        lbsr    setpage
        ldf     <T0
        bra     rf7a
o_retw  ldd     ,y++
ret2    std     <T1
        ifdef   BASIC
        bsr     unframe
        else
        lbsr    unframe         (too far in prun)
        endc
        puls    d
        NEXT
o_retfw ldd     ,y++
retf2   std     <T1
        ldd     -8,u
        std     <T2
        ifdef   BASIC
        bsr     unframe
        else
        lbsr    unframe         (too far in prun)
        endc
        ldd     <T2
        NEXT

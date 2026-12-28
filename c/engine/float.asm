* Floats and doubles. On the stack they are as in memory, IEEE's, with their first word in D. A float's
* arithmetic is here (single.asm), a double's in crunlib, which is a page like the program's.
* There is no -0, no infinity: what would be too large is an error

        ifdef   M6809
        ifndef  FLT9
CRUN9   equ     1               what is not in crun then: crunlib.asm includes it
l_fadd  equ     o_fop
l_fsub  equ     o_fop
l_fmul  equ     o_fop
l_fdiv  equ     o_fop
l_l2f   equ     o_fop
l_ul2f  equ     o_fop
l_f2l   equ     o_fop
l_f2ul  equ     o_fop
        endc
        endc
        ifndef  CRUN9
* the two on the stack, by the routine at X
l_fadd  leax    sadd,pcr
        bra     fbin
l_fsub  leax    ssub,pcr
        bra     fbin
l_fmul  leax    smul,pcr
        bra     fbin
l_fdiv  std     <T0
        lsld
        ord     ,s
        lbeq    badzero
        ldd     <T0
        leax    sdiv,pcr
fbin    stx     <T2
        pshs    d
        leax    4,s
        lbsr    sload
        leax    6,s
        lbsr    sload
        jsr     [T2]
        leax    10,s
        lbsr    sstore
        lbcs    ovf
        leas    4,s
        puls    d
        ifdef   M6809
        pshs    d
        jmp     [LEND]
        else
        NEXTE
        endc
        endc
        ifndef  FLT9
l_fneg  tstd
        bne     fn1
        ldx     ,s
        beq     fn2
fn1     eora    #$80
fn2     NEXT
l_dneg  tstd
        bne     fn1
        ldx     ,s
        bne     fn1
        ldx     2,s
        bne     fn1
        ldx     4,s
        bne     fn1
        NEXT
l_dtst  lsld
        ord     ,s++
        ord     ,s++
        bra     ft1
l_ftst  lsld
ft1     ord     ,s++
        NEXT
* -1, 0 or 1 for a and b, b on top: T0 their size
l_fcmp  pshs    d
        ldd     #4
        bra     cf0
l_dcmp  pshs    d
        ldd     #8
cf0     std     <T0
        sty     <IPSAV
        leay    ,s
        leax    d,s
        lsrb                    words
        lda     ,x
        eora    ,y
        bmi     cf4
cf1     ldw     ,x++
        cmpw    ,y++
        bne     cf2
        decb
        bne     cf1
        clrd
        bra     cf9
cf2     ldd     #1
        bcc     cf3
        ldd     #-1
cf3     tst     ,s
        bpl     cf9
        negd
        bra     cf9
cf4     tfr     b,e             the signs differ, but both may be 0
        ldd     ,x
        ord     ,y
        lsld
cf5     std     <T1
        dece
        beq     cf6
        leax    2,x
        leay    2,y
        ldd     ,x
        ord     ,y
        ord     <T1
        bra     cf5
cf6     ldd     <T1
        beq     cf9
        ldd     #1
        tst     ,s
        bmi     cf9
        ldd     #-1
cf9     ldw     <T0
        addr    w,s
        addr    w,s
        ldy     <IPSAV
        NEXTE
        endc
        ifndef  CRUN9
* longs and floats
l_l2f   ldx     #SBIAS+31
        pulsw
        tsta
        bpl     lf1
        lbsr    negq
        ldx     #SBIAS+31+$8000
        bra     lf1
l_ul2f  ldx     #SBIAS+31
        pulsw
lf1     stx     <SEXP
        lbsr    snorm
        leas    -4,s
        pshsw
        pshs    d
        ldd     <SEXP
        pshs    d
        leax    6,s
        lbsr    sstore
        puls    d
        ifdef   M6809
        pshs    d
        jmp     [LEND]
        else
        NEXTE
        endc
* what is after the point goes. A negative one as an unsigned long is 2^32 more
l_f2ul  clr     <ANY
        bra     fl0
l_f2l   lde     #1
        ste     <ANY
fl0     pshs    d
        leax    ,s
        lbsr    sload
        ldd     ,s
        sta     <NEG
        anda    #$7F
        std     <T0
        ldd     #SBIAS+31
        subd    <T0
        lbmi    ovf
        cmpd    #32
        blo     fl1
        clrd
        clrw
        bra     fl2
fl1     sty     <IPSAV
        leay    ,s
        lbsr    sshift
        ldy     <IPSAV
fl2     leas    8,s             the 6 bytes, and the float but for its low word
        tst     <NEG
        bpl     fl3
        lbsr    negq
fl3     tst     <ANY
        beq     fl5
        tsta                    a long has its sign now, or is 0
        bne     fl4
        tst     <NEG
        bpl     fl5
        tstd
        bne     fl4
        tstw
        beq     fl5
fl4     pshs    a
        eora    <NEG
        lbmi    ovf
        puls    a
fl5     stw     ,s
        ifdef   M6809
        pshs    d
        jmp     [LEND]
        else
        NEXTE
        endc
        endc
        ifndef  FLT9
* doubles
l_dld   tfr     d,x
        ldq     4,x
        pshsw
        pshs    d
        ldd     2,x
        pshs    d
        ldd     ,x
        NEXTE
l_dst   ldx     #DRES
        bra     da1
l_dsa   tfr     d,x
        puls    d
da1     std     ,x++
        ifdef   M6809
        puls    d
        std     ,x++
        puls    d
        std     ,x++
        puls    d
        std     ,x
        else
        ldw     #6
        tfm     s+,x+
        endc
        puls    d
        NEXTE
l_dsti  pshs    d
        ldx     8,s
        ifdef   M6809
        ldb     #4
        stb     <T8
dsi1    puls    d
        std     ,x++
        dec     <T8
        bne     dsi1
        else
        ldw     #8
        tfm     s+,x+
        endc
        leas    2,s
        puls    d
        NEXTE
        ifdef   M6809
l_dtei  pshs    d
        ldx     8,s
        ldd     6,s             copied, and moved up over the address
        std     6,x
        std     8,s
        ldd     4,s
        std     4,x
        std     6,s
        ldd     2,s
        std     2,x
        std     4,s
        ldd     ,s
        std     ,x
        std     2,s
        else
l_dtei  pshs    d
        ldx     8,s
        ldw     #8
        tfr     s,d
        tfm     d+,x+
        leax    7,s             over the address
        tfr     x,d
        incd
        incd
        ldw     #8
        exg     d,x
        tfm     d-,x-
        endc
        leas    2,s
        puls    d
        NEXTE
l_ddup  pshs    d
        tfr     s,x
        ifdef   M6809
dd1     ldd     6,x
        pshs    d
        ldd     4,x
        pshs    d
        ldd     2,x
        ldx     ,x
        pshs    d
        pshs    x
        else
dd1     leas    -8,s
        tfr     s,d
        ldw     #8
        tfm     x+,d+
        endc
        puls    d
        NEXTE
l_dres  pshs    d
        ldx     #DRES
        bra     dd1
l_ddrop leas    6,s
        puls    d
        NEXT
        ifdef   M6809
* those in crunlib: W9+1 is the byte after lop. Its first page has a row of jumps
o_fop   pshs    d
        ldb     <W9+1
        cmpb    #3*32
        blo     fop1
        subb    #3*3            (between fdiv and l2f are three that are here)
fop1    addb    #DFIRST+10*3-3*25  (after the ten for doubles)
        bsr     dop1
        puls    d
        jmp     ,x              9: out ABXYU
o_dop   pshs    d
        ldb     <W9+1
        bsr     dop1
        jmp     ,x              9: out ABXYU
dop1    sty     <IPSAV
        clra
        bsr     tolib
        abx
        leax    5-DFIRST,x
        rts
* page A of crunlib becomes the current one, and is read if it is not there: X is where. B, Y, U stay
tolib   ldx     <PGW
        stx     <PGWS
        pshs    a
        adda    <LIBP
        lbsr    setpage
        lda     ,s
        leax    lbits,pcr
        lda     a,x
        bita    <LDED
        puls    a
        beq     tl2
tl1     ldx     <WBASE
        rts
lbits   fcb     1,2,4
tl2     pshs    a,b,y,u
        lda     a,x
        ora     <LDED
        sta     <LDED
        lbsr    openlib
        lbcs    badlib
        pshs    a
        lda     1,s             (what A was)
        ldb     #PGSIZE/256
        mul
        tfr     b,a
        clrb
        tfr     d,u
        ldx     #0
        lda     ,s
        SYS     I$Seek
        lda     ,s
        ldx     <WBASE
        ldy     #PGSIZE
        SYS     I$Read
        lbcs    badlib
        puls    a
        SYS     I$Close
        ldx     <WBASE
        ldx     ,x
        cmpx    #LIBV9
        lbne    badlib
        puls    a,b,y,u
        bra     tl1
        else
* those in crunlib: F the byte after lop
o_dop   pshs    d
        tfr     f,b
        ldx     <PGW
        stx     <PGWS
        sty     <IPSAV
        lda     <LIBP
        lbsr    setpage
        ldx     <WBASE
        abx
        jmp     5-DFIRST,x
        endc
lend    ldx     <PGWS           back
        ldy     <IPSAV
        lbsr    again
        puls    d
        NEXTE
lerr    pshs    b
        ldx     <PGWS
        ldy     <IPSAV
        lbsr    again
        puls    b
        lbra    operr
* int _num(int what, void *p, void *q, int a, int b)
        ifdef   M6809
r__num  lda     #1              the functions are in the second page, the digits in the third
        ldb     1,s
        cmpb    #15
        blo     rn1
        inca
rn1     bsr     tolib
        jmp     2,x             9: out YU
        else
r__num  ldx     <PGW
        stx     <PGWS
        lda     <LIBP
        lbsr    setpage
        ldx     <WBASE
        jmp     2,x
        endc
lret    std     <T1
        ldx     <PGWS
        ldy     <IPSAV
        lbsr    again
        sty     <IPSAV
        ldd     <T1
        lbra    rtres
        include dfirst.inc
        endc

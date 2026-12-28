* LONG and DOUBLE: native code that pasm.py puts in a page of the program's, like
* funcs.asm and strs.asm, if the program uses them.
*
* A LONG is two words, the high one first, on the stack too. A DOUBLE is IEEE's in
* memory, 8 bytes. On the stack it has 10, so that it is unpacked only once, and what is
* worked out with it keeps 64 bits, as QBasic's 8087 did:
*   0  the sign in bit 15, and the exponent + EBIAS; 0 if the number is 0
*   2  the mantissa, 64 bits, bit 63 set
* Rounding is as in single.asm: a result never comes to be just half way between two
* numbers for memory unless it is, so one operation, stored, is right to the last bit.
*
* The subroutines, not those with r_, take their operands from the stack and put their
* result there. D, X, Y and W are lost, U stays.
BASIC   equ     1
DEC64   equ     1               decimal.asm works with 64 bits
        include defs.asm
        include bdefs.asm
SBIAS   equ     $207F           as in single.asm
OUTS    equ     WORK+100        as in fops.asm
FBUF    equ     WORK            a DOUBLE as memory has it
R1      equ     WORK+32         256 bits of a product
R2      equ     WORK+40
        org     0
        include links.asm
* the routines, as in pcode.txt after %rr dbls
        include dbls.inc

ovf     ldb     #E.OVF
        lbra    rterr
badzero ldb     #E.ZERO
        lbra    rterr
fbad    ldb     #E.VAL
        lbra    rterr

        include double.asm

* ----------------------------------------------------- the instructions
r_i2l   puls    d
        tfr     d,w
        sexw
putl    pshsw
rtend1  pshs    d
        lbra    rtend
r_i2lu  ldq     ,s              the one under a LONG
        leas    -2,s
        stq     ,s
        ldw     #0
        tst     6,s
        bpl     iu1
        decw
iu1     stw     4,s
        lbra    rtend
popl    puls    x
        puls    d
        pulsw
        jmp     ,x
r_l2i   bsr     popl
        bsr     q2i
        pshs    d
        lbra    rtend
q2i     tsta
        bmi     qi1
        tstd
        lbne    ovf
        tstw
        lbmi    ovf
        bra     qi2
qi1     cmpd    #-1
        lbne    ovf
        tstw
        lbpl    ovf
qi2     tfr     w,d
        rts
r_l2f   bsr     popl
        lbsr    l2d
        bra     d2f1
r_f2l   lbsr    s2d
r_d2l   lbsr    d2l
        bra     putl
r_l2d   bsr     popl
        bra     l2d1
r_i2d   puls    d
        tfr     d,w
        sexw
l2d1    lbsr    l2d
        lbra    rtend
r_d2i   lbsr    d2l
        bsr     q2i
        pshs    d
        lbra    rtend
r_f2d   lbsr    s2d
        lbra    rtend
r_d2f   equ     *
d2f1    lbsr    d2s
        lbra    rtend
* an operand put aside while the one under it is converted, and back
r_sav4  bsr     popl
        stq     YSAV,pcr
        lbra    rtend
r_rst4  ldq     YSAV,pcr
        lbra    putl
r_sav10 leax    YSAV,pcr
        ifdef   M6809
        lda     #5
        sta     <SCNT
s10a    puls    d
        std     ,x++
        dec     <SCNT
        bne     s10a
        else
        ldw     #10
        tfm     s+,x+
        endc
        lbra    rtend
r_rst10 leax    YSAV,pcr
        lbsr    dcon
        lbra    rtend
YSAV    rmb     10
r_lswp  lbsr    popl
        stq     YSAV,pcr
        lbsr    popl
        stq     YSAV+4,pcr
        ldq     YSAV,pcr
        pshsw
        pshs    d
        ldq     YSAV+4,pcr
        lbra    putl
r_dswp  lbsr    dswp
        lbra    rtend
* ldl(address), stl(address, value); ldd, std the same; stdt(value, address)
r_ldl   puls    x
        ldq     ,x
        lbra    putl
r_stl   lbsr    popl
        puls    x
        stq     ,x
        lbra    rtend
r_stlt  puls    x               a LONG to the address above it
        ldq     ,s
        leas    4,s
        stq     ,x
        lbra    rtend
r_ldd   puls    x
        lbsr    dload
        lbra    rtend
r_std   ldx     10,s
        lbsr    dstore
        lbcs    ovf
        leas    2,s
        lbra    rtend
r_stdt  puls    x
        lbsr    dstore
        lbcs    ovf
        lbra    rtend

r_ladd  ldw     6,s
        ldd     4,s
        addw    2,s
        adcd    ,s
        lbvs    ovf
        bra     putl4
r_lsub  ldw     6,s
        ldd     4,s
        subw    2,s
        sbcd    ,s
        lbvs    ovf
putl4   leas    4,s
putl0   stq     ,s
        lbra    rtend
* signs away: XS that of the product, ANY that of x; Q has y
signs   lda     6,s
        sta     <ANY
        eora    2,s
        sta     <XS
        ldq     6,s
        tsta
        bpl     si1
        lbsr    negq
si1     stq     <XM
        ldq     2,s
        tsta
        bpl     si2
        lbsr    negq
si2     stq     <YM
        rts
r_lmul  bsr     signs
        ldd     <XM             one of them must be below 2^16
        beq     lm1
        ldd     <YM
        lbne    ovf
        ldd     <YM+2
        std     <MW
        ldd     <XM
        bsr     umul
        tstd
        lbne    ovf
        stw     <PR
        ldd     <XM+2
        bra     lm2
lm1     ldd     <XM+2
        std     <MW
        ldd     <YM
        bsr     umul
        tstd
        lbne    ovf
        stw     <PR
        ldd     <YM+2
lm2     bsr     umul
        addd    <PR
        lbcs    ovf
* Q, no sign, with that of A
lsign   leas    4,s
lsigna  tst     <XS
        bmi     ls1
        tsta
        lbmi    ovf
        bra     putl0
ls1     lbsr    negq
        beq     putl0
        tsta
        lbpl    ovf
        bra     putl0
* Q = D * MW, no signs
umul    std     <AW
        muld    <MW
        tst     <AW
        bpl     um1
        addd    <MW
um1     tst     <MW
        bpl     um2
        addd    <AW
um2     rts
* XM divided by YM: the quotient in XM, what is left in PR
divl    clrd
        clrw
        stq     <PR
        ldd     <YM
        bne     dq2
        ldd     <YM+2
        lbeq    badzero
        bmi     dq2
        std     <MW             below 32768: a byte at a time
        ldx     #XM
        clrd
dq1     tfr     b,e
        ldf     ,x
        tfr     a,b
        clra
        divq    <MW
        stf     ,x+
        cmpx    #XM+4
        bne     dq1
        std     <PR+2
        rts
dq2     lda     #32
        sta     <CNT
dq3     ldq     <XM
        addr    w,w
        rold
        stq     <XM
        ldq     <PR
        rolw
        rold
        stq     <PR
        subw    <YM+2
        sbcd    <YM
        bcs     dq4
        stq     <PR
        oim     #1;<XM+3
dq4     dec     <CNT
        bne     dq3
        rts
r_ldiv  lbsr    signs
        bsr     divl
        ldq     <XM
        lbra    lsign
r_lmod  lbsr    signs
        bsr     divl
        lda     <ANY
        sta     <XS
        ldq     <PR
        lbra    lsign
r_labs  lda     ,s
        lbpl    rtend
r_lneg  ldq     ,s
        lbsr    negq
        beq     ln1
        cmpd    #$8000
        bne     ln1
        tstw
        lbeq    ovf
ln1     lbra    putl0
r_lsgn  ldd     ,s
        bmi     lgneg
        ord     2,s
        beq     lg1
        ldd     #1
        bra     lg1
lgneg   ldd     #-1
lg1     leas    2,s
        std     ,s
        lbra    rtend
* D: -1, 0, 1 for the LONGs at 2,S and 6,S
lcmp    ldd     6,s
        cmpd    2,s
        bne     lc1
        ldd     8,s
        cmpd    4,s
        beq     lc0
        blo     lc2
        bra     lc3
lc0     clrd
        rts
lc1     blt     lc2
lc3     ldd     #1
        rts
lc2     ldd     #-1
        rts
r_lcmp  bsr     lcmp
        leas    6,s
        std     ,s
        lbra    rtend
* lpast(x, limit, step): is x past it, by the step's sign?
r_lpast lda     ,s
        sta     <ANY
        leas    4,s
        bsr     lcmp
        leas    6,s
past    tst     <ANY
        bpl     lp1
        negd
lp1     tstd
        bgt     lp2
        clrd
        bra     lp3
lp2     ldd     #TRUE
lp3     std     ,s
        lbra    rtend
r_dpast lda     ,s
        sta     <ANY
        leas    10,s
        lbsr    dcmp
        leas    -2,s
        bra     past
* dnxt(variable, limit, step), their addresses: NEXT. The sum is compared before it is
* rounded, as QBasic did it; is it past the limit?
r_dnxt  ldx     ,s
        lda     ,x
        sta     <ANY
        lbsr    dload
        ldx     14,s
        lbsr    dload
        lbsr    dadd
        lbsr    ddup
        ldx     24,s
        lbsr    dstore
        lbcs    ovf
        ldx     12,s
        lbsr    dload
        lbsr    dcmp
        leas    4,s
        bra     past
r_land  ldd     ,s
        andd    4,s
        std     4,s
        ldd     2,s
        andd    6,s
lbits   std     6,s
        leas    4,s
        lbra    rtend
r_limp  com     4,s
        com     5,s
        com     6,s
        com     7,s
r_lor   ldd     ,s
        ord     4,s
        std     4,s
        ldd     2,s
        ord     6,s
        bra     lbits
r_leqv  com     ,s
        com     1,s
        com     2,s
        com     3,s
r_lxor  ldd     ,s
        eord    4,s
        std     4,s
        ldd     2,s
        eord    6,s
        bra     lbits
r_lnot  com     ,s
        com     1,s
        com     2,s
        com     3,s
        lbra    rtend

r_dadd  lbsr    dadd
        bra     dend
r_dsub  lbsr    dsub
        bra     dend
r_dmul  lbsr    xmul
        bra     dend
r_ddiv  lbsr    ddiv
        bra     dend
dnend   ldd     ,s              less than 0
        beq     dend
        eim     #$80;,s
* a result, to be on the stack as it would be in memory: so every operation is IEEE's
dend    ldd     ,s
        beq     de9
        anda    #$7F
        cmpd    #EBIAS+1023
        bhs     de5
        cmpd    #EBIAS-1022
        blo     de5
        ldd     8,s
        anda    #7
        cmpd    #$400
        blo     de2
        bhi     de1
        tim     #8;8,s          half: to even
        beq     de2
de1     ldd     8,s
        addd    #$800
        std     8,s
        bcc     de2
        ldq     4,s
        addw    #1
        adcd    #0
        stq     4,s
        bcc     de2
        ldd     2,s
        addd    #1
        std     2,s
        bcc     de2
        lda     #$80
        sta     2,s
        ldd     ,s
        incd
        std     ,s
de2     ldd     8,s
        andd    #$F800
        std     8,s
de9     lbra    rtend
de5     ldx     #FBUF           the largest and the smallest
        lbsr    dstore
        lbcs    ovf
        ldx     #FBUF
        lbsr    dload
        lbra    rtend
r_dneg  ldd     ,s
        lbeq    rtend
        eora    #$80
        sta     ,s
        lbra    rtend
r_dabs  aim     #$7F;,s
        lbra    rtend
r_dsgn  ldd     ,s
        beq     dg2
        bmi     dg1
        ldd     #1
        bra     dg2
dg1     ldd     #-1
dg2     leas    8,s
        std     ,s
        lbra    rtend
r_dcmp  lbsr    dcmp
        pshs    d
        lbra    rtend
r_dint  lbsr    dint
        lbra    rtend
r_dfix  lbsr    dfix
        lbra    rtend

        include dfuncs.asm
        include dtext.asm
        end

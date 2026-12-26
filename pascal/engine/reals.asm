* The real numbers. The assembler puts this, at the start of its data, in each
* program that uses them, so the others do not have to have room for it. It
* finds the engine through these jumps, which rfix fills in: the same ones in
* the same order as at rfixt in prun.asm
        include defs.asm
        org     DATA0
rterr   jmp     >0
rtend   jmp     >0
rtres   jmp     >0
drop2   jmp     >0
width   jmp     >0
wfile   jmp     >0
putc    jmp     >0
digits  jmp     >0
blanks  jmp     >0
peek    jmp     >0
* its routines, as in pcode.txt after %rr
        fdb     r_radd
        fdb     r_rsub
        fdb     r_rmul
        fdb     r_rdiv
        fdb     r_rcmp
        fdb     r_rneg
        fdb     r_rabs
        fdb     r_rsqr
        fdb     r_rswp
        fdb     r_flt
        fdb     r_flt2
        fdb     r_trunc
        fdb     r_round
        fdb     r_sqrt
        fdb     r_lnok
        fdb     r_expok
        fdb     r_wrr
        fdb     r_rdr
        fdb     r_scale
        fdb     r_expo

* ------------------------------------------------------------------ reals
* IEEE doubles, every operation correctly rounded, half to even. There are
* no infinities: what is too large is an error.

* the real at X to the work number at Y; Z if it is 0
unpack  ldq     ,x
        stq     ,y
        ldq     4,x
        stq     4,y
        clrd
        std     8,y
        ldd     ,y
        sta     w.s,y
        anda    #$7F
        lsrd
        lsrd
        lsrd
        lsrd
        std     w.e,y
        beq     un2
        clr     ,y
        ldb     1,y
        andb    #15
        orb     #16
        stb     1,y
        rts
un2     incb                    0, or a subnormal one
        std     w.e,y
        clr     ,y              (B was 0 to 15 with the exponent 0)
        ldd     ,y
        ord     2,y
        ord     4,y
        ord     6,y
        beq     up9
un3     ldb     1,y
        bitb    #16
        bne     up9
        bsr     shl
        ldd     w.e,y
        decd
        std     w.e,y
        bra     un3
up9     rts
* the work number at Y left by one; shl4 without its last 16 bits, and the
* carry in
shl     ldd     8,y
        asld
        std     8,y
shl4    ldw     6,y
        ldd     4,y
        rolw
        rold
        stw     6,y
        std     4,y
        ldw     2,y
        ldd     ,y
        rolw
        rold
        stw     2,y
        std     ,y
        rts
* right by one; the last bit stays 1 if a 1 went out
shr     ldd     ,y
        ldw     2,y
        lsrd
        rorw
        std     ,y
        stw     2,y
        ldd     4,y
        ldw     6,y
        rord
        rorw
        std     4,y
        stw     6,y
        ldd     8,y
        rord
        bcc     sr9
        orb     #1
sr9     std     8,y
        rts

* the work number at Y, not 0, rounded: the real at X
pack    ldd     ,y
        bne     pk2
        ldq     2,y             left by 16
        stq     ,y
        ldq     6,y
        stq     4,y
        clrd
        std     8,y
        ldd     w.e,y
        subd    #16
        std     w.e,y
        bra     pack
pk2     cmpd    #$20
        blo     pk3
        bsr     shr
        ldd     w.e,y
        incd
        std     w.e,y
        ldd     ,y
        bra     pk2
pk3     cmpd    #$10
        bhs     pk4
        lbsr     shl
        ldd     w.e,y
        decd
        std     w.e,y
        ldd     ,y
        bra     pk3
pk4     ldd     w.e,y
        bgt     pk5
        cmpd    #-60            subnormal
        bge     pk4a
        ldd     #-60
        std     w.e,y
pk4a    bsr     shr
        ldd     w.e,y
        incd
        std     w.e,y
        cmpd    #1
        blt     pk4a
pk5     ldd     8,y
        cmpd    #$8000
        blo     pk7
        bhi     pk6
        ldb     7,y
        bitb    #1
        beq     pk7
pk6     ldq     4,y
        addw    #1
        adcd    #0
        stq     4,y
        bcc     pk7
        ldq     ,y
        addw    #1
        adcd    #0
        stq     ,y
pk7     ldd     w.e,y
        decd
        cmpd    #$7FF
        bge     toolarge
        asld
        asld
        asld
        asld
        addd    ,y              the leading 1 adds the 1 to the exponent
        cmpd    #$7FF0
        bhs     toolarge
        tst     w.s,y
        bpl     pk8
        ora     #$80
pk8     std     ,x
        ldd     2,y
        std     2,x
        ldq     4,y
        stq     4,x
        rts
toolarge ldb    <RERR
        lbra    rterr

* x op y: y is at S, x at S+8 and so is the result
r_rsub  lda     ,s
        eora    #$80
        sta     ,s
r_radd  leax    8,s
        ldy     #XM
        lbsr    unpack
        bne     ra1
        ldq     ,s              0 + y
        stq     8,s
        ldq     4,s
        stq     12,s
        bra     ra9
ra1     leax    ,s
        ldy     #YM
        lbsr    unpack
        bne     ra2
ra9     leas    8,s
        lbra    rtend
ra2     ldd     <XE
        subd    <YE
        bge     ra4
        pshs    d               x becomes the one with the larger exponent
        ldx     #XM
        ldb     #13
ra3     lda     ,x
        lde     13,x
        ste     ,x+
        sta     12,x
        decb
        bne     ra3
        puls    d
        negd
ra4     cmpd    #60
        bls     ra5
        ldb     #60
ra5     stb     <CNT
        ldy     #YM
ra6     ldb     <CNT            y as far right as that
        subb    #16
        blo     ra7
        stb     <CNT
        ldx     8,y
        ldq     4,y
        stq     6,y
        ldq     ,y
        stq     2,y
        clrd
        std     ,y
        cmpx    #0
        beq     ra6
        ldb     9,y
        orb     #1
        stb     9,y
        bra     ra6
ra7     tst     <CNT
        beq     ra8
        lbsr    shr
        dec     <CNT
        bra     ra7
ra8     lda     <XS
        eora    <YS
        bmi     rs1
        ldd     <XM+8
        addd    <YM+8
        std     <XM+8
        ldd     <XM+6
        adcd    <YM+6
        std     <XM+6
        ldd     <XM+4
        adcd    <YM+4
        std     <XM+4
        ldd     <XM+2
        adcd    <YM+2
        std     <XM+2
        ldd     <XM
        adcd    <YM
        std     <XM
        bra     fit
rs1     ldd     <XM+8
        subd    <YM+8
        std     <XM+8
        ldd     <XM+6
        sbcd    <YM+6
        std     <XM+6
        ldd     <XM+4
        sbcd    <YM+4
        std     <XM+4
        ldd     <XM+2
        sbcd    <YM+2
        std     <XM+2
        ldd     <XM
        sbcd    <YM
        std     <XM
        bcc     rs3
        com     <XS             y was larger: turned round. (The exponents
        clrd                    were equal, and the last 16 bits are 0)
        subd    <XM+6
        std     <XM+6
        ldd     #0
        sbcd    <XM+4
        std     <XM+4
        ldd     #0
        sbcd    <XM+2
        std     <XM+2
        ldd     #0
        sbcd    <XM
        std     <XM
rs3     ldd     <XM
        ord     <XM+2
        ord     <XM+4
        ord     <XM+6
        ord     <XM+8
        bne     fit
rzero   clrd
        clrw
        stq     8,s
        stq     12,s
        lbra    ra9
fit     leax    8,s
        ldy     #XM
        lbsr    pack
        lbra    ra9

r_rsqr  ldq     4,s
        leas    -8,s
        stq     4,s
        ldq     8,s
        stq     ,s
r_rmul  leax    8,s
        ldy     #XM
        lbsr    unpack
        beq     rzero
        leax    ,s
        ldy     #YM
        lbsr    unpack
        beq     rzero
        lda     <XS
        eora    <YS
        sta     <XS
        ldd     <XE
        addd    <YE
        subd    #1023+4
        std     <XE
        clrd
        clrw
        stq     <PR
        stq     <PR+4
        stq     <PR+8
        stq     <PR+12
        pshs    u
        ldu     #YM+8
        ldy     #PR+16
        lda     #4
        sta     <CNT
mu1     ldd     ,--u
        std     <MW
        beq     mu5
        clrd
        std     <CY
        ldx     #XM+8
mu2     ldd     ,--x
        std     <AW
        muld    <MW             it takes both as signed
        tst     <AW
        bpl     mu3
        addd    <MW
mu3     tst     <MW
        bpl     mu4
        addd    <AW
mu4     addw    ,--y
        adcd    #0
        addw    <CY
        adcd    #0
        stw     ,y
        std     <CY
        cmpx    #XM
        bne     mu2
        std     ,--y
        leay    8,y
        bra     mu6
mu5     leay    -2,y
mu6     dec     <CNT
        bne     mu1
        puls    u
        ldq     <PR+2
        stq     <XM
        ldq     <PR+6
        stq     <XM+4
        ldd     <PR+12
        ord     <PR+14
        beq     mu7
        ldd     #1
mu7     ord     <PR+10
        std     <XM+8
        lbra    fit

r_rdiv  leax    ,s
        ldy     #YM
        lbsr    unpack
        lbeq    badzer2
        leax    8,s
        ldy     #XM
        lbsr    unpack
        lbeq    rzero
        lda     <XS
        eora    <YS
        sta     <XS
        ldd     <XE
        subd    <YE
        addd    #1023-3
        std     <XE
        bsr     cmpxy
        bcc     dv1
        ldy     #XM
        andcc   #$FE
        lbsr    shl4
        ldd     <XE
        decd
        std     <XE
dv1     ldx     #PR             56 bits of the quotient
dv2     ldb     #1
        stb     ,x              (the 1 comes out after 8)
dv3     bsr     cmpxy
        bcs     dv4
        ldy     #XM
        bsr     subxy
        orcc    #1
        bra     dv5
dv4     andcc   #$FE
dv5     rol     ,x
        pshs    cc
        ldy     #XM
        andcc   #$FE
        lbsr    shl4
        puls    cc
        bcc     dv3
        leax    1,x
        cmpx    #PR+7
        bne     dv2
        ldd     <XM             is there more?
        ord     <XM+2
        ord     <XM+4
        ord     <XM+6
        beq     dv6
        ldd     #1
dv6     std     <XM+8
        clr     <XM
        ldq     <PR
        stq     <XM+1
        lda     <PR+4
        sta     <XM+5
        ldd     <PR+5
        std     <XM+6
        lbra    fit
badzer2 ldb     #3
        lbra    rterr
* the first four words of x and y: C if x is lower
cmpxy   ldd     <XM
        cmpd    <YM
        bne     cx9
        ldd     <XM+2
        cmpd    <YM+2
        bne     cx9
        ldd     <XM+4
        cmpd    <YM+4
        bne     cx9
        ldd     <XM+6
        cmpd    <YM+6
cx9     rts
subxy   ldd     <XM+6
        subd    <YM+6
        std     <XM+6
        ldd     <XM+4
        sbcd    <YM+4
        std     <XM+4
        ldd     <XM+2
        sbcd    <YM+2
        std     <XM+2
        ldd     <XM
        sbcd    <YM
        std     <XM
        rts

* x, the remainder; y, twice the root so far; PR, the rest of the number
r_sqrt  leax    ,s
        ldy     #XM
        lbsr    unpack
        lbeq    rtend
        tst     <XS
        bpl     sq2
        ldb     #11
        lbra    rterr
sq2     ldd     <XE
        subd    #1023
        asrd
        pshs    cc
        addd    #1023-3
        std     <XE
        lda     #10             54 bits of it, at the top
        puls    cc
        bcc     sq3
        inca
sq3     sta     <CNT
sq4     andcc   #$FE
        lbsr    shl4
        dec     <CNT
        bne     sq4
        ldq     <XM
        stq     <PR
        ldq     <XM+4
        stq     <PR+4
        clrd
        clrw
        stq     <XM
        stq     <XM+4
        stq     <YM
        stq     <YM+4
        lda     #55
        sta     <CNT
sq5     lda     #2              two more bits
sq6     pshs    a
        ldy     #PR
        andcc   #$FE
        lbsr    shl4
        ldy     #XM
        lbsr    shl4
        puls    a
        deca
        bne     sq6
        ldy     #YM
        orcc    #1
        lbsr    shl4
        lbsr    cmpxy
        bcs     sq7
        lbsr     subxy
        ldb     <YM+7
        eorb    #3
        bra     sq8
sq7     ldb     <YM+7
        eorb    #1
sq8     stb     <YM+7
        dec     <CNT
        bne     sq5
        ldd     <XM
        ord     <XM+2
        ord     <XM+4
        ord     <XM+6
        beq     sq9
        ldd     #1
sq9     std     <XM+8
        ldq     <YM
        stq     <XM
        ldq     <YM+4
        stq     <XM+4
        leax    ,s
        ldy     #XM
        lbsr    pack
        lbra    rtend

* below 0, 0 or above it, as x is below, at or above y
r_rcmp  leax    ,s
        bsr     nozero
        leax    8,s
        bsr     nozero
        lda     8,s
        eora    ,s
        bmi     rc3             the signs differ
        ldd     8,s
        cmpd    ,s
        bne     rc1
        ldd     10,s
        cmpd    2,s
        bne     rc1
        ldd     12,s
        cmpd    4,s
        bne     rc1
        ldd     14,s
        cmpd    6,s
        bne     rc1
        clrd
        bra     rc9
rc1     blo     rc2
        lda     8,s
        bra     rc4
rc2     lda     8,s
        coma
        bra     rc4
rc3     lda     8,s
rc4     bmi     rc5             A negative: x is lower
        ldd     #1
        bra     rc9
rc5     ldd     #-1
rc9     leas    16,s
        lbra    rtres
* -0 at X is 0
nozero  ldd     ,x
        cmpd    #$8000
        bne     nz9
        ldd     2,x
        ord     4,x
        ord     6,x
        bne     nz9
        std     ,x
nz9     rts
r_rneg  lda     ,s
        eora    #$80
        sta     ,s
        lbra    rtend
r_rabs  lda     ,s
        anda    #$7F
        sta     ,s
        lbra    rtend
r_rswp  leax    ,s
        ldb     #8
rw1     lda     ,x
        lde     8,x
        ste     ,x+
        sta     7,x
        decb
        bne     rw1
        lbra    rtend

* integers made reals: the top one, and one under a real
r_flt   ldd     ,s
        leas    -6,s
        leax    ,s
        bsr     cvt
        lbra    rtend
r_flt2  ldd     8,s
        std     <T1
        leax    ,s
        leas    -6,s
        leay    ,s
        ldw     #8
        tfm     x+,y+
        ldd     <T1
        leax    8,s
        bsr     cvt
        lbra    rtend
* D: a real at X
cvt     sta     <XS
        bpl     cv1
        negd
cv1     cmpd    #0
        beq     cv9
        ldw     #1023+15
cv2     tsta
        bmi     cv3
        asld
        decw
        bra     cv2
cv3     anda    #$7F
        pshs    a
        asld
        asld
        asld
        asld
        asld
        std     2,x
        puls    a
        lsra
        lsra
        lsra
        sta     <T0
        tfr     w,d
        asld
        asld
        asld
        asld
        orb     <T0
        tst     <XS
        bpl     cv4
        ora     #$80
cv4     std     ,x
        clrd
        std     4,x
        std     6,x
        rts
cv9     std     ,x
        std     2,x
        std     4,x
        std     6,x
        rts

r_trunc ldb     #20
        bra     tn0
r_round ldb     #12
tn0     stb     <ANY            the error, and which it is
        leax    ,s
        ldy     #XM
        lbsr    unpack
        beq     tn8
        ldd     <XE
        subd    #1023
        cmpd    #-1
        blt     tn8
        cmpd    #15
        bgt     tn9
        negb
        addb    #20
        stb     <CNT
        ldq     <XM
tn1     lsrd
        rorw
        dec     <CNT
        bne     tn1
        tfr     w,d             C: the first bit after the point
        bcc     tn2
        lde     <ANY
        cmpe    #12
        bne     tn2
        incd
        beq     tn9
tn2     tst     <XS
        bmi     tn3
        cmpd    #32767
        bhi     tn9
        bra     tn7
tn3     cmpd    #32768
        bhi     tn9
        negd
tn7     leas    8,s
        lbra    rtres
tn8     clrd
        bra     tn7
tn9     ldb     <ANY
        lbra    rterr

* for the library: scale(x, n), x times 2 to the n; expo(x)
r_scale leax    2,s
        ldy     #XM
        lbsr    unpack
        lbeq    drop2
        ldd     <XE
        addd    ,s
        std     <XE
        leax    2,s
        lbsr    pack
        lbra    drop2
r_expo  leax    ,s
        ldy     #XM
        lbsr    unpack
        beq     tn8
        ldd     <XE
        subd    #1022
        bra     tn7
* x may be given to ln, to exp
r_lnok  ldd     ,s
        bmi     ln1
        ord     2,s
        ord     4,s
        ord     6,s
        lbne    rtend
ln1     ldb     #10
        lbra    rterr
r_expok ldd     ,s
        lbmi    rtend
        cmpd    #$4086          709.7827...
        lblo    rtend
        bhi     ek1
        ldd     2,s
        cmpd    #$2E42
        lblo    rtend
        bhi     ek1
        ldd     4,s
        cmpd    #$FEFA
        lblo    rtend
ek1     ldb     #26
        lbra    rterr

* ------------------------------------------------- reals and their digits
* Exact: a real is a whole number times a power of 2, and so has an end in
* decimal too. At most DMAX digits are kept.
DMAX    equ     800
dstart  ldd     <HTOP           in the free memory
        addd    #64
        std     <DB
        addd    #DMAX+4+120
        pshs    d
        tfr     s,d
        subd    ,s++
        bcc     dt1
        ldb     #25
        lbra    rterr
dt1     clrd
        std     <DN
        std     <DPT
        sta     <STICKY
        rts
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
dfrom   ldd     <XE
        subd    #1075
        std     <XE             times 2 to the XE
        lda     #7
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
* only the first D digits, rounded, a half away from 0
dround  tsta
        bpl     do1
        clrd
        std     <DN
        rts
do1     cmpd    <DN
        bhs     df9
        std     <DN
        ldx     <DB
        leax    d,x
        lda     ,x
        cmpa    #5
        lblo    dtrim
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

* wrr(x, w, d, f)
r_wrr   ldd     ,s
        std     <FID
        ldd     4,s
        lbsr    width
        ldd     2,s
        cmpd    #-32767
        beq     wr1
        cmpd    #0
        bgt     wr0
        ldb     #23
        lbra    rterr
wr0     cmpd    #300
        ble     wr1
        ldd     #300
wr1     std     <FD
        lbsr    wfile
        lbsr    dstart
        ldd     #1
        std     <DPT
        leax    6,s
        ldy     #XM
        lbsr    unpack
        beq     wr2
        clrd
        std     <DPT
        lbsr    dfrom
wr2     clrd
        std     <IX
        lda     <FD
        lbmi    wre
* fixed point
        ldd     <DPT
        addd    <FD
        lbsr    dround
        bsr     wrsign
        ldd     <DPT
        bgt     wr3
        ldd     #1
wr3     addd    <FD
        incd
        bsr     wrpad
        ldd     <DPT
        bgt     wr4
        std     <IX
        lda     #'0
        lbsr    putc
        bra     wr5
wr4     bsr     wrdig
wr5     lda     #'.
        lbsr    putc
        ldd     <FD
        bsr     wrdig
drop14  leas    14,s
        lbra    rtend
* a minus only before a number that is not 0
wrsign  ldd     <DN
        bne     wg9
        clr     <XS
wg9     rts
* blanks before D characters and a minus, and the minus
wrpad   tst     <XS
        bpl     wp1
        incd
wp1     std     <WLEN
        ldx     <FID
        ldd     <WWID
        subd    <WLEN
        ble     wp3
        tfr     d,y
        lda     #32
wp2     lbsr    putc
        leay    -1,y
        bne     wp2
wp3     tst     <XS
        bpl     wg9
        lda     #'-
        lbra    putc
* D digits from number IX on
wrdig   tfr     d,y
wd2     ldx     <DB
        ldd     <IX
        bmi     wd3
        cmpd    <DN
        bhs     wd3
        lda     d,x
        adda    #'0
        bra     wd4
wd3     lda     #'0
wd4     ldx     <FID
        lbsr    putc
        ldd     <IX
        incd
        std     <IX
        leay    -1,y
        bne     wd2
        rts
* floating point
wre     ldd     <WWID
        subd    #7
        bgt     we1
        ldd     #1
we1     cmpd    #300
        ble     we2
        ldd     #300
we2     std     <FD
        ldd     <DPT            a third digit of the exponent takes one of
        decd                    the fraction's
        bpl     we3
        negd
we3     cmpd    #100
        blo     we6
        bne     we5
        tst     <DPT            1e-100, unless it is rounded to 1e-99
        bpl     we5
        ldw     <FD
        incw
        cmpw    <DN
        bhs     we5
        ldx     <DB
we4     lda     ,x+
        cmpa    #9
        bne     we5
        decw
        bne     we4
        lda     ,x
        cmpa    #5
        bhs     we6
we5     ldd     <FD
        cmpd    #1
        beq     we6
        decd
        std     <FD
we6     ldd     <FD
        incd
        lbsr    dround
        lbsr     wrsign
        ldd     <DPT
        decd
        std     <DPT            the exponent
        bpl     we7
        negd
we7     std     <T1
        ldd     <FD
        addd    #6
        ldx     <T1
        cmpx    #100
        blo     we8
        incd
we8     tst     <XS             a blank if there is no minus
        bmi     we9
        incd
we9     lbsr     wrpad
        tst     <XS
        bmi     we10
        lda     #32
        ldx     <FID
        lbsr    putc
we10    ldd     #1
        lbsr     wrdig
        lda     #'.
        lbsr    putc
        ldd     <FD
        lbsr     wrdig
        lda     #'e
        lbsr    putc
        lda     #'+
        tst     <DPT
        bpl     we11
        lda     #'-
we11    lbsr    putc
        ldd     <T1
        lbsr    digits
        cmpx    #NUMEND-1
        bne     we12
        lda     #'0
        sta     ,-x
we12    tfr     x,y
we13    lda     ,y+
        ldx     <FID
        lbsr    putc
        cmpy    #NUMEND
        bne     we13
        lbra    drop14

* rdr(f): a real
r_rdr   puls    x
        stx     <FID
        lbsr    blanks
        lbsr    dstart
        ldx     <FID
        clrd
        sta     <XS
        std     <T1             the exponent
        lda     f.elt+1,x
        cmpa    #'+
        beq     rr1
        cmpa    #'-
        bne     rr2
        sta     <XS
        com     <XS             (- is $2D)
rr1     clr     f.state,x
rr2     lbsr    needdig
rr3     lbsr     adddig
        beq     rr4
        ldd     <DPT
        incd
        std     <DPT
rr4     lbsr    nextdig
        blo     rr3
        cmpa    #'.-'0
        bne     rr6
        clr     f.state,x
        lbsr    needdig
rr5     lbsr     adddig
        bne     rr5a
        ldd     <DPT            a 0 before the first other digit
        decd
        std     <DPT
rr5a    lbsr    nextdig
        blo     rr5
rr6     anda    #$DF
        cmpa    #('e-'0)&$DF
        bne     rr10
        clr     f.state,x
        clr     <NEG
        lbsr    peek
        cmpa    #'+
        beq     rr7
        cmpa    #'-
        bne     rr8
        inc     <NEG
rr7     clr     f.state,x
rr8     lbsr    needdig
rr9     clr     f.state,x
        pshs    a
        ldd     <T1
        cmpd    #1000
        bhs     rr9a
        muld    #10
        tfr     w,d
        addb    ,s
        adca    #0
        std     <T1
rr9a    leas    1,s
        bsr     nextdig
        blo     rr9
        tst     <NEG
        beq     rr10
        ldd     #0
        subd    <T1
        std     <T1
rr10    leas    -8,s
        lbsr    dtrim
        ldd     <DN
        beq     rr0
        ldd     <DPT
        addd    <T1
        std     <DPT
        cmpd    #-330
        blt     rr0
        ldb     #27
        stb     <RERR
        ldd     <DPT
        cmpd    #310
        lbgt    toolarge
        bsr     dreal
        leax    ,s
        ldy     #XM
        lbsr    pack
        ldb     #26
        stb     <RERR
        lbra    rtend
rr0     clrd
        clrw
        stq     ,s
        stq     4,s
        lbra    rtend
* digit A at the end, and the character is taken; Z if it is a leading 0
adddig  clr     f.state,x
        ldw     <DN
        bne     ag1
        tsta
        beq     ag9
ag1     cmpw    #DMAX
        blo     ag2
        ora     <STICKY
        sta     <STICKY
        lda     #1              (not Z)
        rts
ag2     pshs    x
        ldx     <DB
        addr    w,x
        sta     ,x
        incw
        stw     <DN
        puls    x
        lda     #1
ag9     rts
* the next character less '0 in A; lower than 10 if it is a digit
nextdig lbsr    peek
        suba    #'0
        cmpa    #10
        rts
needdig bsr     nextdig
        blo     ag9
        ldb     #17
        lbra    rterr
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
        end

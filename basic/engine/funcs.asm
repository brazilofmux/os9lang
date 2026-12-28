* The functions of SINGLEs. x is reduced to where a short polynomial does, which is
* worked out in fixed point; on a 6309 that beats CORDIC (docs/design.md). They are
* within about 1 in 2^30 of the truth, so what is stored is nearly always the
* nearest SINGLE.
*
* The tables are made by tools/coef.py.
*
* They are not in the engine, which would be too large: pasm.py puts this, in a page
* of the code, in each program that uses one of them. They find the engine through
* the jumps of links.asm.
BASIC   equ     1
        include defs.asm
        include bdefs.asm
SBIAS   equ     $207F           as in single.asm
ZONE    equ     14              a print zone
        org     0
        ifdef   AUX
* For a 6809 this is a page of its own, that comes into one of the program's windows; with what does not fit in
* brun there: these two are at AUXF and AUXS, see brun.asm
        include links.asm
        ifne    *-AUXF
        error   AUXF is wrong
        endc
        fdb     fmtf
        fdb     sdiv
        fdb     r_init
        fdb     r_prz
        fdb     errline
        endc
* the functions, as in pcode.txt after %rr funcs
        include funcs.inc

rtovf   ldb     #E.OVF
        lbra    rterr
fpush   ldx     #FTMP
        lbra    sload
dup6    puls    x
        ldq     2,s
        pshsw
        pshs    d
        ldd     4,s
        pshs    d
        jmp     ,x
* sin r / r in r^2 to (pi/4)^2: error 2^-37.7
t_sin   fcb     4
        fqb     $000016CB
        fqb     $0006803C
        fqb     $01111107
        fqb     $15555555
        fqb     $80000000
* signs, the lowest first: +-+-+
* cos r in r^2: error 2^-34.3
t_cos   fcb     4
        fqb     $0000CC83
        fqb     $002D80F0
        fqb     $055554EA
        fqb     $3FFFFFF8
        fqb     $80000000
* signs, the lowest first: +-+-+
* atn t / t in t^2 to tan(pi/8)^2: error 2^-35.4
t_atn   fcb     6
        fqb     $0606795F
        fqb     $0AD2E945
        fqb     $0E21BEBA
        fqb     $1247CA72
        fqb     $19998FDB
        fqb     $2AAAAA90
        fqb     $80000000
* signs, the lowest first: +-+-+-+
* 2^r from -1/2 to 1/2: error 2^-34.5
t_exp   fcb     7
        fqb     $00008060
        fqb     $000511B2
        fqb     $002BB0EF
        fqb     $013B29D9
        fqb     $071AC237
        fqb     $1EBFBE0B
        fqb     $58B90BFC
        fqb     $80000000
* signs, the lowest first: ++++++++
* ln m / 2f in f^2, f = (m-1)/(m+1): error 2^-37.8
t_log   fcb     4
        fqb     $0F1D4F71
        fqb     $12432EB5
        fqb     $1999A9BC
        fqb     $2AAAAA9B
        fqb     $80000000
* signs, the lowest first: +++++
k_pio2  fdb     SBIAS+0         pi/2
        fqb     $C90FDAA2
k_pio4  fdb     SBIAS-1         pi/4
        fqb     $C90FDAA2
k_l2e   fdb     $B8AA,$3B29,$5C18  1/ln 2 * 2^47
k_ln2h  fdb     SBIAS-1         ln 2, its first 20 bits
        fqb     $B1721000
k_ln2l  fdb     SBIAS-22         and the rest
        fqb     $FEFA39EF
* 2/pi, after 40 bits of 0
k_2opi  fcb     $00,$00,$00,$00,$00,$A2,$F9,$83
        fcb     $6E,$4E,$44,$15,$29,$FC,$27,$57
        fcb     $D1,$F5,$34,$DD,$C0,$DB,$62,$95
        fcb     $99,$3C,$43,$90,$41,$FE,$51,$63
        fcb     $AB,$DE,$BB
k_one   fdb     SBIAS
        fqb     $80000000

* the number of 6 bytes at X, pushed
kload   puls    d
        std     <SRET
        ldq     2,x
        pshsw
        pshs    d
        ldd     ,x
        pshs    d
        jmp     [SRET]
* the number with mantissa Q and exponent SEXP, pushed
pushq   puls    x
        pshsw
        pshs    d
        ldd     <SEXP
        pshs    d
        jmp     ,x
* a b becomes b a
swap6   puls    x
        ldd     ,s
        ldw     6,s
        stw     ,s
        std     6,s
        ldd     2,s
        ldw     8,s
        stw     2,s
        std     8,s
        ldd     4,s
        ldw     10,s
        stw     4,s
        std     10,s
        jmp     ,x
* a number from 0 to 1, popped: Q is 2^32 times it
tofix   ldd     2,s
        beq     tx0
        anda    #$7F
        tfr     d,w
        ldd     #SBIAS-1
        subr    w,d
        cmpd    #32
        bhs     tx0
        leay    2,s
        lbsr    sshiftj
        bra     tx1
tx0     clrd
        clrw
tx1     puls    x
        leas    6,s
        jmp     ,x
* unsigned: D, which is also at \1, by the word at \2,X; D has the high half, W the
* low one
UMUL    macro
        muld    \2,x
        tst     \1
        bpl     *+4             (each addd has 2 bytes)
        addd    \2,x
        tst     \2,x
        bpl     *+4
        addd    \1
        endm
* the high half of Q by the 32 bits at X
mulh    stq     <FM
        UMUL    <FM,0
        stq     <FR
        ldd     <FM
        UMUL    <FM,2
        bsr     mh1
        ldd     <FM+2
        UMUL    <FM+2,0
        bsr     mh1
        ldq     <FR
        rts
mh1     addd    <FR+2
        std     <FR+2
        bcc     mh2
        inc     <FR+1
        bne     mh2
        inc     <FR
mh2     rts
* the polynomial at X in FZ, 2^32 times the variable: Q is 2^31 times its value. Its
* signs take turns if PSGN is not 0
poly    lda     ,x+
        sta     <SCNT
        ldq     ,x
        leax    4,x
po1     pshs    x
        ldx     #FZ
        bsr     mulh
        puls    x
        tst     <PSGN
        bne     po2
        addw    2,x
        adcd    ,x
        bra     po3
po2     stq     <FR
        ldq     ,x
        subw    <FR+2
        sbcd    <FR
po3     leax    4,x
        dec     <SCNT
        bne     po1
        rts
* r on the stack becomes the polynomial at X of its square
square  puls    d
        std     <FRET
        stx     <PX
        lbsr    dup6
        lbsr    smul
        lbsr     tofix
        stq     <FZ
        ldx     <PX
        bsr     poly
        ldx     #SBIAS
        stx     <SEXP
        lbsr    snorm
        lbsr     pushq
        jmp     [FRET]
* r, at most pi/4 either way, becomes sin r, cos r
ksin    puls    d
        std     <KRET
        lbsr    dup6
        lda     #1
        sta     <PSGN
        leax    t_sin,pcr
        bsr     square
        lbsr    smul
        jmp     [KRET]
kcos    puls    d
        std     <KRET
        lda     #1
        sta     <PSGN
        leax    t_cos,pcr
        bsr     square
        jmp     [KRET]

* x becomes r, at most pi/4 either way, and QUAD: x = r + QUAD * pi/2. For x from
* 1/2: x * 2/pi is worked out with those of 2/pi's bits that count, so r is as
* good for 1E30 as it is for 1
RW      equ     WORK            13 bytes of 2/pi
RR      equ     WORK+24         the product, 12 bytes, and room for carries before
reduce  puls    d
        std     <KRET
        clr     <QUAD
        ldd     ,s
        lbeq    rd9
        sta     <NEG
        anda    #$7F
        subd    #SBIAS
        cmpd    #-1
        lblt    rd9
        cmpd    #160
        lbgt     rdbad
        stu     <USAV
        addd    #7              the first bit that we need
        pshs    b
        lsrb
        lsrb
        lsrb
        leax    k_2opi,pcr
        abx
        ldu     #RW
        ldb     #13
rd1     lda     ,x+
        sta     ,u+
        decb
        bne     rd1
        puls    b
        andb    #7
        beq     rd4
rd2     ldx     #RW+13
        lda     #13
        andcc   #$FE
rd3     rol     ,-x
        deca
        bne     rd3
        decb
        bne     rd2
rd4     ldx     #RR-8
        clrd
        clrw
        stq     ,x
        stq     4,x
        stq     8,x
        stq     12,x
        stq     16,x
        ldd     4,s             the mantissa's low half by all, then its high one
        std     <FM
        ldx     #RW+12
        ldu     #RR+12
        lbsr     rdmul
        ldd     2,s
        std     <FM
        ldx     #RW+12
        ldu     #RR+10
        lbsr     rdmul
        leas    6,s
        lda     RR              the top 2 bits: which quarter
        clrb
        lsla
        rolb
        lsla
        rolb
        stb     <QUAD
        ldb     #2
rd5     ldx     #RR+8
        lda     #8
rd6     rol     ,-x
        deca
        bne     rd6
        decb
        bne     rd5
        ldx     #SBIAS-1
        ldq     RR
        tsta
        bpl     rd7
        inc     <QUAD           past the middle: back from the next one
        leax    $8000,x
        com     RR+4
        com     RR+5
        com     RR+6
        com     RR+7
        comd
        comw
rd7     tstd                    its first bit to the top
        bne     rd8
        tstw
        beq     rd8
        tfr     w,d
        ldw     RR+4
        pshs    d
        ldd     RR+6
        std     RR+4
        puls    d
        leax    -16,x
rd8     tstd
        bmi     rd8b
rd8a    asl     RR+5
        rol     RR+4
        rolw
        rold
        leax    -1,x
        bpl     rd8a
rd8b    stx     <SEXP
        ldu     <USAV
        lbsr    pushq
        leax    k_pio2,pcr
        lbsr    kload
        lbsr    smul
        lda     <NEG
        bpl     rd9
        ldd     ,s              of -x: the other way
        beq     rd8c
        eora    #$80
        std     ,s
rd8c    neg     <QUAD
rd9     jmp     [KRET]
rdbad   ldb     #5
        lbra    rterr
* the word FM by all of RW from its end, X, into the product that ends at U
rdmul   lda     #6
        sta     <SCNT
rm1     leax    -2,x
        leau    -2,u
        cmpu    #RR-2
        blo     rm9
        ldd     <FM
        UMUL    <FM,0
        addw    ,u
        stw     ,u
        adcd    -2,u
        std     -2,u
        bcc     rm3
        pshs    u
        leau    -2,u
rm2     ldd     ,--u
        incd
        std     ,u
        beq     rm2
        puls    u
rm3     dec     <SCNT
        bne     rm1
rm9     rts

r_cos   lbsr    reduce
        inc     <QUAD
        bra     sin1
r_sin   lbsr    reduce
sin1    lda     <QUAD
        bita    #1
        bne     sin2
        lbsr    ksin
        bra     sin3
sin2    lbsr    kcos
sin3    lda     <QUAD
        bita    #2
        beq     fend
negend  ldd     ,s
        beq     fend
        eora    #$80
        std     ,s
fend    lbra    rtend
r_tan   lbsr    reduce
        lbsr    dup6
        lbsr    kcos
        lbsr    swap6
        lbsr    ksin
        lda     <QUAD
        bita    #1
        bne     tan1
        lbsr    swap6           sin / cos
        lbsr    sdiv
        bra     fend
tan1    lbsr    sdiv            - cos / sin
        bra     negend

r_atn   lda     ,s
        sta     <QUAD           its sign
        anda    #$7F
        sta     ,s
        clr     <INV
        ldd     ,s
        cmpd    #SBIAS
        blo     at1
        inc     <INV            from 1 up: pi/2 less that of 1/x
        leax    k_one,pcr
        lbsr    kload
        lbsr    swap6
        lbsr    sdiv
at1     clr     <ADD4
        ldd     ,s
        cmpd    #SBIAS-2
        blo     at3
        bhi     at2
        ldd     2,s
        cmpd    #$D414          tan(pi/8)
        blo     at3
at2     inc     <ADD4           pi/4 more than that of (t-1)/(t+1)
        bsr     mobius
at3     lbsr    dup6
        lda     #1
        sta     <PSGN
        leax    t_atn,pcr
        lbsr    square
        lbsr    smul
        tst     <ADD4
        beq     at4
        leax    k_pio4,pcr
        lbsr    kload
        lbsr    sadd
at4     tst     <INV
        beq     at5
        leax    k_pio2,pcr
        lbsr    kload
        lbsr    swap6
        lbsr    ssub
at5     tst     <QUAD
        lbmi     negend
        lbra    rtend
* t becomes (t-1)/(t+1)
mobius  puls    d
        std     <FRET
        lbsr    dup6
        leax    k_one,pcr
        lbsr    kload
        lbsr    ssub
        lbsr    swap6
        leax    k_one,pcr
        lbsr    kload
        lbsr    sadd
        lbsr    sdiv
        jmp     [FRET]

r_log   ldd     ,s
        ble     fbad
        bsr     ln
        lbra    rtend
fbad    ldb     #5
        lbra    rterr
ln      puls    d
        std     <KRET
        ldd     ,s
        subd    #SBIAS
        std     <EXPN
        ldd     #SBIAS          from 1 to 2, or from sqrt(1/2) to sqrt(2)
        std     ,s
        ldd     2,s
        cmpd    #$B505
        blo     ln1
        ldd     <EXPN
        incd
        std     <EXPN
        ldd     #SBIAS-1
        std     ,s
ln1     bsr     mobius
        ldd     ,s
        beq     ln2
        lbsr    dup6
        clr     <PSGN
        leax    t_log,pcr
        lbsr    square
        lbsr    smul
        ldd     ,s
        incd
        std     ,s
ln2     ldd     <EXPN
        beq     ln3
        leax    k_ln2l,pcr
        bsr     ntimes
        lbsr    sadd
        ldd     <EXPN
        leax    k_ln2h,pcr
        bsr     ntimes
        lbsr    sadd
ln3     jmp     [KRET]
* D times the number at X, pushed
ntimes  pulsw
        stw     <FRET
        stx     <PX
        lbsr    i2fs
        ldx     <PX
        lbsr    kload
        lbsr    smul
        jmp     [FRET]

r_exp   bsr     expo
        lbra    rtend
expo    puls    d
        std     <KRET
        lda     ,s
        sta     <NEG
        ldd     ,s
        anda    #$7F
        cmpd    #SBIAS+12
        blo     ex1
        tst     <NEG
        bpl     exovf
        clrd                    far too small
        std     ,s
        std     2,s
        std     4,s
        jmp     [KRET]
exovf   ldb     #E.OVF
        lbra    rterr
* |x| / ln 2, to 48 bits, in FR and FZ: 2 + e bits of it are before the point
ex1     ldq     2,s
        stq     <FM
        leax    k_l2e,pcr
        UMUL    <FM,4
        std     <FZ
        ldd     <FM
        UMUL    <FM,0
        stq     <FR
        ldd     <FM+2
        UMUL    <FM+2,2
        addd    <FZ
        std     <FZ
        bcc     ex2
        ldd     <FR+2
        addd    #1
        std     <FR+2
        bcc     ex2
        ldd     <FR
        incd
        std     <FR
ex2     ldd     <FM
        UMUL    <FM,2
        lbsr     exadd
        ldd     <FM+2
        UMUL    <FM+2,0
        lbsr     exadd
        clrd
        std     <EXPN
        ldd     ,s
        anda    #$7F
        subd    #SBIAS-2
        bmi     ex4
        beq     ex3a
        stb     <SCNT
        ldq     <FR
ex3     asl     <FZ+1
        rol     <FZ
        rolw
        rold
        rol     <EXPN+1
        rol     <EXPN
        dec     <SCNT
        bne     ex3
        bra     ex5
ex3a    ldq     <FR
        bra     ex5
ex4     negd                    small: only a fraction
        cmpd    #32
        bhs     ex4a
        ldy     #FR-2
        lbsr    sshiftj
        bra     ex5
ex4a    clrd
        clrw
* 2^EXPN by 2^Q, but with Q from -1/2 to 1/2
ex5     clr     <PSGN
        tsta
        bpl     ex5a
        com     <PSGN
        comd
        comw
        addw    #1
        adcd    #0
        ldx     <EXPN
        leax    1,x
        stx     <EXPN
ex5a    stq     <FZ
        tst     <NEG
        bpl     ex6
        com     <PSGN
        ldd     <EXPN
        negd
        std     <EXPN
ex6     leax    t_exp,pcr
        lbsr    poly
        ldx     <EXPN
        leax    SBIAS,x
        stx     <SEXP
        lbsr    snorm
        stq     2,s
        ldd     <SEXP
        std     ,s
        jmp     [KRET]
exadd   addw    <FZ
        stw     <FZ
        adcd    <FR+2
        std     <FR+2
        bcc     exa1
        ldd     <FR
        incd
        std     <FR
exa1    rts

* pow(x, y)
r_pow   ldd     ,s
        lbeq    pw1
        ldd     6,s
        bne     pw0
        lda     ,s              0 to a power
        lbmi    fbad
        leas    6,s
        lbra    rtend
pw0     clr     <INV            the result's sign
        ldd     ,s
        anda    #$7F
        tfr     d,w
        ldd     #SBIAS+15
        subr    w,d
        bmi     pwa             32768 or more
        cmpd    #16
        lbhs    pw2             less than 1
        tfr     s,y
        lbsr    sshiftj
        tstw
        lbne    pw2
        std     <EXPN           a whole number
        bitb    #1
        beq     pw3
        lda     6,s
        anda    #$80
        sta     <INV
        bra     pw3
pwa     negd                    odd? The bit for 1 goes to the top
        addd    #15
        cmpd    #31
        bhi     pwb
        stb     <SCNT
        ldq     2,s
pwc     addr    w,w
        rold
        dec     <SCNT
        bne     pwc
        tstw
        bne     pw2
        tstd
        beq     pwb
        cmpd    #$8000
        bne     pw2
        lda     6,s
        anda    #$80
        sta     <INV
pwb     ldd     #1000           (more than 64)
        std     <EXPN
pw3     lda     6,s
        anda    #$7F
        sta     6,s
        ldd     <EXPN
        cmpd    #64
        bhi     pw5
        lda     ,s
        sta     <QUAD
        leas    6,s
        leax    k_one,pcr       up to 64: squares and products
        lbsr    kload
        lbsr    swap6
pw6     lsr     <EXPN+1         result, base
        bcc     pw7
        lbsr    swap6
        leax    6,s
        lbsr    kload
        lbsr    smul
        lbsr    swap6
pw7     tst     <EXPN+1
        beq     pw8
        lbsr    dup6
        lbsr    smul
        bra     pw6
pw8     leas    6,s
        tst     <QUAD
        bpl     pw9
        ldd     ,s
        beq     pw9
        leax    k_one,pcr
        lbsr    kload
        lbsr    swap6
        lbsr    sdiv
pw9     lda     <INV
        beq     pw10
        lbra    negend
pw10    lbra    rtend
pw2     tst     6,s             not whole
        lbmi    fbad
pw5     lbsr    swap6           e to the y ln x
        lbsr    ln
        lbsr    smul
        lbsr    expo
        bra     pw9
pw1     leas    12,s            to the power 0
        leax    k_one,pcr
        lbsr    kload
        lbra    rtend

r_sqr   ldd     ,s
        lbeq     sq9
        lbmi    fbad
* 14 bits by the school's method, then twice Newton's, which doubles them
        subd    #SBIAS
        tfr     d,x
        ldq     2,s
        exg     x,d
        asra
        rorb                    half the exponent; carry if it was odd
        exg     x,d
        bcs     sq1
        lsrd
        rorw
sq1     stx     <EXPN
        stq     <FM
        clrd
        std     <STMP           the root so far
        ldw     <FM
        lda     #14
        sta     <SCNT
        clra
sq2     addr    w,w
        rold
        addr    w,w
        rold
        pshs    d
        ldd     <STMP
        lsld
        lsld
        incd
        cmpd    ,s
        bhi     sq3
        ldx     ,s
        subr    d,x
        stx     ,s
        ldd     <STMP
        lsld
        incd
        bra     sq4
sq3     ldd     <STMP
        lsld
sq4     std     <STMP
        ldb     <SCNT
        cmpb    #7
        bne     sq5
        ldw     <FM+2           the other half
sq5     puls    d
        dec     <SCNT
        bne     sq2
        ldd     <STMP
        lbsr    i2fs
        ldd     <EXPN
        addd    #SBIAS
        std     ,s
        bsr     newton
        bsr     newton
        ldq     2,s
        stq     8,s
        ldd     ,s
        std     6,s
        leas    6,s
sq9     lbra    rtend
* x y becomes x (y + x/y) / 2
newton  puls    d
        std     <FRET
        leax    6,s
        lbsr    kload
        leax    6,s
        lbsr    kload
        lbsr    sdiv
        lbsr    sadd
        ldd     ,s
        decd
        std     ,s
        jmp     [FRET]

* INT rounds down, FIX to 0
r_fix   clr     <PSGN
        bra     int1
r_int   lda     ,s
        sta     <PSGN
int1    ldd     ,s
        beq     int9
        anda    #$7F
        tfr     d,w
        ldd     #SBIAS+30
        subr    w,d
        bmi     int9            whole anyway
        cmpd    #31
        bls     int2
        ldd     #31
int2    tfr     s,y             one bit after the point, which also has the rest
        lbsr    sshiftj
        lsrd
        rorw
        bcc     int3
        tst     <PSGN
        bpl     int3
        addw    #1
        adcd    #0
int3    ldx     #SBIAS+31
        tst     ,s
        bpl     int4
        leax    $8000,x
int4    stx     <SEXP
        leas    6,s
        lbsr    snorm
        lbsr    pushq
int9    lbra    rtend
r_absf  lda     ,s
        anda    #$7F
        sta     ,s
        lbra    rtend
* SGN of an integer, or of a SINGLE's first word
r_sgn   puls    d
        tstd
        beq     sg9
        bmi     sg1
        ldd     #1
        bra     sg9
sg1     ldd     #-1
sg9     lbra    rtres
r_csng  ldx     #FTMP
        lbsr    sstore
        lbcs    rtovf
        lbsr    fpush
        lbra    rtend

* QuickBASIC's random numbers: SEED * $FD43FD + $C39EC3 in 24 bits, over 2^24
r_rndx  ldd     ,s              RND(x): below 0 its bits are a new seed, 0 the last
        beq     rn2             number again
        bpl     rn1
        ldx     #FTMP
        lbsr    sstore
        lbcs    rtovf
        ldb     FTMP
        clra
        addd    FTMP+2
        std     <SEED+1
        lda     FTMP+1
        adca    #0
        sta     <SEED
        bra     rnd1
rn1     leas    6,s
        bra     rnd1
rn2     leas    6,s
        bra     rnd2
r_rnd   equ     *
rnd1    lda     <SEED+2
        ldb     #$FD
        mul
        stb     <STMP
        lda     <SEED
        ldb     #$FD
        mul
        addb    <STMP
        stb     <STMP
        ldd     <SEED+1
        muld    #$43FD
        tst     <SEED+1
        bpl     rnd1a
        addd    #$43FD
rnd1a   addb    <STMP
        addw    #$9EC3
        adcb    #$C3
        stb     <SEED
        stw     <SEED+1
rnd2    ldx     #SBIAS-1
        stx     <SEXP
        lda     <SEED
        ldb     <SEED+1
        lde     <SEED+2
        clrf
        lbsr    snorm
        lbsr    pushq
        bra     rtend
* RANDOMIZE x: from the top of x as a DOUBLE
r_seed  clrd
        clrw
        ldx     ,s
        beq     rz1
        ldq     2,s
        lsld                    20 bits after the leading 1
        lsrd
        ldb     #11
        stb     <SCNT
        ldb     3,s
rz2     lsrd
        rorw
        dec     <SCNT
        bne     rz2
        pshs    d
        ldd     2,s             the exponent
        anda    #$7F
        subd    #SBIAS-1023
        lsld
        lsld
        lsld
        lsld
        addd    ,s++
        tst     ,s
        bpl     rz1
        ora     #$80
rz1     eorr    w,d
        std     <SEED
        leas    6,s
        bra     rtend
* TIMER: seconds since midnight
r_timer ldx     #WORK
        SYS     $15             F$Time
        lda     WORK+3
        ldb     #60
        mul
        addb    WORK+4
        adca    #0
        muld    #60
        pshs    d
        ldb     WORK+5
        clra
        addr    d,w
        puls    d
        adcd    #0
        ldx     #SBIAS+31
        stx     <SEXP
        bsr     snorm
        lbsr    pushq
        bra     rtend

* the jumps into the engine. pasm.py leaves them out: strs.asm's come right behind this, and
* they are the same ones
        ifdef   AUX
        include fmtf.asm
        include init.asm
        include prz.asm
errline equ     *
        include errline.asm
        include inexec.asm
        include digits.asm
        include srange.asm
        include sdiv.asm
        else
        include links.asm
        endc

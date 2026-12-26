* PRINT USING, a part of extra.asm. The rules are QBasic's, taken from what it prints:
* a value's field is the next one of the format, which begins again when it is used up;
* the text before it is written first, and what is after it, up to the next field, at once.
* use(value, kind, format, place): kind is 0 for a string, 'E or 'D for a number, whose
* text as from STR$ is the value, and -1 for no value at all. Format is a variable's
* address, and place an INTEGER's: how far it is used, + $8000 once a field was found

* where Y points
UFMT    equ     0               the format, its end, and the next of it
UEND    equ     2
UPTR    equ     4
UPLC    equ     6               address of place
UANY    equ     8               $80: a field was found
UKND    equ     9
USTA    equ     10              where a field may begin
UWID    equ     12              a string's field: its width, -1 for all
PLUS    equ     14              a number's: + before it
STAR    equ     15              **
DOLL    equ     16              $$
COMM    equ     17              a comma
UTOT    equ     18              characters before the point
UDOT    equ     19
UDEC    equ     20              digits after it
UEXP    equ     21              the exponent's: 0, 2, 3
TRAI    equ     22              + or - after it
UNEG    equ     23              the number: 0.DDD... * 10^UPT
USIG    equ     24              how many digits it had; 0: it is 0
UDIG    equ     25
UPT     equ     41
USV     equ     43              both as they were
UWHO    equ     61              digits before the point
UROOM   equ     62              room for them
ULEN    equ     63
UTMP    equ     64
UPCT    equ     65              too wide even for %
UZER    equ     66              a 0 before the point
USGN    equ     67              what stands before it, or 0
UOUT    equ     68
UV      rmb     118

BLANK   fcb     32

r_use   leay    UV,pcr
        puls    x
        stx     UPLC,y
        puls    x
        ldq     ,x
        std     UFMT,y
        addr    d,w
        stw     UEND,y
        puls    d
        stb     UKND,y
        ldd     [UPLC,y]
        sta     UANY,y
        anda    #$7F
        addd    UFMT,y
        std     UPTR,y
        bsr     utext
        bne     us2
        tst     UANY,y          used up
        bpl     us5             (it has no field)
        ldx     UFMT,y
        stx     UPTR,y
        bsr     utext
us2     bsr     nfield          X is at a field
        bcs     us4
        stx     UPTR,y
        lda     UKND,y
        ble     us13            not a number
        lda     UTOT,y
        adda    UDOT,y
        adda    UDEC,y
        bcs     us5
        cmpa    #24
        bhi     us5
        bsr     unum
        bra     us9
us5     ldb     #5
        bra     us6
us13    ldb     #13
us6     lbra    rterr
us4     bsr     sfield
        stx     UPTR,y
        tst     UKND,y
        bne     us13
        ldx     ,s
        ldq     ,x              its place, its length
        tfr     d,x
        ldd     UWID,y
        bmi     us7
        subr    w,d             D: blanks after it
        bhs     us8
        ldw     UWID,y
us7     clrd
us8     pshs    d
        bsr     uout
us8a    ldd     ,s
        beq     us8b
        decd
        std     ,s
        ldw     #1
        leax    BLANK,pcr
        bsr     uout
        bra     us8a
us8b    leas    2,s
us9     bsr     utext
        tfr     x,d
        subd    UFMT,y
        ora     #$80
        std     [UPLC,y]
        ldx     ,s
        lbsr    spop
        leas    2,s
        lbra    ftend

* W characters from X; a line that is full goes on in the next one
uout    tstw
        beq     uo9
        ldd     <WID
        beq     uo1
        subd    <POS
        blo     uo2
        cmpr    w,d
        bhs     uo1
uo2     pshs    x
        pshsw
        ldw     #1
        bsr     uo1
        pulsw
        puls    x
        leax    1,x
        decw
        bne     uo2
uo9     rts
uo1     stw     <WLEN
        pshs    y
        lbsr    putstr
        puls    y,pc

* the text up to the next field, or the end (EQ), where X is then
utext   ldx     UPTR,y
ut1     cmpx    UEND,y
        beq     ut8
        bsr     nfield
        bcc     ut7
        bsr     sfield
        bcc     ut7
        lda     ,x
        cmpa    #'_             the next one is no field's
        bne     ut3
        leax    1,x
        cmpx    UEND,y
        bne     ut3
        leax    -1,x
ut3     pshs    x
        ldw     #1
        bsr     uout
        puls    x
        leax    1,x
        bra     ut1
ut7     ldx     USTA,y
ut8     stx     UPTR,y
        cmpx    UEND,y
        rts

* A: the character behind X, and the one at X; 0 behind the format's end
upk1    leax    1,x
        bsr     upk
        leax    -1,x
        rts
upk     clra
        cmpx    UEND,y
        bhs     up9
        lda     ,x
up9     rts

* a field for a number at X? X: behind it. C: no, and X is as it was
nfield  stx     USTA,y
        clrd
        clrw
        stq     PLUS,y
        stq     PLUS+4,y
        sta     TRAI,y
        bsr     upk
        cmpa    #'+
        bne     nf1
        inc     PLUS,y
        inc     UTOT,y
        leax    1,x
        bsr     upk
nf1     cmpa    #'*
        bne     nf2
        bsr     upk1
        cmpa    #'*
        bne     nono
        inc     STAR,y
        bsr     two
        cmpa    #'$
        bne     nf5
        inc     DOLL,y
        bra     nf4
nf2     cmpa    #'$
        bne     nf3
        bsr     upk1
        cmpa    #'$
        bne     nono
        inc     DOLL,y
        bsr     two
        bra     nf5
nf3     cmpa    #'#
        beq     nf5
        cmpa    #'.
        bne     nono
        bsr     upk1
        cmpa    #'#
        bne     nono
        bra     nf6
nf4     tst     UTOT,y          (it stops at 128: that is an error anyway)
        bmi     nf4a
        inc     UTOT,y
nf4a    leax    1,x
nf5     bsr     upk
        cmpa    #'#
        beq     nf4
        cmpa    #',
        bne     nf6
        sta     COMM,y
        bra     nf4
nf6     bsr     upk
        cmpa    #'.
        bne     nf8
        inc     UDOT,y
nf7     leax    1,x
        bsr     upk
        cmpa    #'#
        bne     nf8
        tst     UDEC,y
        bmi     nf7
        inc     UDEC,y
        bra     nf7
nf8     clrb                    four or five ^
nf9     bsr     upk
        cmpa    #'^
        bne     nf10
        leax    1,x
        incb
        cmpb    #5
        bne     nf9
nf10    subb    #2
        cmpb    #2
        bge     nf11
        addb    #2
        negb
        leax    b,x
        clrb
nf11    stb     UEXP,y
        tst     PLUS,y
        bne     yes
        bsr     upk
        cmpa    #'+
        beq     nf12
        cmpa    #'-
        bne     yes
nf12    sta     TRAI,y
        leax    1,x
yes     andcc   #$FE
        rts
two     ldb     #2
        addb    UTOT,y
        stb     UTOT,y
        leax    2,x
        bra     upk
nono    ldx     USTA,y
        orcc    #1
        rts

* one for a string?
sfield  stx     USTA,y
        ldw     #1
        lda     ,x
        cmpa    #'!
        beq     sf8
        ldw     #-1
        cmpa    #'&
        beq     sf8
        cmpa    #$5C            a backslash
        bne     nono
sf1     leax    1,x
        bsr     upk
        cmpa    #32
        beq     sf1
        cmpa    #$5C
        bne     nono
        tfr     x,w
        subw    USTA,y
        incw
sf8     stw     UWID,y
        leax    1,x
        bra     yes

* the number whose text is the value, in the field
unum    leax    UNEG,y
        lda     #'0
        ldb     #18
un0     sta     ,x+
        decb
        bne     un0
        clrd
        std     UPT,y
        std     UNEG,y          and USIG
        sta     UTMP,y          the point was seen
        sta     UPCT,y
        sta     UZER,y
        ldx     2,s
        ldq     ,x
        tfr     d,x
un1     lda     ,x+
        cmpa    #'-
        bne     un2
        inc     UNEG,y
        bra     un7
un2     cmpa    #'.
        bne     un3
        inc     UTMP,y
        bra     un7
un3     cmpa    #'A
        bhs     un8
        cmpa    #'0
        blo     un7             a blank
        ldb     USIG,y
        bne     un4
        cmpa    #'0
        bne     un4
        tst     UTMP,y
        beq     un7
        ldd     UPT,y           a 0 behind the point
        decd
        bra     un6
un4     cmpb    #16
        bhs     un5
        pshs    x
        leax    UDIG,y
        sta     b,x
        puls    x
un5     incb
        stb     USIG,y
        tst     UTMP,y
        bne     un7
        ldd     UPT,y
        incd
un6     std     UPT,y
un7     decw
        bne     un1
        bra     un10
un8     lda     ,x+             its exponent's sign
        sta     UTMP,y
        subw    #2
        clrb
un9     lda     #10
        mul
        addb    ,x+
        adca    #0
        subd    #'0
        decw
        bne     un9
        tim     #4;UTMP,y       - is $2D, + $2B
        beq     un9a
        negd
un9a    addd    UPT,y
        std     UPT,y
un10    ldb     UTOT,y
        subb    PLUS,y
        subb    DOLL,y
        stb     UROOM,y
        tst     UEXP,y
        bne     un20
        pshs    y
        leax    UDIG,y
        leay    USV,y
        ldw     #18
        tfm     x+,y+
        puls    y
        clra
        ldb     UDEC,y
        addd    UPT,y
        bsr     round
        ldd     UPT,y
        bgt     un11
        clrd
un11    cmpd    #60
        bhi     un12
        stb     UWHO,y
        bsr     commas
        addb    UWHO,y
        subb    #4
        lda     PLUS,y          a - may take a digit's place
        ora     TRAI,y
        bne     un11a
        addb    UNEG,y
un11a   cmpb    UROOM,y
        ble     un30
un12    lda     #2              much too wide: with an exponent
        sta     UEXP,y
        sta     UPCT,y
        pshs    y
        leax    USV,y
        leay    UDIG,y
        ldw     #18
        tfm     x+,y+
        puls    y
un20    ldb     UROOM,y
        lda     PLUS,y
        ora     TRAI,y
        bne     un21
        decb
        bpl     un21
        clrb
un21    tstb
        bne     un22
        tst     UDEC,y
        bne     un22
        incb
un22    stb     UWHO,y
        clra
        addb    UDEC,y
        bsr     round
        tst     USIG,y
        bne     un30
        clr     UWHO,y
* what there is to write is known: before the point
un30    clrb
        tst     TRAI,y
        bne     un31
        ldb     #'-
        tst     UNEG,y
        bne     un31
        clrb
        tst     PLUS,y
        beq     un31
        ldb     #'+
un31    stb     USGN,y
        beq     un32
        ldb     #1
un32    addb    DOLL,y
        tst     UWHO,y
        bne     un33
        cmpb    UTOT,y
        bhs     un34
        incb
        inc     UZER,y
        bra     un34
un33    addb    UWHO,y
        stb     ULEN,y
        bsr     commas
        addb    ULEN,y
un34    stb     ULEN,y
        leax    UOUT,y
        lda     #'%
        tst     UPCT,y
        beq     un35
        sta     ,x+
un35    ldb     UTOT,y
        subb    ULEN,y
        beq     un38
        bhi     un36
        sta     ,x+
        bra     un38
un36    lda     #32
        tst     STAR,y
        beq     un37
        lda     #'*
un37    sta     ,x+
        decb
        bne     un37
un38    lda     USGN,y
        beq     un39
        sta     ,x+
un39    lda     #'$
        tst     DOLL,y
        beq     un40
        sta     ,x+
un40    lda     #'0
        tst     UZER,y
        beq     un41
        sta     ,x+
un41    ldb     UWHO,y
        beq     un50
        clrw
un42    bsr     digit
        ldb     UWHO,y          a comma, if a multiple of three is left
        subr    f,b
        beq     un50
        tst     COMM,y
        beq     un42
        tst     UEXP,y
        bne     un42
un43    subb    #3
        bhi     un43
        bne     un42
        lda     #',
        sta     ,x+
        bra     un42
* the point, the digits behind it
un50    lda     UDOT,y
        beq     un60
        lda     #'.
        sta     ,x+
        ldw     UPT,y
        tst     UEXP,y
        beq     un51
        clre
        ldf     UWHO,y
un51    ldb     UDEC,y
        beq     un60
        dec     UDEC,y
        bsr     digit
        bra     un51
* the exponent
un60    lda     UEXP,y
        beq     un70
        lda     UKND,y
        sta     ,x+
        clrd
        tst     USIG,y
        beq     un61
        ldb     UWHO,y
        negd
        addd    UPT,y
un61    ldf     #'+
        tstd
        bpl     un62
        negd
        ldf     #'-
un62    stf     ,x+
        ldf     UEXP,y
        cmpf    #3
        bne     un63
        divd    #100
        addb    #'0
        stb     ,x+
        tfr     a,b
        clra
un63    divd    #10
        addb    #'0
        cmpb    #'9
        bls     un64
        ldb     #'%             (so has QBasic a third digit)
un64    stb     ,x+
        adda    #'0
        sta     ,x+
un70    lda     TRAI,y
        beq     un72
        ldb     #'-
        tst     UNEG,y
        bne     un71
        ldb     #'+
        cmpa    #'+
        beq     un71
        ldb     #32
un71    stb     ,x+
un72    tfr     x,w
        leax    UOUT,y
        subr    x,w
        bra     uout

* B: the commas that UWHO digits need
commas  clrb
        tst     COMM,y
        beq     cm9
        tst     UEXP,y
        bne     cm9
        lda     UWHO,y
cm1     suba    #3
        bls     cm9
        incb
        bra     cm1
cm9     rts

* the number's digit W, from 0, to X, and W is the next
digit   lda     #'0
        cmpw    #16
        bhs     di1
        pshs    x
        leax    UDIG,y
        leax    f,x
        lda     ,x
        puls    x
di1     sta     ,x+
        incw
        rts

* only D digits stay, rounded, half up; D may be below 0
round   leax    UDIG,y
        cmpd    #16
        bge     ro9
        tstd
        bpl     ro1
        clrb
        lda     #'0
        bra     ro2
ro1     abx
        lda     ,x
ro2     pshs    a,x
        lda     #'0
ro3     sta     ,x+
        incb
        cmpb    #16
        bne     ro3
        puls    a,x
        cmpa    #'5
        blo     ro9
        tfr     y,w
        addw    #UDIG
ro4     cmpr    w,x
        beq     ro6
        lda     ,-x
        cmpa    #'9
        bne     ro5
        lda     #'0
        sta     ,x
        bra     ro4
ro5     inc     ,x
        rts
ro6     lda     #'1             9.99 is 10.0
        sta     ,x
        ldd     UPT,y
        incd
        std     UPT,y
ro9     rts

* SOUND and PLAY: brunlib's seventh part, in a page that is there while one of them runs, as
* files.asm. The program waits while it sounds.
* NitrOS-9 has a call for a tone (SS.Tone), but its steps are 8 cycles: a note of octave 4 is up to 15
* cents off, one of octave 6 up to 60. So we make it: half a wave is a loop of 5 cycles, some
* times and a fraction, which adds up. How many cycles a second are ours, for interrupts take some, is
* measured once in a program against the system's clock; so pitch and length are right by that.
* Times are in 1/65536 seconds
BASIC   equ     1
        include defs.asm
        include bdefs.asm
MT      equ     SRET            a time
MN      equ     MT+4            a quotient, a product; the halves of waves to do
MD      equ     MN+4            a divisor, a factor
MH      equ     MD+2            half a wave's loops, 8 bits behind the point
MOF     equ     MH+4            the silence after a note
MADD    equ     MOF+4           what a dot adds
MCK     equ     MADD+4          so many halves till we look for Break
MFQ     equ     MCK+2           a note's frequency * 8, in octave 6
MNV     equ     MFQ+2           a number
MFR     equ     MNV+2           the fraction so far
MAM     equ     MFR+1           the bits that change: 0 is silence
MANY    equ     MAM+1
MPL     equ     MANY+1          0: the string is only looked at
MNI     equ     MPL+1           a note, from 0
MOWN    equ     MNI+1           the block in our window
MTK     equ     MOWN+1
MEDG    equ     MTK+1
MPIA    equ     MEDG+1          how the PIAs were
MREST   equ     MPIA+3          the loops for silence, as MH
        ifgt    MREST+4-USAV
        error   too much scratch
        endc
LOUD    equ     $BC             (bit 1 is the serial port's: it stays 1)
D.Tick  equ     $2E             in block 0: down from 60, or 50
        ifdef   M6809
LOOP    equ     8               (leay -1,y and bne)
OVER    equ     1216            38 cycles / 8 * 256
        else
LOOP    equ     5
OVER    equ     1690            what a half takes beside its loops: 33 cycles / 5 * 256
        endc
SETUP   equ     160             and a note, before it sounds
CALC    equ     40              the loops in a turn of tk1
        ifdef   M6809
TURN    equ     CALC*5+38
        else
TURN    equ     CALC*5+37       its cycles: mostly the same loops as a wave's, so that they need not be known
*                               better than the wave's
        endc
K60     equ     TURN*(11985/LOOP)/100   * 64: turns in 8 ticks, 59.92 a second, to MEK
K50     equ     TURN*(9985/LOOP)/100
        pragma  autobranchlength
        org     0
        include links.asm
        rmb     GENTRY-*
* music(what it needs, number): 0 SOUND, 1 PLAY, and what is not sound: 2 and 3 ndim, see far.asm, 4 DATE$, 5 TIME$
        tst     fresh+1,pcr     9: here; the engine has just started: it filled that in
        bne     en1
        tst     fresh+2,pcr
        beq     en2
en1     lbsr    mreset
        clr     fresh+1,pcr
        clr     fresh+2,pcr
en2     puls    d
        lslb
        leax    funcs,pcr
        ifdef   M6809
        pshs    b
        ldd     b,x
        leax    d,x
        puls    b
        else
        ldw     b,x
        leax    w,x
        endc
        lsrb
        jmp     ,x              9: go
funcs   fdb     r_sound-funcs
        fdb     r_play-funcs
        fdb     r_ndim-funcs
        fdb     r_ndim-funcs
        fdb     r_date-funcs
        fdb     r_time-funcs
fresh   equ     sayby           (a jump that this part does not use)
MEK     fdb     0,0             cycles a second * 1024 / LOOP; 0: not known yet
MST     fcb     120,4,4,7       tempo, length, octave, eighths that sound
MSAV    rmb     4
MSTR    rmb     2               the string: its start, its end, where we are
MEND    rmb     2
MAT     rmb     2
* as a program begins
mreset  clrd
        std     MEK,pcr
        std     MEK+2,pcr
        ldd     #120*256+4
        ldw     #4*256+7
        stq     MST,pcr
        rts

* sound(frequency, SINGLE)
r_sound ldq     MST,pcr
        stq     MSAV,pcr
        clrd
        clrw
        stq     <MT
        ldd     ,s++            its sign and exponent
        lbmi    mbad
        beq     so2
        ldw     #$2096          (in 1/256 of a tick of 18.2 a second)
        subr    d,w
        cmpw    #8
        lblt    mbad
        cmpw    #32
        bge     so2
        tfr     w,x
        ldq     ,s
so1     lsrd
        rorw
        leax    -1,x
        bne     so1
        cmpd    #$00FF
        lbhi    mbad
        blo     so1a
        cmpw    #$FF00
        lbhi    mbad
so1a    stq     <MT
so2     leas    4,s
        puls    d
        std     <MFQ
        beq     so3
        cmpd    #37
        lblt    mbad
so3     ldq     <MT
        lbsr    zero
        beq     so9
        ldx     #7              * 1280 / 91
so4     addr    w,w
        rold
        leax    -1,x
        bne     so4
        stq     <MN
        ldd     #91
        lbsr    div
        ldq     <MN
        addr    w,w
        rold
        stq     <MT
        addr    w,w
        rold
        addr    w,w
        rold
        addw    <MT+2
        adcd    <MT
        stq     <MT
        lbsr    begin
        ldd     <MFQ
        beq     so8
        ldq     MEK,pcr
        lsrd
        rorw
        lsrd
        rorw
        lsrd
        rorw
        stq     <MN
        ldd     <MFQ
        lbsr    div
        ldq     <MN
        lbsr    loops
        bcs     so8             nobody can hear that
        ldd     <MFQ
        lbsr    mul
        ldq     <MN
        addr    w,w
        rold
        stq     <MN
        lda     #LOUD
        lbsr    tone
        bra     so9a
so8     lbsr    quiet
so9a    lbsr    ending
so9     lbra    ftend

* play(string)
r_play  ldx     ,s
        ldq     ,x
        std     MSTR,pcr
        addr    d,w
        stw     MEND,pcr
        ldq     MST,pcr
        stq     MSAV,pcr
        clr     <MPL
        bsr     pass            a mistake: nothing sounds
        ldq     MSAV,pcr
        stq     MST,pcr
        lbsr    begin
        inc     <MPL
        bsr     pass
        lbsr    ending
        ldx     ,s
        lbsr    spop
        leas    2,s
        lbra    ftend
mbad    ldq     MSAV,pcr
        stq     MST,pcr
        ldb     #5
        lbra    rterr

pass    ldx     MSTR,pcr
        stx     MAT,pcr
ps1     ldd     TAB             Break?
        cmpd    TAB+2
        beq     ps9
        lbsr    mch
        bcs     ps9
        cmpa    #'>
        beq     mup
        cmpa    #'<
        beq     mdown
        cmpa    #'M
        beq     mode
        cmpa    #'A
        lblo    mbad
        cmpa    #'G
        lbls    note
        leax    MST,pcr         a number must follow
        cmpa    #'T
        beq     mtempo
        cmpa    #'L
        beq     mlen
        cmpa    #'O
        beq     moct
        cmpa    #'P
        lbeq    mpause
        cmpa    #'N
        bne     mbad
        bsr     must
        cmpd    #84
        bhi     mbad
        decb
        stb     <MNI
        lbra    no5
ps9     rts
mup     lda     MST+2,pcr
        cmpa    #6
        beq     ps1
        inca
mu1     sta     MST+2,pcr
        bra     ps1
mdown   lda     MST+2,pcr
        beq     ps1
        deca
        bra     mu1
mtempo  bsr     must
        cmpd    #32
        blo     mbad
        cmpd    #255
        bhi     mbad
        stb     ,x
        bra     ps1
mlen    bsr     must
        tstd
        beq     mbad
        cmpd    #64
        bhi     mbad
        stb     1,x
        bra     ps1
moct    bsr     must
        cmpd    #6
        bhi     mbad
        stb     2,x
        bra     ps1
mode    ldx     MAT,pcr         no blank may be there
        cmpx    MEND,pcr
        lbhs    mbad
        lda     ,x+
        stx     MAT,pcr
        anda    #$DF
        ldb     #7
        cmpa    #'N
        beq     mo1
        incb
        cmpa    #'L
        beq     mo1
        ldb     #6
        cmpa    #'S
        beq     mo1
        cmpa    #'F
        lbeq    ps1
        cmpa    #'B             (in the background: here that is the same)
        lbeq    ps1
        lbra    mbad
mo1     stb     MST+3,pcr
        lbra    ps1
must    pshs    x
        lbsr    mnum
        puls    x
        lbcs    mbad
        rts
mpause  bsr     must
        cmpd    #64
        lbhi    mbad
        tstb
        lbeq    ps1
        lbsr    time
        lda     #$FF
        sta     <MNI
        bra     no6
* C D E F G A B, from 0; their sharps; + 1: it has a sharp, + 2 a flat
semis   fcb     9*4+3,11*4+2,0*4+1,2*4+3,4*4+2,5*4+1,7*4+3
note    suba    #'A
        leax    semis,pcr
        lda     a,x
        sta     <MNI
        lbsr    mch
        bcs     no3
        ldb     <MNI
        cmpa    #'-
        beq     no1
        cmpa    #'+
        beq     no0
        cmpa    #'#
        beq     no0
        lbsr    mback
        bra     no3
no0     bitb    #1
        lbeq    mbad
        addb    #4
        bra     no2
no1     bitb    #2
        lbeq    mbad
        subb    #4
no2     stb     <MNI
no3     lda     MST+2,pcr
        ldb     #12
        mul
        lsr     <MNI
        lsr     <MNI
        addb    <MNI
        stb     <MNI
        lbsr    mnum
        bcs     no5
        cmpd    #64
        lbhi    mbad
        tstb
        bne     no5a
no5     ldb     MST+1,pcr
no5a    lbsr    time
* dots: each adds half of what the one before did
no6     ldq     <MT
        lsrd
        rorw
        stq     <MADD
no7     lbsr    mch
        bcs     no8
        cmpa    #'.
        bne     no7a
        ldq     <MT
        addw    <MADD+2
        adcd    <MADD
        stq     <MT
        ldq     <MADD
        bra     no6a
no7a    lbsr    mback
no8     tst     <MPL
        lbeq    ps1
        ldq     <MT
        subw    #SETUP
        sbcd    #0
        stq     <MT
        ldb     <MNI
        cmpb    #$FF
        bne     no9
        lbsr    quiet
        lbra    ps1
no6a    lsrd
        rorw
        stq     <MADD
        bra     no7
* the note: its octave from above, and the frequency
no9     lda     #6
no10    subb    #12
        blo     no11
        deca
        bra     no10
no11    addb    #12
        sta     <MNI
        leax    freqs,pcr
        lslb
        abx
        ldx     ,x
        stx     <MFQ
        clrd                    what does not sound: 0, 1 or 2 eighths
        clrw
        stq     <MOF
        lda     #8
        suba    MST+3,pcr
        beq     no13
        ldb     #4
        subr    a,b             3 shifts right for 1, 2 for 2
        pshs    b
        ldq     <MT
no12    lsrd
        rorw
        dec     ,s
        bne     no12
        leas    1,s
        stq     <MOF
        ldq     <MT
        subw    <MOF+2
        sbcd    <MOF
        stq     <MT
no13    ldq     MEK,pcr
        stq     <MN
        ldd     <MFQ
        lbsr    div
        lda     <MNI
        pshs    a
        ldq     <MN
no14    tst     ,s
        beq     no15
        addr    w,w
        rold
        dec     ,s
        bra     no14
no15    leas    1,s
        lbsr    loops
        ldd     <MFQ
        lbsr    mul
        lda     <MNI
        adda    #2
        pshs    a
        ldq     <MN
no16    lsrd
        rorw
        dec     ,s
        bne     no16
        leas    1,s
        stq     <MN
        lda     #LOUD
        bsr     tone
        ldq     <MOF
        stq     <MT
        bsr     quiet
        lbra    ps1
* C to B of octave 6, * 8: A is 7040
freqs   fdb     33488,35479,37589,39824,42192,44701
        fdb     47359,50175,53159,56320,59669,63217

* silence for MT: halves of 1024 a second
quiet   ldq     <MT
        bsr     zero
        beq     to9
        ldx     #5
qu1     lsrd
        rorw
        leax    -1,x
        bne     qu1
        stq     <MN
        ldq     <MREST
        stq     <MH
        clra
* MN halves of a wave, each MH loops; A: the bits that change
        ifdef   M6809
* (on a 6809 a loop has 8 cycles, and each half 38 more; count again after a change)
tone    sta     <MAM
        pshs    y
        ldx     #256
        ldd     <MH+1
        cmpd    #256
        blo     to0
        ldx     #16
to0     stx     <MCK
        clr     <MFR
        lda     #2
to1     sta     <MNV
        ldd     TAB             Break?
        cmpd    TAB+2
        beq     to8
        ldd     <MN+2
        subd    <MCK
        tfr     d,x
        ldd     <MN
        sbcb    #0
        sbca    #0
        bcs     to2
        std     <MN
        stx     <MN+2
        ldx     <MCK
        bra     to3
to2     ldx     <MN+2           the last
        beq     to8
        clra
        clrb
        std     <MN
        std     <MN+2
to3     ldy     <MH+1           the first is less by what this took
        cmpy    #11
        blo     to4
        leay    -10,y
to4     lda     <MNV
        sta     >$FF20
        eora    <MAM
        bra     to6
to5     sta     >$FF20
        eora    <MAM
        ldb     <MFR
        addb    <MH+3
        stb     <MFR
        ldy     <MH+1
        bcc     to6
        leax    ,x              one loop more
        leax    ,x
to6     leay    -1,y
        bne     to6
        leax    -1,x
        bne     to5
        bra     to1
to8     puls    y
to9     rts
        else
tone    sta     <MAM
        ldd     #256
        ldw     <MH+1
        cmpw    #256
        blo     to0
        ldd     #16
to0     std     <MCK
        clr     <MFR
        lda     #2
to1     sta     <MNV
        ldd     TAB             Break?
        cmpd    TAB+2
        beq     to9
        ldq     <MN
        subw    <MCK
        sbcd    #0
        bcs     to2
        stq     <MN
        ldx     <MCK
        bra     to3
to2     ldx     <MN+2           the last
        beq     to9
        clrd
        clrw
        stq     <MN
to3     lda     <MNV            the first is less by what this took
        ldw     <MH+1
        cmpw    #17
        blo     to4
        subw    #16
to4     sta     >$FF20
        eora    <MAM
        bra     to6
to5     sta     >$FF20
        eora    <MAM
        ldb     <MFR
        addb    <MH+3
        stb     <MFR
        ldw     <MH+1
        adcr    0,w
to6     decw
        bne     to6
        leax    -1,x
        bne     to5
        bra     to1
to9     rts
        endc
* is Q 0?
zero    tstd
        bne     ze9
        tstw
ze9     rts
* MH from Q, loops with all that is around them; carry: too few
loops   subw    #OVER
        sbcd    #0
        bcs     lo9
        stq     <MH
        tstd
        bne     lo9             (carry is clear)
        cmpw    #256
lo9     rts
* MT = a note's time, 1/B of a whole one, which is four beats
time    lda     MST,pcr
        mul
        std     <MD
        ldd     #15728640/65536
        ldw     #15728640&65535
        stq     <MN
        bsr     div1
        ldq     <MN
        stq     <MT
        rts
* MN / D
div     std     <MD
div1    ldx     #32
        clrd
qd1     lsl     <MN+3
        rol     <MN+2
        rol     <MN+1
        rol     <MN
        rold
        bcs     qd2
        cmpd    <MD
        blo     qd3
qd2     subd    <MD
        inc     <MN+3
qd3     leax    -1,x
        bne     qd1
        rts
* MN = MT * D / 65536
mul     std     <MD
        ldx     #16
        clrd
        clrw
mw1     lsr     <MD
        ror     <MD+1
        bcc     mw2
        addw    <MT+2
        adcd    <MT
mw2     rord
        rorw
        leax    -1,x
        bne     mw1
        stq     <MN
        rts

* the DAC is the speaker's. The first time: how fast are we?
begin   lda     >$FF01
        ldb     >$FF03
        std     <MPIA
        anda    #$F7
        andb    #$F7
        sta     >$FF01
        stb     >$FF03
        lda     >$FF23
        sta     <MPIA+2
        ora     #8
        sta     >$FF23
        ldq     MEK,pcr
        bsr     zero
        bne     be9
        tst     <INMEM          the block in the window with brunlib's first part
        beq     be1
        lda     BLKS+2*LIBPG+1
        bra     be2
be1     lda     <CODE+1
        adda    <LPG
be2     sta     <MOWN
        ldx     <LIBB           the clock is there at times: block 0
        leax    D.Tick,x
        ldb     <LIBB
        lsrb
        lsrb
        lsrb
        lsrb
        lsrb
        clra
        addd    #$FFA8
        pshs    u
        tfr     d,u
        lda     #10
        sta     <MEDG
be3     ldy     #0
        bra     tk1
tk0     leay    1,y
tk1     orcc    #$50
        clr     ,u
        ldb     ,x
        lda     <MOWN
        sta     ,u
        andcc   #$AF
        ifdef   M6809
        lda     #CALC
tk2     deca
        bne     tk2
        else
        ldw     #CALC
tk2     decw
        bne     tk2
        endc
        cmpb    <MTK
        beq     tk0
        stb     <MTK
        dec     <MEDG
        beq     be5
        lda     <MEDG
        cmpa    #8              (the first was no tick, perhaps; the second is where we begin)
        bhs     be3
        bra     tk0
be5     puls    u
        tfr     y,d             turns in 8 ticks: 60 a second, or 50
        cmpd    #(29860+35832)*4/TURN
        blo     be6
        muld    #K50
        bra     be7
be6     muld    #K60
be7     ldx     #6              * 1024 / LOOP
be8     addr    w,w
        rold
        leax    -1,x
        bne     be8
        stq     MEK,pcr
be9     ldq     MEK,pcr
        ldx     #13
be10    lsrd
        rorw
        leax    -1,x
        bne     be10
        subw    #OVER
        stq     <MREST
        rts
* and as it was
ending  ldd     <MPIA
        sta     >$FF01
        stb     >$FF03
        lda     <MPIA+2
        sta     >$FF23
        ldd     TAB
        cmpd    TAB+2
        bne     ed9
        std     SLPT            after Break it is this line that is named, as for SLEEP
ed9     rts

* the string's next character that is no blank, a capital: A; carry: there is none
mch     ldx     MAT,pcr
mc1     cmpx    MEND,pcr
        bhs     mc8
        lda     ,x+
        cmpa    #32
        beq     mc1
        cmpa    #9
        beq     mc1
        stx     MAT,pcr
        cmpa    #'a
        blo     mc2
        cmpa    #'z
        bhi     mc2
        anda    #$DF
mc2     andcc   #$FE
        rts
mc8     stx     MAT,pcr
        orcc    #1
        rts
mback   ldx     MAT,pcr
        leax    -1,x
        stx     MAT,pcr
        rts
* a number: D; carry: none is there. A ; behind it goes, or in its place
mnum    clrd
        std     <MNV
        clr     <MANY
        ldx     MAT,pcr
        pshs    x
        bsr     mch
        bcs     mn8
        cmpa    #';
        beq     mn9
        cmpa    #'+
        bne     mn2
mn1     bsr     mch
        bcs     mn5
mn2     suba    #'0
        cmpa    #9
        bhi     mn4
        inc     <MANY
        ldw     <MNV
        cmpw    #6000
        bhs     mn1
        tfr     a,b
        clra
        pshs    d
        ldd     <MNV
        muld    #10
        addw    ,s++
        stw     <MNV
        lda     #1
        sta     <MANY
        bra     mn1
mn4     tst     <MANY
        beq     mn8
        cmpa    #';-'0
        beq     mn6
        bsr     mback
mn5     tst     <MANY
        beq     mn8
mn6     ldd     <MNV
        leas    2,s
        andcc   #$FE
        rts
mn8     puls    x
        stx     MAT,pcr
        orcc    #1
        rts
mn9     leas    2,s
        orcc    #1
        rts
        include far.asm
        end

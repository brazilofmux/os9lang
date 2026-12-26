* The second part of graph.asm, which had no place for it: VIEW, WINDOW, CIRCLE, PAINT. This one
* is in a window of the program's code while it runs, as files.asm. What it takes from
* graph.asm is in a table there, whose places SCREEN fills in. Y is graph.asm's vars
        include gdefs.asm
        pragma  autobranchlength
        org     0
        include links.asm
        ifne    *-GENTRY2
        error   GENTRY2 is wrong
        endc
        ldb     <STK
        leax    grafs,pcr
        abx
        ldd     ,x
        leax    d,x
        jmp     ,x
grafs   equ     *
        fdb     g_view-*
        fdb     g_wind-*
        fdb     g_pmap-*
        fdb     g_ptn-*
        fdb     g_circ-*
        fdb     g_paint-*
gout    ldu     <USAV
        lbra    ftend
gores   ldu     <USAV
        lbra    ftres
gbad    ldb     #5
gerr    ldu     <USAV
        lbra    rterr
* graph.asm's, by its table
across  jmp     [V.J+0,y]
backvu  jmp     [V.J+2,y]
bytes   jmp     [V.J+4,y]
cdint   jmp     [V.J+6,y]
center  jmp     [V.J+8,y]
copy8   jmp     [V.J+10,y]
dotof   jmp     [V.J+12,y]
dotx    jmp     [V.J+14,y]
down    jmp     [V.J+16,y]
fillvu  jmp     [V.J+18,y]
fits    jmp     [V.J+20,y]
fromlast jmp     [V.J+22,y]
gdraw   jmp     [V.J+24,y]
goverf  jmp     [V.J+26,y]
lastat  jmp     [V.J+28,y]
line    jmp     [V.J+30,y]
loc     jmp     [V.J+32,y]
noview  jmp     [V.J+34,y]
outside jmp     [V.J+36,y]
over    jmp     [V.J+38,y]
point   jmp     [V.J+40,y]
put     jmp     [V.J+42,y]
row     jmp     [V.J+44,y]
savevu  jmp     [V.J+46,y]
setlast jmp     [V.J+48,y]
tovx    jmp     [V.J+50,y]
tovy    jmp     [V.J+52,y]
towx    jmp     [V.J+54,y]
towy    jmp     [V.J+56,y]
vwide   jmp     [V.J+58,y]
wc2     jmp     [V.J+60,y]
wwide   jmp     [V.J+62,y]

* ----------------------------------------------------------------------- VIEW and WINDOW
* view(x1, y1, x2, y2, colour, border, flags): 1 it has any, 2 SCREEN, 4 a colour, 8 a border
g_view  puls    d
        stb     <FLG+1
        puls    d
        std     <CB
        puls    d
        std     <GC
        puls    d
        std     <Y1
        puls    d
        std     <X1
        puls    d
        std     <Y0
        puls    d
        std     <X0
        tim     #1;<FLG+1
        bne     vi1
        lbsr    noview
        lbra    vi9
vi1     ldd     <X0             in order
        ldw     <X1
        bsr     order
        lbmi    gbad            (or one is off the screen)
        std     <X0
        stw     <X1
        cmpw    V.W,y
        lbgt    gbad
        ldd     <Y0
        ldw     <Y1
        bsr     order
        lbmi    gbad
        std     <Y0
        stw     <Y1
        cmpw    #LINES
        lbge    gbad
        ldd     <X0
        std     V.VX1,y
        ldd     <X1
        std     V.VX2,y
        ldd     <Y0
        std     V.VY1,y
        ldd     <Y1
        std     V.VY2,y
        lda     <FLG+1
        anda    #3
        sta     V.VIEW,y
        clrd
        tim     #2;<FLG+1
        bne     vi2
        ldd     <X0
vi2     std     V.OX,y
        clrd
        tim     #2;<FLG+1
        bne     vi3
        ldd     <Y0
vi3     std     V.OY,y
        lda     <FLG+1
        ldw     <CB
        pshsw
        pshs    a
        ldw     <GC
        incw                    -1 is as none
        beq     vi4
        bita    #4
        beq     vi4
        lda     #8
        sta     <FLH
        lbsr    gdraw
        lbsr    fillvu
vi4     puls    a
        pulsw
        stw     <GC
        incw
        beq     vi9
        bita    #8
        beq     vi9
        lda     #8              the border: around it, as far as that is on the screen
        sta     <FLH
        lbsr    gdraw
        ldd     V.VX1,y
        decd
        std     <X0
        ldd     V.VX2,y
        incd
        std     <X1
        ldd     V.VY1,y
        decd
        std     <Y0
        ldd     V.VY2,y
        incd
        std     <Y1
        ldd     #-1
        std     <STY
        lbsr    savevu
        ldd     <Y0
        lbsr    across
        ldd     <Y1
        lbsr    across
        ldd     <X0
        lbsr    down
        ldd     <X1
        lbsr    down
        lbsr    backvu
vi9     ldu     <USAV
        lbsr    center
        lbra    gout
* D < W, minus if D is, or if they are the same
order   cmpr    w,d
        beq     or2
        blt     or1
        exg     d,w
or1     tstd
        rts
or2     orcc    #8
        rts
* window(x1, y1, x2, y2, flags), SINGLEs: 1 it has any, 2 SCREEN
g_wind  puls    d
        stb     <FLH
        bitb    #1
        beq     wn3
        leax    V.NW+12,y
        bsr     wnpop
        leax    V.NW+8,y
        bsr     wnpop
        leax    V.NW+4,y
        bsr     wnpop
        leax    V.NW,y
        bsr     wnpop
        leax    V.NW,y
        bsr     wnord
        leax    V.NW+4,y
        bsr     wnord
wn3     bsr     wnlast          the last point's dot stays
        ldq     <X0
        stq     <PTX
        clrd
        std     V.SOFT,y
        lda     <FLH
        anda    #3
        bita    #1
        bne     wn4
        clra
wn4     sta     V.WIN,y
        beq     wn5
        leax    V.NW,y
        ldd     #V.WX1
        lbsr    copy8
        leax    V.NW+8,y
        ldd     #V.WX2
        lbsr    copy8
wn5     lbsr    lastat
        lbra    gout
wnlast  sts     V.SOFT,y        (if it has one)
        ldd     V.VX1,y
        std     <X0
        ldd     V.VY1,y
        std     <Y0
        leax    V.LP,y
wnl1    lbsr    dotx
        ldq     <PTX
        stq     <X0
        rts
wnpop   puls    d
        std     <RET
        lbra    wc2
* the SINGLE at X and that 8 on, in order; not the same
wnord   pshs    x
        leax    8,x
        lbsr    sload
        ldx     6,s
        lbsr    sload
        lbsr    ssub            the second - the first
        ldd     ,s
        leas    6,s
        puls    x
        tstd
        lbeq    gbad
        bpl     wo9
        ldq     ,x
        pshsw
        pshs    d
        ldq     8,x
        stq     ,x
        puls    d
        pulsw
        stq     8,x
wo9     rts
* pmap(value, n), a SINGLE of one; ptn(n), of the last point: 0 and 1 the column and the row, from 2 on
* in the WINDOW
g_pmap  puls    d
        cmpd    #3
        lbhi    gbad
        stb     <FLH
        cmpb    #2
        bhs     pm2
pm1     tst     V.WIN,y
        beq     pm4
        ldb     <FLH
        bne     pm1y
        lbsr    tovx
        bra     pm5
pm1y    lbsr    tovy
        bra     pm5
pm4     lbsr    cdint
pm5     lbsr    i2fs
        lbra    gout
pm2     lbsr    cdint
        tst     V.WIN,y
        beq     pm5
        tim     #1;<FLH
        bne     pm3
        lbsr    towx
        lbra    gout
pm3     lbsr    towy
        lbra    gout
g_ptn   puls    d
        cmpd    #3
        lbhi    gbad
        stb     <FLH
        andb    #1
        leax    V.LP,y
        lslb
        tst     V.WIN,y
        bne     pn1
        ldd     b,x
        bra     pm5
pn1     lslb
        abx
        lbsr    sload
        tim     #2;<FLH
        lbne    gout
        bra     pm1

* ---------------------------------------------------------------------------- CIRCLE
* circ(point, radius, colour [, start, its sine, cosine] [, end, ...] [, aspect], flags). FLH: 1 a
* start, 2 an end, 4 an aspect, 8 a colour. The radius, and all behind it, are SINGLEs.
* QBasic's: the midpoint circle, whose points go nearer to the middle, across or down, by the
* aspect, and are rounded. An arc keeps those between its ends, as onarc says
g_circ  puls    d
        std     <FLG
        sta     <FLH
        tim     #4;<FLH
        beq     ci1
        leax    V.ASP,y
        bsr     pop6
        ldq     V.ASP+2,y       24 bits, as QBasic has a SINGLE
        addw    #$80
        adcd    #0
        bcc     ci1a
        inc     V.ASP+1,y       (not 0 then: it was $FFFF...)
        lda     #$80
ci1a    clrf
        stq     V.ASP+2,y
ci1     tim     #2;<FLH
        beq     ci2
        leax    V.E,y
        bsr     pop18
ci2     tim     #1;<FLH
        beq     ci3
        leax    V.S,y
        bsr     pop18
ci3     puls    d
        std     <GC
        leax    V.RF,y
        bsr     pop6
        lbsr    fromlast
        lbsr    point
        lbsr    setlast
        lbsr    dotof
        ldq     <PTX
        stq     <X0
        leax    V.RF,y
        bsr     push6
        tst     V.WIN,y
        beq     ci4
        lbsr    vwide           a WINDOW: as it is across
        lbsr    smul
        lbsr    wwide
        lbsr    sdiv
ci4     ldd     ,s              an INTEGER (f2int's error would take Y for the program's place)
        anda    #$7F
        cmpd    #$207F+15
        blo     ci4a
ci4b    lbsr    goverf
ci4a    lda     ,s
        sta     V.NEG,y         (only for a moment)
        lbsr    cdint
        tstd
        bpl     ci4c
        tst     V.NEG,y
        bpl     ci4b            32768
        lbra    gbad
ci4c    equ     *
        std     V.R,y
        tim     #8;<FLH
        beq     ci5
        ldd     <GC
        cmpd    #-1
        lblt    gbad
ci5     bra     ci6
pop6    ldw     #6
        bra     pop
pop18   ldw     #18
pop     puls    d
        std     <RET
        tfm     s+,x+
        jmp     [RET]
push6   puls    d
        std     <RET
        leas    -6,s
        ldq     ,x
        stq     ,s
        ldd     4,x
        std     4,s
        jmp     [RET]
* the angles
ci6     clr     V.ARC,y
        clr     V.SL,y
        clr     V.EL,y
        clr     V.FULL,y
        lda     <FLH
        anda    #3
        lbeq    ci20
        clr     V.SK,y          a start that is not there: 0
        ldd     V.R,y
        std     V.SX,y
        clrd
        std     V.SY,y
        tim     #1;<FLH
        beq     ci7
        leau    V.S,y
        leax    V.SK,y
        lbsr    angle
ci7     lda     #7              an end that is not: 2 pi
        sta     V.EK,y
        sta     V.FULL,y
        ldd     V.R,y
        std     V.EX,y
        clrd
        std     V.EY,y
        tim     #2;<FLH
        beq     ci8
        leau    V.E,y
        leax    V.EK,y
        lbsr    angle
        clr     V.FULL,y
        leax    V.E+12,y
        bsr     push6
        leax    pi2,pcr
        bsr     push6
        lbsr    ssub
        bsr     sgn6
        bmi     ci8
        inc     V.FULL,y
ci8     lda     V.SK,y
        ldb     #1              1: it does not pass 0
        cmpa    V.EK,y
        blo     ci9
        beq     ci8a
        ldb     #3              3: it does
        bra     ci9
ci8a    ldb     #1              both ends in the same octant
        lda     <FLH
        anda    #3
        cmpa    #2
        beq     ci9             (it starts at 0)
        cmpa    #1
        beq     ci9             (it goes to 2 pi)
        pshs    b
        leax    V.S+12,y
        bsr     push6
        leax    V.E+12,y
        bsr     push6
        lbsr    ssub
        bsr     sgn6
        puls    b
        beq     ci9
        bmi     ci9
        ldb     #2              2: and it is all but the piece between
ci9     stb     V.ARC,y
        bra     ci20
* pops a SINGLE: only the flags of its sign
sgn6    puls    d
        std     <RET
        puls    d,x
        pulsw
        tstd
        jmp     [RET]
* U is an angle's cosine, sine and itself, X where its octant and point go. The angle's sign goes
angle   pshs    x
        ldd     12,u            its sine is with the sign
        bpl     an1
        ldw     6,u
        beq     an0
        eim     #$80;6,u
an0     anda    #$7F
        std     12,u
        ldx     ,s
        inc     5,x             a line to the middle
an1     leax    12,u
        bsr     push6
        leax    pi21,pcr
        lbsr    push6
        lbsr    ssub
        bsr     sgn6
        beq     an2
        lbpl    gbad
an2     leax    12,u
        lbsr    push6
        leax    pi4,pcr
        lbsr    push6
        lbsr    sdiv
        puls    d
        cmpd    #$207F          below 1: 0
        blo     an4
        negd
        addd    #$207F+15
        tfr     d,w             the upper 16 bits go right by so many
        puls    d
an3     lsrd
        decw
        bne     an3
        cmpb    #7
        bls     an5
        ldb     #7
        bra     an5
an4     puls    d
        clrb
an5     leas    2,s
        ldx     ,s
        stb     ,x
        leax    ,u
        bsr     rtimes
        ldx     ,s
        std     1,x
        leax    6,u
        bsr     rtimes
        ldx     ,s
        std     3,x
        ldu     <USAV
        puls    x,pc
* D = the radius times the SINGLE at X, rounded
rtimes  lbsr    push6
        ldd     V.R,y
        lbsr    i2fs
        lbsr    smul
        lbsr    cdint
        rts
pi4     fdb     $207E,$C90F,$DAA2       pi / 4
pi21    fdb     $2081,$C90F,$DCBB       2 pi + 1E-6
pi2     fdb     $2081,$C90F,$DAA2       2 pi - 1E-9
asp1    fdb     $207E,$D555,$5500       .8333333
asp2    fdb     $207D,$D555,$5600       .4166667
one6    fdb     $207F,$8000,$0000
* the factors
ci20    leax    V.ASP,y
        tim     #4;<FLH
        bne     ci21
        leax    asp1,pcr
        ldd     V.W,y
        cmpd    #319
        beq     ci21
        leax    asp2,pcr
ci21    lbsr    push6
        clr     V.NEG,y
        ldd     ,s
        bpl     ci22
        inc     V.NEG,y
        anda    #$7F
        std     ,s
        bra     ci23
ci22    cmpd    #$207F
        blo     ci23
        leax    ,s              from 1 on: X goes by 1 / it
        lbsr    push6
        leax    one6,pcr
        ldq     ,x
        stq     6,s
        ldd     4,x
        std     10,s
        lbsr    sdiv
        leax    V.FX,y
        bsr     fixed
        leax    V.FY,y
        bra     ci24
ci23    leax    V.FY,y
        bsr     fixed
        leax    V.FX,y
ci24    leau    one6,pcr
        lbsr    push6u
        bsr     fixed
* and draw
        lbsr    gdraw
        ldx     V.R,y
        stx     <KX
        leax    V.FX,y
        ldw     #XFX
        lbsr    times
        leax    V.FY,y
        ldw     #XFY
        lbsr    times
        clrd
        std     <KY
        clrw
        stq     <YFX
        stq     <YFX+4
        stq     <YFX+8
        ldd     #1
        subd    V.R,y
        std     <CERR+2
        ldd     #0
        sbcd    #0
        std     <CERR
ci25    ldd     <KX
        cmpd    <KY
        blt     ci30
        lbsr    eight
        ldd     <KY
        incd
        std     <KY
        leax    V.FX,y
        ldw     #YFX
        bsr     plus
        leax    V.FY,y
        ldw     #YFY
        bsr     plus
        tst     <CERR
        bmi     ci26
        ldd     <KX
        decd
        std     <KX
        leax    V.FX,y
        ldw     #XFX
        lbsr    less
        leax    V.FY,y
        ldw     #XFY
        lbsr    less
        ldd     <KY
        subd    <KX
        bra     ci27
ci26    ldd     <KY
ci27    tfr     d,w             the error grows by 2 D + 1
        sexw
        addr    w,w
        adcr    d,d
        incw
        bne     ci28
        incd
ci28    addw    <CERR+2
        adcd    <CERR
        stq     <CERR
        bra     ci25
* lines from the middle to the ends whose angles were below 0
ci30    ldd     #-1
        std     <STY
        tst     V.SL,y
        beq     ci31
        leax    V.SX,y
        bsr     spoke
ci31    tst     V.EL,y
        beq     ci32
        leax    V.EX,y
        bsr     spoke
ci32    lbra    gout
spoke   ldd     2,x
        pshs    d
        ldd     ,x
        leax    V.FX,y
        bsr     scaled
        addd    <X0
        std     <BX
        puls    d
        leax    V.FY,y
        bsr     scaled
        tst     V.NEG,y
        bne     sp1
        negd
sp1     addd    <Y0
        std     <BY
        ldq     <X0
        stq     <AX
        lbra    line
* D times the factor at X, rounded
scaled  pshs    d
        tstd
        bpl     sd1
        negd
sd1     std     <KX
        ldw     #XFX
        bsr     times
        ldx     #XFX
        ldd     <KX
        bsr     nearx
        tst     ,s
        bpl     sd2
        negd
sd2     leas    2,s
        rts
* 6 bytes at W: + and - those at X
plus    pshs    u
        tfr     w,u
        ldd     4,u
        addd    4,x
        std     4,u
        ldd     2,u
        adcd    2,x
        std     2,u
        ldd     ,u
        adcd    ,x
        std     ,u
        puls    u,pc
less    pshs    u
        tfr     w,u
        ldd     4,u
        subd    4,x
        std     4,u
        ldd     2,u
        sbcd    2,x
        std     2,u
        ldd     ,u
        sbcd    ,x
        std     ,u
        puls    u,pc
* 6 bytes at W = KX, from 0 up, times those at X
times   pshs    u
        tfr     w,u
        ldd     <KX
        muld    4,x
        tst     4,x
        bpl     tm1
        addd    <KX             (it takes that for signed)
tm1     stq     2,u
        clrd
        std     ,u
        ldd     <KX
        muld    2,x
        tst     2,x
        bpl     tm2
        addd    <KX
tm2     addw    2,u
        adcd    ,u
        stw     2,u
        std     ,u
        ldd     <KX
        muld    ,x
        addw    ,u
        stw     ,u
        puls    u,pc
* the same for D times X's factor, which can be 1 / the aspect, a little wrong: what that
* takes from a half still counts as one
nearx   lsld
        pshs    d
        ldq     2,x
        eora    #$80            less a half
        bpl     nx1
        comd
        comw
nx1     tstd
        bne     nx2
        cmpw    ,s
        bhi     nx2
        leas    2,s
        ldd     ,x
        bitb    #1
        bne     ne1
        rts
nx2     leas    2,s
* D = the 6 bytes at X to nearest, half to even
nearest ldd     ,x
        ldw     2,x
        cmpw    #$8000
        blo     ne9
        bhi     ne1
        ldw     4,x
        bne     ne1
        bitb    #1
        beq     ne9
ne1     incd
ne9     rts
* a SINGLE at U pushed; and one popped, not below 0, as 6 bytes at X
push6u  puls    d
        std     <RET
        leas    -6,s
        ldq     ,u
        stq     ,s
        ldd     4,u
        std     4,s
        ldu     <USAV
        jmp     [RET]
fixed   puls    d
        std     <RET
        clrd
        std     ,x
        ldd     #$207E
        subd    ,s++            right by so many
        blt     fx3
        cmpd    #32
        bhs     fx2
        stb     <STK
        puls    d
        pulsw
        tst     <STK
        beq     fx9
fx1     lsrd
        rorw
        dec     <STK
        bne     fx1
        bra     fx9
fx2     leas    4,s
        clrd
        clrw
        bra     fx9
fx3     negb                    left
        cmpb    #16
        lbhi    goverf
        stb     <STK
        puls    d
        pulsw
fx4     addr    w,w
        rold
        rol     1,x
        rol     ,x
        dec     <STK
        bne     fx4
fx9     stq     2,x
        jmp     [RET]

* the eight points of KX, KY
eight   ldd     <KX
        ldx     #XFX
        bsr     nearx
        std     <RXX
        ldx     #XFY
        bsr     nearest
        std     <RXY
        ldd     <KY
        ldx     #YFX
        bsr     nearx
        std     <RYX
        ldx     #YFY
        bsr     nearest
        std     <RYY
        lda     #7
ei1     sta     <PTI
        leax    points,pcr
        ldb     a,x
        stb     <PTK            1: KY is across; 2 left; 4 down
        tst     V.ARC,y
        beq     ei2
        ldq     <KX             D across, W up
        tim     #1;<PTK
        beq     ei1a
        exg     d,w
ei1a    tim     #2;<PTK
        beq     ei1b
        negd
ei1b    tim     #4;<PTK
        beq     ei1c
        comw
        incw
ei1c    std     <RPX
        stw     <RPY
        lbsr    onarc
        beq     ei8
        lda     <PTI
        leax    points,pcr
        ldb     a,x
        stb     <PTK
ei2     ldd     <RXX
        ldw     <RYY
        tim     #1;<PTK
        beq     ei3
        ldd     <RYX
        ldw     <RXY
ei3     tim     #2;<PTK
        beq     ei4
        negd
ei4     addd    <X0
        bvs     ei8
        cmpd    V.VX1,y
        blt     ei8
        cmpd    V.VX2,y
        bgt     ei8
        tfr     d,x
        ldb     <PTK
        lsrb
        lsrb
        eorb    V.NEG,y
        lsrb
        tfr     w,d             (carry stays)
        bcs     ei5
        negd
ei5     addd    <Y0
        bvs     ei8
        cmpd    V.VY1,y
        blt     ei8
        cmpd    V.VY2,y
        bgt     ei8
        lbsr    loc
        lbsr    put
ei8     lda     <PTI
        deca
        bpl     ei1
        rts
points  fcb     0,1,3,2,6,7,5,4
* is RPX, RPY, point PTI, on the arc? Z: no. Its octant is PTI, but for the last of each two there is
* the border between them. In its first and its last octant the coordinate that changes
* there, and grows with the angle, decides
onarc   ldb     <PTI
        ldd     <KY
        bne     oa1
        ldd     <KX
        beq     oa0
        ldb     <PTI            (0,2,2,4,4,6,6,0)
        incb
        andb    #6
        bra     oa2
oa0     clrb
        bra     oa2
oa1     cmpd    <KX
        bne     oa1a
        ldb     <PTI
        orb     #1
        bra     oa2
oa1a    ldb     <PTI
oa2     stb     <PTK
        bne     oa3
        ldd     <RPY            the end at 2 pi is where 0 is
        bne     oa3
        tst     V.FULL,y
        beq     oa3
        ldd     <RPX
        bgt     oa9
oa3     ldb     <PTK
        lda     V.ARC,y
        cmpa    #2
        beq     oa6
        bhi     oa7
        cmpb    V.SK,y          1: from the start to the end
        blo     no
        bhi     oa4
        bsr     after
        bne     no
oa4     ldb     <PTK
        cmpb    V.EK,y
        bhi     no
        blo     oa9
        bsr     before
        bne     no
oa9     lda     #1
        rts
no      clra
        rts
oa6     cmpb    V.SK,y          2: all but the piece between
        bne     oa9
        bsr     after
        beq     oa9
        bsr     before
        beq     oa9
        bra     no
oa7     cmpb    V.SK,y          3: behind the start, or before the end
        blo     oa8
        bhi     oa9
        bsr     after
        beq     oa9
oa8     ldb     <PTK
        cmpb    V.EK,y
        blo     oa9
        bhi     no
        bsr     before
        beq     oa9
        bra     no
* Z: the point is not before the start, in the same octant; not after the end
after   leax    V.SX,y
        bsr     step
        cmpr    w,d
        bge     yes
        lda     #1
        rts
before  leax    V.EX,y
        bsr     step
        cmpr    w,d
        ble     yes
        lda     #1
        rts
yes     clra
        rts
* D and W: the coordinate of RPX and RPY, of the point at X, that grows in octant PTK
step    ldb     <PTK
        incb
        andb    #7              1, 0: y; 2, 3: -x; 4, 5: -y; 6, 7: x
        lsrb
        incb
        pshs    b
        lsrb
        bcc     st2
        ldd     <RPY
        ldw     2,x
        bra     st3
st2     ldd     <RPX
        ldw     ,x
st3     tim     #2;,s
        leas    1,s             (that is no flag's business)
        beq     st5
        negd
        comw
        incw
st5     rts

* ----------------------------------------------------------------------------- PAINT
* paint(point, colour, border, flags). FLH: 8 a colour, 16 a border. A span goes from its
* first dot to the border, or to the view's edge, all of it is painted, and it leads to the
* spans above and below, but not if it has the colour already (unless that is 0, or it is the
* first): that is QBasic's rule. No span is done twice: a bit for every second dot says that
* one begins there. Those bits, and the spans to do, are in blocks of memory that we get for it
g_paint puls    d
        std     <FLG
        sta     <FLH
        puls    d
        std     <CB
        puls    d
        std     <GC
        lbsr    fromlast
        lbsr    point
        lbsr    setlast
        lbsr    dotof
        ldq     <PTX
        stq     <X0
        ldx     #X0
        lbsr    outside
        lbne    gout
        ldd     <CB
        pshs    d
        lbsr    gdraw
        puls    d
        ldw     #-1
        cmpr    w,d
        beq     pq1
        tim     #16;<FLH
        beq     pq1
        lbsr    fits
        lda     V.MUL,y
        mul
        bra     pq2
pq1     ldb     <COL
pq2     stb     <PBP
        leau    SEEN+128,pcr     for each byte: which of its dots are the border's
        clr     <PCH
pb1     lda     <PCH
        eora    <PBP
        clrb
        pshs    a
        lda     V.PM,y
        inca
        leax    V.NM,y
pb2     pshs    a
        lda     ,x+
        coma
        anda    1,s
        bne     pb3
        orcc    #1
        bra     pb4
pb3     andcc   #$FE
pb4     rolb
        puls    a
        deca
        bne     pb2
        lda     V.PM,y          they are its upper bits
        eora    #7
        beq     pb6
pb5     lslb
        deca
        bne     pb5
pb6     leas    1,s
        lda     <PCH
        stb     a,u
        inc     <PCH
        bne     pb1
        ldu     V.REG,y
        ldd     <Y0
        lbsr    rowin
        ldd     V.VX2,y
        std     <PLIM
        ldd     <X0
        lbsr    clear
        cmpd    <X0
        lbne    gout            it is on the border
        lbsr    newblk
        std     PBM,pcr
        lbsr    newblk
        std     SBK,pcr
        clrd
        std     <PNUM
        ldx     <LIBB           no span was seen
pc1     pshs    cc
        orcc    #$50
        lda     PBM+1,pcr
        sta     ,u
        ldw     #128
        clr     ,-s
        tfm     s,x+
        leas    1,s
        lda     <OWN
        sta     ,u
        puls    cc
        cmpx    <WEND
        blo     pc1
        ldd     <Y0
        std     <PROW
        ldd     <X0
        lbsr    first
        lbsr    todo
        clr     <PFST
* the next one
pw1     ldd     <PNUM
        beq     pw9
        decd
        std     <PNUM
        bsr     spanat
        pshs    cc
        orcc    #$50
        sta     ,u
        ldq     ,x
        std     <X0
        clr     <Y0
        ste     <Y0+1
        lda     <OWN
        sta     ,u
        puls    cc
        ldd     <Y0
        lbsr    rowin
        ldd     V.VX2,y
        std     <PLIM
        ldd     <X0
        lbsr    border
        decd
        std     <PX1
        std     <BX
        ldd     <X0
        std     <AX
        ldd     <Y0
        std     <AY
        lbsr    changes
        pshs    a
        lbsr    row
        puls    a
        tsta
        beq     pw1
        sta     <PFST
        ldd     <PX1
        std     <PLIM
        ldd     <Y0
        decd
        cmpd    V.VY1,y
        blt     pw2
        bsr     beside
pw2     ldd     <Y0
        incd
        cmpd    V.VY2,y
        bgt     pw1
        bsr     beside
        bra     pw1
pw9     lbsr    noblks
        lbra    gout
* X = where span D is while its block, A, is in our window
spanat  pshs    d
        lsra
        lsra                    2,048 in a block
        anda    #$3E
        leax    SBK+1,pcr
        lda     a,x
        ldb     ,s+
        pshs    a
        lda     1,s             (D's lower byte)
        exg     a,b
        anda    #7
        lsld
        lsld
        addd    <LIBB
        tfr     d,x
        puls    a
        leas    1,s
        rts
* the spans of row D that touch those from X0 to PLIM
beside  std     <PROW
        lbsr    rowin
        ldd     <X0
        lbsr    clear
        cmpd    <PLIM
        bgt     be9
        cmpd    <X0
        bne     be2
        pshs    d
        lbsr    first           it can begin further left
        lbsr    todo
        puls    d
        bra     be3
be2     pshs    d
        lbsr    todo
        puls    d
be3     lbsr    border
        cmpd    <PLIM
        bgt     be9
        lbsr    clear
        cmpd    <PLIM
        ble     be2
be9     rts
* the span that begins at dot D of PROW is to be done, if it was not seen
todo    std     <CB
        lsrd
        pshs    b
        lsrd
        lsrd
        lsrd
        tfr     d,x
        lda     <PROW+1
        ldb     #40
        mul
        leax    d,x
        ldd     <LIBB
        leax    d,x
        puls    b
        andb    #7
        lda     #$80
        tstb
        beq     to2
to1     lsra
        decb
        bne     to1
to2     tfr     a,b
        pshs    cc
        orcc    #$50
        lda     PBM+1,pcr
        sta     ,u
        lda     ,x
        pshs    a
        orr     b,a
        sta     ,x
        lda     <OWN
        sta     ,u
        puls    a
        puls    cc
        andr    b,a
        bne     to8a
        ldd     <PNUM           a block for it
        bitd    #$7FF
        bne     to3
        lsra
        lsra
        anda    #$3E
        leax    SBK,pcr
        leax    a,x
        ldd     ,x
        bne     to3
        pshs    x
        lbsr    newblk
        puls    x
        std     ,x
to3     ldd     <PNUM
        bsr     spanat
        pshs    cc
        orcc    #$50
        sta     ,u
        ldd     <CB
        lde     <PROW+1
        stq     ,x
        lda     <OWN
        sta     ,u
        puls    cc
        ldd     <PNUM
        incd
        std     <PNUM
to8a    rts
* the row D in RB
rowin   ldx     #0
        lbsr    loc
        clra
        ldb     V.BPR,y
        std     <NDOT
        leau    RB,pcr
        stu     <PDST
        leau    d,u
        stu     <PEND1
        ldu     V.REG,y
ro1     ldw     <WEND
        subr    x,w
        cmpw    <NDOT
        bls     ro2
        ldw     <NDOT
ro2     pshsw
        ldd     <PDST
        pshs    cc
        orcc    #$50
        pshs    a
        lda     <BLK
        sta     ,u
        puls    a
        tfm     x+,d+
        std     <PDST
        lda     <OWN
        sta     ,u
        puls    cc
        lbsr    over
        ldd     <NDOT
        subd    ,s++
        std     <NDOT
        bne     ro1
        rts
* D = the first dot of RB, from D on, that is the border's, or that is not; PLIM + 1: none is till there
border  clr     <PE
        bra     sn1
clear   pshs    d
        ldb     V.PM,y
        leax    dotset,pcr
        lda     b,x             all the dots of a byte
        sta     <PE
        puls    d
sn1     cmpd    <PLIM
        bhi     sn9
        bsr     inrow
        lda     #$FF
        tstb
        beq     sn1b
        leax    dotset-1,pcr
        lda     b,x             not those before it
        coma
sn1b    ldx     <CA
        ldb     ,x+
        ldb     b,u
        eorb    <PE
        andr    a,b
        bne     sn3
sn2     cmpx    <PEND1
        bhs     sn8
        ldb     ,x+
        ldb     b,u
        eorb    <PE
        beq     sn2
sn3     pshs    b
        leau    RB+1,pcr
        tfr     x,d
        subr    u,d
        lda     V.PM,y
        inca
        mul
        tfr     d,x
        puls    b
sn4     lslb
        bcs     sn5
        leax    1,x
        bra     sn4
sn5     tfr     x,d
        ldu     V.REG,y
        cmpd    <PLIM
        bls     sn9
sn8     ldu     V.REG,y
        ldd     <PLIM
        incd
sn9     rts
dotset  fcb     $80,$C0,$E0,$F0,$F8,$FC,$FE,$FF
* CA = the place in RB of dot D, B = which one it is there; U: the table; X: dotset
inrow   pshs    b
        lbsr    bytes
        leax    RB,pcr
        leax    d,x
        stx     <CA
        puls    b
        andb    V.PM,y
        leau    SEEN+128,pcr
        leax    dotset,pcr
        rts
* D = where the span begins that dot D is in
first   bsr     inrow
        clra
        tstb
        beq     fr1
        leax    dotset-1,pcr
        lda     b,x             the dots before it
fr1     leax    RB,pcr
        stx     <PRB
        ldx     <CA
        ldb     ,x
        ldb     b,u
        andr    a,b
        bne     fr3
fr2     cmpx    <PRB
        bls     fr8
        ldb     ,-x
        ldb     b,u
        beq     fr2
fr3     pshs    b
        leau    RB,pcr
        tfr     x,d
        subr    u,d
        incb
        lda     V.PM,y
        inca
        mul
        tfr     d,x             the dot after that byte
        ldb     V.PM,y          back from its end to the border
        eorb    #7
        beq     fr5
        puls    a
fr4     lsra
        decb
        bne     fr4
        pshs    a
fr5     puls    a
fr6     lsra
        bcs     fr7
        leax    -1,x
        bra     fr6
fr7     tfr     x,d
        cmpd    V.VX1,y
        bge     fr9
fr8     ldd     V.VX1,y
fr9     ldu     V.REG,y
        rts
* A: does the span, X0 to PX1 of RB, lead on? If it has a dot of another colour, or the colour is 0
changes lda     <COL
        beq     cg9
        tst     <PFST
        beq     cg9
        ldd     <X0
        bsr     inrow
        lda     #V.LM
        addr    b,a
        ldb     a,y
        pshs    b               those before it do not count
        ldx     <CA
        pshs    x
        ldd     <PX1
        lbsr    inrow
        lda     #V.RM
        addr    b,a
        ldb     a,y
        puls    x
        puls    a               A before, B behind
cg1     cmpx    <CA
        beq     cg3
        pshs    b
        ldb     ,x+
        eorb    <COL
        coma
        andr    a,b
        puls    b
        bne     cg8
        clra
        bra     cg1
cg3     orr     b,a
        ldb     ,x
        eorb    <COL
        coma
        andr    a,b
        beq     cg7
cg8     ldu     V.REG,y
cg9     lda     #1
        rts
cg7     ldu     V.REG,y
        clra
        rts
* a block of memory: D; none is left: error 7
newblk  ldb     #1
        SYS     F$AllRAM
        bcc     nb9
        bsr     noblks
        ldb     #7
        lbra    gerr
nb9     rts
* and all of them go
noblks  leax    PBM,pcr
nb0     ldd     ,x
        beq     nb9
        pshs    x
        tfr     d,x
        ldb     #1
        SYS     F$DelRAM
        puls    x
        clrd
        std     ,x++
        bra     nb0
PBM     fdb     0               the block of bits for spans that were seen, and
SBK     rmb     2*33            those of the spans to do; 0 is behind them
SEEN    rmb     256
RB      rmb     160             a row of the picture
        end

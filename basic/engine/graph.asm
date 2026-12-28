* Graphics, for programs that use them: native code with a window of its own, as dbls.asm has.
* A program knows one routine, graf, whose top argument is the number of one of ours: entry.
* The screen is a window of NitrOS-9's, but we draw into its memory: I$GetStt tells its
* blocks. For a few dots at a time interrupts are masked, the block comes in place of brunlib's
* first part by the MMU's register, and that one goes back. The rules are QBasic's: which
* dots a line has, where it is cut, what a colour is
        include gdefs.asm

        pragma  autobranchlength
        org     0
        include links.asm
* what is found at SCR while a screen is open
        pragma  noautobranchlength
hooks   lbra    leave           a pause: the text's window is shown
        lbra    back            it goes on: ours
        lbra    shut            the end
        lbra    wipe            CLS
        pragma  autobranchlength
* to a routine: its number is on top
entry   equ     *
        ifne    *-GENTRY
        error   GENTRY is wrong
        endc
        ldx     <OCNT           9: here; what was printed comes first
        beq     en1
        lbsr    flush
en1     puls    d
        subb    #SECOND
        bhs     en2
        addb    #SECOND
        lslb
        leax    grafs,pcr
        ldd     d,x
        ldx     <GRAFW
        jmp     d,x
* graph2.asm's: it comes into a window of the program's
en2     leay    vars,pcr
        stu     <USAV
        lslb
        stb     <STK
        ldx     <SCR
        bne     en3
        cmpb    #2*(PUSING-SECOND)  PALETTE USING: nothing in text, as PALETTE
        lbne    gbad
        leas    6,s
        lbra    gout
en3     clrd
        std     V.SOFT,y
        lda     <PAGE
        sta     <FPGE
        lda     <LIBG
        ifdef   M6809
        ldb     <STK
        cmpb    #2*DRAW         (that and the last one have a page of their own there)
        blo     en4
        lda     LIBH
en4     equ     *
        endc
        deca
        lbsr    setpage
        ldd     <WBASE
        addd    #GENTRY2
        tfr     d,x
        jmp     ,x              9: out BXYU
grafs   fdb     g_screen
        fdb     g_pset
        fdb     g_line
        fdb     g_point
        fdb     g_color
        fdb     g_pal

* S has the arguments. A routine leaves by gout, by gores with a result, or with an error
gin     stu     <USAV           Y = ours; no screen is open: error 5
        ldx     <SCR
        beq     gbad
        leay    vars,pcr
        clrd
        std     V.SOFT,y
        rts
gbad    ldb     #5
gerr    ldu     <USAV
        lbra    rterr
goverf  ldx     V.SOFT,y
        beq     gov1
        tfr     x,s             (g_wind goes on)
        rts
gov1    ldb     #6
        bra     gerr
gout    ldu     <USAV
        lbra    rtend
gores   ldu     <USAV
        lbra    rtres

* D = a coordinate, popped; the next bit of FLG says if it is a SINGLE: rounded, half to
* even, and of the whole number the low 16 bits
coord   puls    x
        stx     <RET
        lsr     <FLG+1
        bcs     cd1
        puls    d
        jmp     [RET]
* a SINGLE that is popped, so
cdint   puls    x
        stx     <RET
cd1     ldx     #TFM
        lbsr    sstore
        bcs     goverf
        ldd     <TFM
        aslb
        rola                    its exponent
        tsta
        beq     cd0
        ldb     #158
        subr    a,b             the mantissa, 32 bits, goes right by so many
        bls     cdbig
        cmpb    #32
        bhi     cd0             below a half
        stb     <STK
        clrd
        std     <FRC
        tfr     d,x             X: is there something below FR?
        lda     <TFM+1
        ora     #$80
        ldb     <TFM+2
        lde     <TFM+3
        clrf
        pshs    a
        lda     <STK
        suba    #16             16 at once
        puls    a               (the flags stay)
        blo     cd2
        stw     <FRC
        tfr     d,w
        ldb     <STK
        subb    #16
        stb     <STK
        clrd                    (the flags do not)
        tst     <STK
        beq     cd2b
cd2     lsrd
        rorw
        ror     <FRC
        ror     <FRC+1
        bcc     cd2a
        leax    1,x
cd2a    dec     <STK
        bne     cd2
cd2b    ldd     <FRC
        cmpd    #$8000
        blo     cd4
        bhi     cd3
        cmpx    #0
        bne     cd3
        tfr     w,d
        bitb    #1
        beq     cd4
cd3     incw
cd4     tfr     w,d
        tst     <TFM
        bpl     cd9
        negd
        bra     cd9
cdbig   ldd     <TFM             -2^31 still fits
        cmpd    #$CF00
        lbne    goverf
        ldd     <TFM+2
        lbne    goverf
cd0     clrd
cd9     jmp     [RET]
* a point, popped to V.PT; the bit after its two says STEP: from V.BS
point   puls    x
        stx     <RET2
        tst     V.WIN,y
        bne     pt1
        bsr     coord
        std     V.PT+2,y
        lbsr    coord
        std     V.PT,y
        lsr     <FLG+1
        bcc     pt9
        bsr     addbs
pt9     jmp     [RET2]
pt1     leax    V.PT+4,y
        bsr     wcoord
        leax    V.PT,y
        bsr     wcoord
        lsr     <FLG+1
        bcc     pt9
        bsr     addbs
        bra     pt9
* a coordinate becomes the SINGLE at X
wcoord  ldd     ,s++
        std     <RET
        pshs    x
        puls    d
        std     <RET3
        lsr     <FLG+1
        bcs     wc1
        puls    d
        lbsr    i2fs
wc1     ldx     <RET3
wc2     lbsr    sstore
        lbcs    goverf
        jmp     [RET]
* V.PT + V.BS
addbs   tst     V.WIN,y
        bne     ab1
        ldd     V.PT,y
        addd    V.BS,y
        std     V.PT,y
        ldd     V.PT+2,y
        addd    V.BS+2,y
        std     V.PT+2,y
        rts
ab1     leax    V.PT,y
        bsr     ab2
        leax    V.PT+4,y
ab2     pshs    x
        lbsr    sload
        ldx     6,s
        leax    8,x             (V.BS is behind it)
        lbsr    sload
        lbsr    sadd
        ldx     6,s
        lbsr    sstore
        lbcs    goverf
        puls    x,pc
* 8 bytes from X to where D says, from Y on
copy8   pshs    u
        leau    d,y
        ldq     ,x
        stq     ,u
        ldq     4,x
        stq     4,u
        puls    u,pc
setlast clr     V.FRA,y
        leax    V.PT,y
        ldd     #V.LP
        bra     copy8
fromlast leax   V.LP,y
        ldd     #V.BS
        bra     copy8

* PTX and PTY: the dot of V.PT; of the point at X
dotof   leax    V.PT,y
dotx    tst     V.WIN,y
        bne     dt1
        ldd     ,x
        addd    V.OX,y
        std     <PTX
        ldd     2,x
        addd    V.OY,y
        std     <PTY
        rts
dt1     pshs    x
        lbsr    sload
        bsr     tovx
        addd    V.OX,y
        std     <PTX
        puls    x
        leax    4,x
        lbsr    sload
        bsr     tovy
        addd    V.OY,y
        std     <PTY
        rts
* the SINGLE on the stack, a place in the WINDOW, is popped: D = the column, or row, from V.OX on
tovx    puls    x
        stx     <RET3
        leax    V.WX1,y
        lbsr    sload
        lbsr    ssub
        bsr     vwide
        lbsr    smul
        bsr     wwide
        lbsr    sdiv
        bsr     vleft
tv1     lbsr    sadd
        tst     V.NOR,y
        bne     tv1a
        lbsr    cdint
tv1a    equ     *
        jmp     [RET3]
tovy    puls    x
        stx     <RET3
        leax    V.WY1,y
        tim     #2;V.WIN,y
        bne     tv2
        leax    V.WY2,y         up: from its upper end
tv2     lbsr    sload
        lbsr    ssub
        tim     #2;V.WIN,y
        bne     tv3
        bsr     minus
tv3     bsr     vhigh
        lbsr    smul
        bsr     whigh
        lbsr    sdiv
        bsr     vtop
        bra     tv1
minus   ldd     2,s
        beq     mi1
        eora    #$80
        std     2,s
mi1     rts
* onto the stack: how wide the view is, the WINDOW; where that begins; and the other way
vwide   ldd     V.VX2,y
        subd    V.VX1,y
        lbra    i2fs
vhigh   ldd     V.VY2,y
        subd    V.VY1,y
        lbra    i2fs
vleft   ldd     V.VX1,y
        subd    V.OX,y
        lbra    i2fs
vtop    ldd     V.VY1,y
        subd    V.OY,y
        lbra    i2fs
wwide   leax    V.WX2,y
        bra     ww1
whigh   leax    V.WY2,y
ww1     puls    d
        std     <RET
        pshs    x
        lbsr    sload
        ldx     6,s
        leax    -8,x            the lower end
        lbsr    sload
        lbsr    ssub
        ldd     4,s             (over the address)
        std     6,s
        ldd     2,s
        std     4,s
        puls    d
        std     ,s
        jmp     [RET]
* back: D, a column or row from V.OX on, becomes a place in the WINDOW, on the stack
towsx   puls    x               (from a SINGLE)
        stx     <RET3
        bra     tox1
towx    puls    x
        stx     <RET3
        lbsr    i2fs
tox1    equ     *
        bsr     vleft
        lbsr    ssub
        bsr     wwide
        lbsr    smul
        bsr     vwide
        lbsr    sdiv
        leax    V.WX1,y
tz1     lbsr    sload
        lbsr    sadd
        jmp     [RET3]
towsy   puls    x
        stx     <RET3
        bra     toy1
towy    puls    x
        stx     <RET3
        lbsr    i2fs
toy1    equ     *
        bsr     vtop
        lbsr    ssub
        bsr     whigh
        lbsr    smul
        bsr     vhigh
        lbsr    sdiv
        leax    V.WY1,y
        tim     #2;V.WIN,y
        bne     tz1
        bsr     minus
        leax    V.WY2,y
        bra     tz1
* the dot PTX, PTY is the last point
lastat  clr     V.FRA,y
        ldd     <PTY
        subd    V.OY,y
        ldw     <PTX
        subw    V.OX,y
        tst     V.WIN,y
        bne     la1
        stw     V.LP,y
        std     V.LP+2,y
        rts
la1     pshsw
        bsr     towy
        leax    V.LP+4,y
        lbsr    sstore
        puls    d
        bsr     towx
        leax    V.LP,y
        lbsr    sstore
        rts
* the middle of the view is
center  ldd     V.W,y
        ldw     #LINES-1
        tst     V.VIEW,y        (no VIEW, or one with SCREEN: of the screen)
        beq     ce1
        tim     #2;V.VIEW,y
        bne     ce1
        ldd     V.VX2,y
        subd    V.VX1,y
        ldw     V.VY2,y
        subw    V.VY1,y
ce1     incd
        lsrd
        addd    V.OX,y
        std     <PTX
        incw
        lsrw
        addw    V.OY,y
        stw     <PTY
        bra     lastat

* before drawing: U = the window's register, and COL from GC and FLH: 8 a colour was given,
* 32 PRESET, 64 it is PSET (-1 is a colour there, 255)
gdraw   lda     V.OWN,y
        sta     <OWN
        ldu     V.REG,y
        lda     <LIBB
        adda    #$20
        clrb
        std     <WEND
        tim     #8;<FLH
        beq     gd2
        ldd     <GC
        cmpd    #-1
        bne     gd1
        tim     #64;<FLH
        beq     gd3
gd1     bsr     fits
        bra     gd4
gd2     clrb
        tim     #32;<FLH
        bne     gd4
gd3     ldb     V.FG,y
gd4     lda     V.MUL,y
        mul
        stb     <COL
        rts
* colour B as the mode has it: more than its last is the last. (In 13 we have 16, and take the low bits)
fits    lda     V.MODE,y
        cmpa    #13
        bne     ft0
        andb    #15
ft0     cmpb    V.LAST,y
        bls     ft1
        ldb     V.LAST,y
ft1     rts

* the dot X in row B: BLK and X, its address in our window; DOT, and its NM
loc     lda     V.BPR,y
        mul
        addd    V.SOFF,y
        tfr     d,w
        tfr     x,d
        andb    V.PM,y
        stb     <DOT
        ldb     b,y
        stb     <NM
        tfr     x,d
        lsrd
        tst     V.S2,y
        beq     lc1
        lsrd
        tst     V.S3,y
        beq     lc1
        lsrd
lc1     addr    w,d
        tfr     d,x
        lsra
        lsra
        lsra
        lsra
        lsra
        adda    V.SBLK,y
        sta     <BLK
        tfr     x,d
        anda    #$1F
        ora     <LIBB
        tfr     d,x
        rts
* the dots that are 0 in NM, in the byte at X, become COL
put     pshs    cc
        orcc    #$50
        lda     <BLK
        sta     ,u
        lda     ,x
        eora    <COL
        anda    <NM
        eora    <COL
        sta     ,x
        lda     <OWN
        sta     ,u
        puls    cc,pc

* the arguments of pset and point: FLG, GC, and the point X0, Y0
args    puls    x
        stx     <CB
        lbsr    gin
        puls    d
        std     <FLG
        sta     <FLH
        puls    d
        std     <GC
        lbsr    fromlast
        lbsr    point
        lbsr    dotof
        ldq     <PTX
        stq     <X0
        jmp     [CB]
* pset(point, colour, flags)
g_pset  bsr     args
        lbsr    setlast
        ldx     #X0
        bsr     outside
        bne     ps1
        lbsr    gdraw
        ldx     <X0
        ldb     <Y0+1
        lbsr    loc
        lbsr    put
ps1     lbra    gout
* point(point, 0, flags): its colour, or -1
g_point bsr     args
        ldx     #X0
        bsr     outside
        bne     gp9
        lbsr    gdraw
        ldx     <X0
        ldb     <Y0+1
        lbsr    loc
        pshs    cc
        orcc    #$50
        lda     <BLK
        sta     ,u
        ldb     ,x
        lda     <OWN
        sta     ,u
        puls    cc
        stb     <BAT
        lda     V.PM,y          its bits down to bit 0
        suba    <DOT
        ldb     V.BITS,y
        mul
        lda     <BAT
        tstb
        beq     gp2
gp1     lsra
        decb
        bne     gp1
gp2     tfr     a,b
        andb    V.LAST,y        (that is as many ones)
        clra
        lbra    gores
gp9     ldd     #-1
        lbra    gores
* A: where the point at X is: 1 left of what can be drawn on, 2 right, 4 above, 8 below
outside clra
        ldw     ,x
        cmpw    V.VX1,y
        bge     ou1
        lda     #1
ou1     cmpw    V.VX2,y
        ble     ou2
        lda     #2
ou2     ldw     2,x
        cmpw    V.VY1,y
        bge     ou3
        ora     #4
ou3     cmpw    V.VY2,y
        ble     ou4
        ora     #8
ou4     tsta
        rts

* ------------------------------------------------------------------------------- LINE
* line(first point, second, colour, style, flags). FLH: 1 a box, 2 a filled one, 4 it
* has a style, 16 a first point
g_line  lbsr    gin
        puls    d
        std     <FLG
        sta     <FLH
        puls    d               the style; a LONG has 16 bits, too, with or without a sign
        tim     #64;<FLG+1
        beq     gl0
        pulsw
        tstd
        beq     gl0a
        incd
        lbne    goverf
        tstw
        lbpl    goverf
gl0a    tfr     w,d
gl0     std     <STY
        puls    d
        std     <GC
        tim     #4;<FLH
        bne     gl1
        ldd     #-1
        std     <STY
gl1     lbsr    twopts
        lbsr    setlast
        lbsr    gdraw
        lda     <FLH
        bita    #2
        beq     gl5
        bsr     filled
        bra     gl9
gl5     equ     *
        lda     <FLH
        bita    #1
        bne     box
        ldq     <X0
        stq     <AX
        ldq     <X1
        stq     <BX
        lbsr    line
gl9     lbra    gout
box     ldd     <STY
        incd
        bne     sbox
        ldd     <Y0
        lbsr    across
        ldd     <Y1
        lbsr    across
        ldd     <X0
        bsr     down
        ldd     <X1
        bsr     down
        bra     gl9
* with a style, that goes on from side to side: the second row, the first; the second column
sbox    ldd     <Y1
        bsr     sacross
        ldd     <Y0
        bsr     sacross
        ldd     <X1
        bsr     down
        ldd     <X0
        bsr     down
        bra     gl9
* column D, from Y0 to Y1
down    std     <AX
        std     <BX
        ldd     <Y0
        std     <AY
        ldd     <Y1
        std     <BY
        lbra    line
* row D, from the left, as a line
sacross std     <AY
        std     <BY
        ldd     <X0
        ldw     <X1
        cmpr    w,d
        ble     sa1
        exg     d,w
sa1     std     <AX
        stw     <BX
        lbra    line
* the rows between Y0 and Y1
filled  ldd     <Y0
        ldw     <Y1
        cmpr    w,d
        ble     fi1
        exg     d,w
fi1     cmpd    V.VY1,y
        bge     fi2
        ldd     V.VY1,y
fi2     cmpw    V.VY2,y
        ble     fi3
        ldw     V.VY2,y
fi3     cmpr    w,d
        bgt     fi9
        std     <Y0
        stw     <Y1
fi4     ldd     <Y0
        bsr     across
        ldd     <Y0
        incd
        std     <Y0
        cmpd    <Y1
        ble     fi4
fi9     rts
* row D from X0 to X1, in any order, as far as it can be drawn
across  std     <AY
        cmpd    V.VY1,y
        blt     ac9
        cmpd    V.VY2,y
        bgt     ac9
        ldd     <X0
        ldw     <X1
        cmpr    w,d
        ble     ac1
        exg     d,w
ac1     cmpd    V.VX1,y
        bge     ac2
        ldd     V.VX1,y
ac2     cmpw    V.VX2,y
        ble     ac3
        ldw     V.VX2,y
ac3     cmpr    w,d
        bgt     ac9
        std     <AX
        stw     <BX
        bra     row
ac9     rts
* row AY from AX to BX, all of it on the screen
row     ldd     <BX             bytes from the first to the last: in NDOT
        ldw     <AX
        lbsr    bytes
        pshs    d
        tfr     w,d
        lbsr    bytes
        puls    x
        subr    d,x
        stx     <NDOT
        ldd     <BX
        andb    V.PM,y
        addb    #V.RM
        ldb     b,y
        pshs    b               those after the last dot stay
        ldx     <AX
        ldb     <AY+1
        lbsr    loc
        ldb     <DOT
        addb    #V.LM
        ldb     b,y             and those before the first
        ldw     <NDOT
        beq     rw8             in one byte
        stb     <NM
        lbsr    put
        bsr     next
        ldd     <NDOT
        decd
        beq     rw7
rw1     std     <NDOT
        ldw     <WEND           at most FILLED bytes, and what the window still has
        subr    x,w
        cmpr    w,d
        blo     rw2
        tfr     w,d
rw2     cmpd    #FILLED
        bls     rw3
        ldd     #FILLED
rw3     pshs    cc,d
        tfr     d,w
        orcc    #$50
        lda     <BLK
        sta     ,u
        pshs    u
        ldu     #COL
        tfm     u,x+
        puls    u
        lda     <OWN
        sta     ,u
        puls    cc,d
        bsr     over
        ldw     <NDOT
        subr    d,w
        tfr     w,d
        tstd
        bne     rw1
rw7     clrb
rw8     orb     ,s+
        stb     <NM
        lbra    put
next    leax    1,x
over    cmpx    <WEND
        blo     nx9
        leax    -$2000,x
        inc     <BLK
nx9     rts
* D = the byte that dot D is in
bytes   lsrd
        tst     V.S2,y
        beq     by9
        lsrd
        tst     V.S3,y
        beq     by9
        lsrd
by9     rts

* a line from AX, AY to BX, BY, cut first
line    ldx     #AX
        lbsr    outside
        bne     ln0
        ldx     #BX
        lbsr    outside
        beq     ln0a            nothing to cut
ln0     ldx     #AX
        ldw     #BX
        lbsr    cut
        bcs     nx9
        ldx     #BX
        ldw     #AX
        lbsr    cut
        bcs     nx9
ln0a    ldd     <AX             always from left to right
        cmpd    <BX
        ble     ln1
        ldq     <AX
        ldx     <BX
        stx     <AX
        ldx     <BY
        stx     <AY
        stq     <BX
ln1     clr     <YMAJ
        lda     V.BPR,y         a row on
        tfr     a,b
        clra
        ifdef   M6809
        std     <SB
        ldd     <BY
        subd    <AY
        bge     ln2
        negd
        std     <W9
        clrd
        subd    <SB
        bra     ln2a
ln2     std     <W9
        ldd     <SB
ln2a    std     <SB
        else
        ldw     <BY
        subw    <AY
        bge     ln2
        negd
        comw
        incw
ln2     std     <SB             W: how high, D: how wide
        endc
        ldd     <BX
        subd    <AX
        cmpr    w,d
        bge     ln3
        exg     d,w
        inc     <YMAJ
        bra     ln4
ln3     tstw
        bne     ln4
        ldx     <STY            level: a row
        leax    1,x
        beq     row
ln4     incd
        std     <NDOT
        decd
        lsld
        std     <EE             three times the longer side: the error begins with that
        lsld
        std     <MAJ4
        lsrd
        lsrd
        addd    <EE
        std     <EE
        tfr     w,d
        lsld
        lsld
        std     <MIN4
        ldd     <STY
        incd
        lbne    styled
        ldx     <AX
        ldb     <AY+1
        lbsr    loc
        ldw     <EE
ln5     ldd     <NDOT           so many now
        lbeq    nx9
        subd    #BATCH
        bhs     ln6
        ldb     <NDOT+1
        clr     <NDOT
        clr     <NDOT+1
        bra     ln7
ln6     std     <NDOT
        ldb     #BATCH
ln7     stb     <BAT
        pshs    cc
        orcc    #$50
        lda     <BLK
        sta     ,u
        tst     <YMAJ
        bne     ly1
lx1     lda     ,x              along X
        eora    <COL
        anda    <NM
        eora    <COL
        sta     ,x
        bsr     right
        addw    <MIN4
        cmpw    <MAJ4
        blo     lx2
        subw    <MAJ4
        bsr     updown
lx2     dec     <BAT
        bne     lx1
lx9     lda     <OWN
        sta     ,u
        puls    cc
        bra     ln5
ly1     lda     ,x              along Y
        eora    <COL
        anda    <NM
        eora    <COL
        sta     ,x
        bsr     updown
        addw    <MIN4
        cmpw    <MAJ4
        blo     ly2
        subw    <MAJ4
        bsr     right
ly2     dec     <BAT
        bne     ly1
        bra     lx9
* the next dot; the byte's block is mapped
right   ldb     <DOT
        cmpb    V.PM,y
        blo     ri1
        clrb
        stb     <DOT
        ldb     ,y
        stb     <NM
        leax    1,x
        cmpx    <WEND
        bhs     ud2
        rts
ri1     incb
        stb     <DOT
        ldb     b,y
        stb     <NM
        rts
* the row above or below
updown  ldd     <SB
        leax    d,x
        cmpx    <WEND
        bhs     ud2
        cmpx    <LIBB
        blo     ud1
        rts
ud1     dec     <BLK
        leax    $2000,x
        bra     ud3
ud2     inc     <BLK
        leax    -$2000,x
ud3     lda     <BLK
        sta     ,u
        rts
* a line with a style: dot by dot
styled  ldw     <EE
sy1     ldd     <STY
        lsld
        bcc     sy2
        incd
        std     <STY
        pshsw
        ldx     <AX
        ldb     <AY+1
        lbsr    loc
        lbsr    put
        pulsw
        bra     sy3
sy2     std     <STY
sy3     tst     <YMAJ
        bne     sy4
        bsr     syx
        bra     sy5
sy4     bsr     syy
sy5     addw    <MIN4
        cmpw    <MAJ4
        blo     sy7
        subw    <MAJ4
        tst     <YMAJ
        bne     sy6
        bsr     syy
        bra     sy7
sy6     bsr     syx
sy7     ldd     <NDOT
        decd
        std     <NDOT
        bne     sy1
        rts
syx     ldd     <AX
        incd
        std     <AX
        rts
syy     ldd     <AY
        tst     <SB
        bmi     sz1
        incd
        incd
sz1     decd
        std     <AY
        rts

* the end at X of a line whose other end is at W is moved along it to the edge of what can be
* drawn on: left, right, above, below, in turn. Carry: nothing is left of the line
cut     stx     <CA
        stw     <CB
        lda     #1
        sta     <CBIT
cu1     ldx     <CB
        lbsr    outside
        pshs    a
        ldx     <CA
        lbsr    outside
        bita    ,s+
        bne     cu9
        bita    <CBIT
        beq     cu8
        ldu     <CB
        lda     <CBIT
        cmpa    #4
        bhs     cu2
        ldw     V.VX1,y
        cmpa    #1
        beq     cu3
        ldw     V.VX2,y
        bra     cu3
cu2     ldw     V.VY1,y
        cmpa    #4
        beq     cu2a
        ldw     V.VY2,y
cu2a    leax    2,x
        leau    2,u
cu3     ldd     ,u              how far it is to the other end; to the edge
        subd    ,x
        bge     cu4
        negd
cu4     std     <CDEN
        tfr     w,d
        subd    ,x
        bge     cu5
        negd
cu5     std     <CD
        stw     ,x              it is at the edge
        lda     <CBIT
        cmpa    #4
        blo     cu6
        leax    -2,x
        leau    -2,u
        bra     cu7
cu6     leax    2,x
        leau    2,u
cu7     ldd     ,u              the way in the other direction, by CD / CDEN
        subd    ,x
        pshs    cc
        bge     cu7a
        negd
cu7a    std     <CN
        bsr     part
        puls    cc
        bge     cu7b
        negd
cu7b    addd    ,x
        std     ,x
cu8     asl     <CBIT
        lda     <CBIT
        cmpa    #16
        bne     cu1
        ldx     <CA
        lbsr    outside
        bne     cu9
        ldu     V.REG,y
        andcc   #$FE
        rts
cu9     ldu     V.REG,y
        orcc    #1
        rts
* D = CN * CD / CDEN, to nearest, half up. They are 0 to 65535, and CD not above CDEN
part    ldd     <CN
        muld    <CD
        tst     <CN             (it takes them for signed)
        bpl     pa1
        addd    <CD
pa1     tst     <CD
        bpl     pa2
        addd    <CN
pa2     pshs    x
        ldx     #16
pa3     andcc   #$FE
        rolw
        rold
        bcs     pa4
        cmpd    <CDEN
        blo     pa5
pa4     subd    <CDEN
        incf
pa5     leax    -1,x
        bne     pa3
        puls    x
        lsld                    the rest
        bcs     pa6
        cmpd    <CDEN
        blo     pa7
pa6     incw
pa7     tfr     w,d
        rts

* ----------------------------------------------------------------------------- SCREEN
* the modes: number, window, characters, last column, bytes, more than 2 and 4 dots in a byte,
* dots in a byte - 1, last colour, times, bits
modes   fcb     1,6,40,319/256,319&255,80,1,0,3,3,$55,2
        fcb     2,5,80,639/256,639&255,80,1,1,7,1,$FF,1
        fcb     7,8,40,319/256,319&255,160,0,0,1,15,$11,4
        fcb     8,7,80,639/256,639&255,160,1,0,3,3,$55,2
        fcb     13,8,40,319/256,319&255,160,0,0,1,15,$11,4
        fcb     0
* QBasic's 16 colours for the GIME: R G B, the upper bits, then the lower
colours fcb     0,8,16,24,32,40,34,56,7,15,23,31,39,47,55,63
* and as the text's windows have them, by NitrOS-9's own palette
texts   fcb     2,1,3,7,4,6,5,0,2,1,3,7,4,6,5,0
* the colours that a mode with 4 or 2 begins with
four    fcb     0,11,13,15
twoc    fcb     0,15
wname   fcc     "/w"
        fcb     13
fonts   fcc     "/dd/sys/stdfonts"
        fcb     13
* screen(mode, page)
g_screen stu    <USAV
        leay    vars,pcr
        puls    d
        tstd
        lbne    gbad
        puls    d
        tsta
        lbne    gbad
        tstb
        bne     sc1
        ldx     <SCR            0: back to the text
        lbeq    gout
        lbsr    shut0
        lbra    gout
sc1     leax    modes,pcr
sc2     tst     ,x
        lbeq    gbad
        cmpb    ,x
        beq     sc3
        leax    MSIZE,x
        bra     sc2
sc3     ldu     <SCR
        beq     sc4
        cmpb    V.MODE,y        the one that it has: nothing happens
        lbeq    gout
sc4     pshs    x
        leau    V.J,y           graph2.asm is told where ours are
        leax    given,pcr
        ldf     #(givene-given)/2
sc4a    ldd     ,x++
        addd    <GRAFW
        std     ,u++
        decf
        bne     sc4a
        puls    x
        leau    V.MODE,y
        ldw     #MSIZE
        tfm     x+,u+
        ldx     <SCR
        beq     sc5
        lbsr    flush
        ldd     #$2400          another one: the window ends, and is made anew
        ldw     #$0002
        lbsr    esc
        bra     sc6
sc5     lbsr    flush
        clra
        lbsr    echo            (each path has its own)
        leax    wname,pcr
        lda     #3
        pshs    y
        SYS     I$Open
        puls    y
        bcs     scbad
        sta     V.PATH,y
        clr     V.SAV,y
        clr     V.SAV+1,y
        clr     V.SAV+2,y
sc6     leax    BUF,pcr         1B 20 type, from 0, 0, characters, 25 rows, colours
        ldd     #$1B20
        std     ,x
        lda     V.TYPE,y
        clrb
        std     2,x
        clra
        ldb     V.CHRS,y
        std     4,x
        lda     #LINES/8
        ldb     V.LAST,y
        std     6,x
        clrd
        std     8,x
        ldw     #10
        lbsr    send
        bcc     sc7
sc6a    ldx     <SCR            there is no room for it
        beq     sc6b
        lbsr    shut0
        bra     scbad
sc6b    lda     V.PATH,y
        SYS     I$Close
scbad   ldb     #7
        lbra    gerr
sc7     pshs    y               where is it?
        lda     V.PATH,y
        ldb     #SS.ScInf
        SYS     I$GetStt
        puls    y
        bcs     sc6a
        stb     V.SBLK,y
        stx     V.SOFF,y
* our window's register, and its block: that of brunlib's first part
        tst     <INMEM
        beq     sc8
        lda     BLKS+2*LIBPG+1
        bra     sc9
sc8     lda     <CODE+1
        adda    LPG
sc9     sta     V.OWN,y
        ldb     <LIBB
        lsrb
        lsrb
        lsrb
        lsrb
        lsrb
        cmpb    #7              (the end of that one cannot be had)
        beq     sc6a
        clra
        addd    #MMU
        std     V.REG,y
        lda     [V.REG,y]       is it so? (Six bits can be read)
        eora    V.OWN,y
        anda    #$3F
        bne     sc6a
        ldd     #$2100
        ldw     #$0002
        lbsr    esc
        ldd     #$0520          no cursor
        lbsr    codes
        ldd     #$3AC8          the font of 8 by 8
        ldw     #$0104
        lbsr    esc
        bcc     sc10
        lbsr    getfont
        ldd     #$3AC8
        ldw     #$0104
        lbsr    esc
sc10    lbsr    allpal
        lbsr    nomask
        bsr     noview
        clr     V.WIN,y
        clr     V.NOR,y
        ldd     #-1             DRAW begins anew
        std     V.DC,y
        ldd     #4
        std     V.DS,y
        clrd
        std     V.DA,y
        std     V.DKY,y
        lda     V.LAST,y
        sta     V.FG,y
        lbsr    center
        leax    hooks,pcr
        ldd     <SCR
        stx     <SCR
        tstd
        bne     sc20
* the terminal's standard paths are the window's from now on
        ldd     <WID
        std     V.WID,y
        clrb
sc11    pshs    b
        leax    BUF,pcr
        tfr     b,a
        clrb                    SS.Opt
        SYS     I$GetStt
        bcs     sc12
        tst     BUF,pcr
        bne     sc12
        lda     ,s
        SYS     I$Dup
        bcs     sc12
        inca
        ldb     ,s
        leax    V.SAV,y
        sta     b,x
        lda     V.PATH,y
        lbsr    instead
sc12    puls    b
        incb
        cmpb    #3
        bne     sc11
sc20    tst     <TTY
        beq     sc21
        clra
        ldb     V.CHRS,y
        std     <WID
        clrd
        std     <POS
sc21    lbra    gout
* standard path B is closed, and becomes another one for A
instead exg     a,b
        pshs    b
        SYS     I$Close
        puls    a
        SYS     I$Dup           (the lowest that is free)
        rts
* no VIEW; and all of the screen can be drawn on
noview  clrd
        std     V.OX,y
        std     V.OY,y
        sta     V.VIEW,y
allview clrd
        std     V.VX1,y
        std     V.VY1,y
        ldd     V.W,y
        std     V.VX2,y
        ldd     #LINES-1
        std     V.VY2,y
        rts
* the masks
nomask  leax    ,y
        clr     ,-s             the dot
nm1     ldb     V.LAST,y        its bits
        lda     V.PM,y
        suba    ,s
        pshs    b
        ldb     V.BITS,y
        mul
        puls    a
        tstb
        beq     nm3
nm2     asla
        decb
        bne     nm2
nm3     coma
        sta     V.NM,x
        lda     ,s              before it
        ldb     V.BITS,y
        mul
        lda     #$FF
        tstb
        beq     nm5
nm4     lsra
        decb
        bne     nm4
nm5     coma
        sta     V.LM,x
        ldb     V.LM,x          after it: neither
        pshs    b
        ldb     V.NM,x
        comb
        orb     ,s+
        comb
        stb     V.RM,x
        leax    1,x
        lda     ,s
        inc     ,s
        cmpa    V.PM,y
        blo     nm1
        puls    b,pc
* the system's font, from its file: that is codes that load it
getfont pshs    y
        leax    fonts,pcr
        lda     #1
        SYS     I$Open
        puls    y
        bcs     gf9
        pshs    a
gf1     lda     ,s
        leax    BUF,pcr
        pshs    y
        ldy     #BUFSIZE
        SYS     I$Read
        tfr     y,w
        puls    y
        bcs     gf2
        leax    BUF,pcr
        bsr     send
        bra     gf1
gf2     puls    a
        SYS     I$Close
gf9     rts
* to the window: 1B, A, B, E: the first F of them
esc     leax    BUF,pcr
        std     1,x
        ste     3,x
        ldb     #$1B
        stb     ,x
        clre
        bra     send
* A, B
codes   ldw     #2
codes1  leax    BUF,pcr
        std     ,x
* W bytes from X. Only D, X and W are lost
send    lda     V.PATH,y
send1   pshs    y
        tfr     w,y
        SYS     I$Write
        puls    y,pc
* colour B (QBasic's) for the window's A
pal     leax    colours,pcr
        ldb     b,x
pal1    tfr     b,e
        tfr     a,b
        ldf     #4
        lda     #$31
        bra     esc
* those of the start
allpal  lda     V.LAST,y
al1     pshs    a
        tfr     a,b
        cmpb    #15
        beq     al4
        lda     V.LAST,y
        cmpa    #15
        beq     al4
        leax    four,pcr
        cmpa    #3
        beq     al2
        leax    twoc,pcr
al2     ldb     b,x
al4     lda     ,s
        bsr     pal
        puls    a
        deca
        bpl     al1
        rts

* ------------------------------------------------------------------- pauses, and the end
* a pause: the text's window. If nothing went wrong the picture stays till a key is hit
leave   bsr     hook
        bsr     key
        bsr     text
        puls    u,pc
back    bsr     hook
        ldd     #$2100
        ldw     #$0002
        bsr     esc
        puls    u,pc
hook    puls    x
        pshs    u
        leay    vars,pcr
        jmp     ,x
* CLS D: 2 the rows of the text; 0 everything; 1 and -1 (nothing given) the VIEW, if there is one.
* Then carry says that the cursor stays
wipe    bsr     hook
        stu     <USAV
        cmpd    #2
        lbgt    gbad
        cmpd    #-1
        lblt    gbad
        lbsr    flush
        cmpd    #2
        beq     wi2
        tstd
        beq     wi1
        tst     V.VIEW,y
        beq     wi1
        lbsr    black
        lbsr    fillvu
        lbsr    center
        orcc    #1
        puls    u,pc
wi1     lbsr    center
        lda     #12
wi3     ldw     #1
        lbsr    codes1
        andcc   #$FE
        puls    u,pc
wi2     lbsr    savevu
        ldd     #LINES-9
        std     V.VY2,y
        bsr     black
        bsr     fillvu
        lbsr    backvu
        lda     #1              the cursor goes home
        bra     wi3
* the view, all of it, in colour COL
fillvu  ldd     V.VX1,y
        std     <X0
        ldd     V.VX2,y
        std     <X1
        ldd     V.VY1,y
        std     <Y0
        ldd     V.VY2,y
        std     <Y1
        lbra    filled
* drawing is in colour 0
black   lda     #32
        sta     <FLH
        lbra    gdraw
* the view put aside, for all of the screen; and back
savevu  ldq     V.VX1,y
        stq     V.NW,y
        ldq     V.VY1,y
        stq     V.NW+4,y
        lbra    allview
backvu  ldq     V.NW,y
        stq     V.VX1,y
        ldq     V.NW+4,y
        stq     V.VY1,y
        rts
shut    bsr     hook
        bsr     key
        bsr     shut0
        puls    u,pc
* to the text's window, if we know it
text    leax    V.SAV,y
        ldb     #3
te1     lda     ,x+
        bne     te2
        decb
        bne     te1
        rts
te2     deca
        ldb     #$21
        leax    BUF,pcr
        stb     1,x
        ldb     #$1B
        stb     ,x
        ldw     #2
        bra     send1
* the window ends, and the standard paths are what they were
shut0   lbsr    flush
        bsr     text
        clrb
sh1     pshs    b
        leax    V.SAV,y
        abx
        lda     ,x
        beq     sh2
        deca
        pshs    a
        lbsr    instead
        puls    a
        SYS     I$Close
sh2     puls    b
        incb
        cmpb    #3
        bne     sh1
        ldd     #$2400
        ldw     #$0002
        lbsr    esc
        lda     V.PATH,y
        SYS     I$Close
        clrd
        std     <SCR
        sta     <EKO
        ldd     V.WID,y
        std     <WID
        clrd
        std     <POS
        rts
* a key, if there is a keyboard, but not after an error
key     tst     <ERRNO
        bne     ke9
        tst     V.SAV,y
        beq     ke9
        lbsr    flush
        lda     #1              it is not shown
        lbsr    echo
ke1     clra                    those hit before do not count
        ldb     #1              SS.Ready
        SYS     I$GetStt
        bcs     ke2
        bsr     ke3
        bcc     ke1
ke2     bsr     ke3
ke9     rts
ke3     leax    BUF,pcr
        pshs    y
        ldy     #1
        clra
        SYS     I$Read
        puls    y,pc

* ------------------------------------------------------------------------------ colours
* color(first, second, third, flags): 1, 2 and 4 say which it has
g_color stu     <USAV
        leay    vars,pcr
        puls    d
        stb     <FLH
        puls    d
        std     <X1
        puls    d
        std     <Y0
        puls    d
        std     <X0
        ldx     <SCR
        lbeq    tcolor
        ldb     V.MODE,y
        cmpb    #2
        lbeq    gbad
        lda     <FLH
        bita    #4
        lbne    gbad
        bita    #1
        beq     co3
        ldb     <X0+1
        tst     <X0
        lbne    gbad
        lda     V.MODE,y
        cmpa    #1
        beq     co2
        cmpa    #13
        beq     co1
        cmpb    #15
        lbhi    gbad
co1     lbsr    fits
        stb     V.FG,y
        lda     #$32            the text has it, too
        ldf     #3
        lbsr    esc
        bra     co3
co2     andb    #15             in 1 it is the background
        clra
        lbsr    pal
co3     tim     #2;<FLH
        lbeq    gout
        ldb     <Y0+1
        tst     <Y0
        lbne    gbad
        lda     V.MODE,y
        cmpa    #13
        lbeq    gbad
        cmpa    #1
        beq     co4
        cmpb    #15
        lbhi    gbad
        clra
        lbsr    pal
        lbra    gout
co4     andb    #1              in 1: the other three, green, red, yellow or cyan, magenta, white
        addb    #10
        lda     #1
co5     pshs    d
        lbsr    pal
        puls    d
        addb    #2
        inca
        cmpa    #4
        bne     co5
        lbra    gout
* the text's: characters, their ground, the border
tcolor  lbsr    flush
        ldb     #$32
        tim     #1;<FLH
        beq     tc1
        ldx     <X0
        cmpx    #31
        lbhi    gbad
        bsr     tone
tc1     tim     #2;<FLH
        beq     tc2
        ldx     <Y0
        cmpx    #15
        lbhi    gbad
        ldb     #$33
        bsr     tone
tc2     tim     #4;<FLH
        beq     tc3
        ldx     <X1
        cmpx    #15
        lbhi    gbad
        ldb     #$34
        bsr     tone
tc3     lbra    gout
* code B with colour X, to standard output if that is a terminal
tone    tst     <TTY
        beq     to9
        pshs    b
        tfr     x,d
        andb    #15
        leax    texts,pcr
        ldb     b,x
        leax    BUF,pcr
        stb     2,x
        puls    b
        stb     1,x
        ldb     #$1B
        stb     ,x
        ldw     #3
        lda     #1
        lbsr    send1
to9     rts

* the two points of LINE and GET: X0, Y0, X1 and Y1. FLH: 16 the first is there
twopts  puls    x
        stx     <CB
        ldb     <FLG+1          the second: STEP is from the first, which comes next
        stb     <CBIT
        andb    #$FB
        stb     <FLG+1
        lbsr    point
        leax    V.PT,y
        ldd     #V.P2
        lbsr    copy8
        lbsr    fromlast
        leax    V.LP,y
        ldd     #V.PT
        lbsr    copy8
        tim     #16;<FLH
        beq     gl3
        lbsr    point
gl3     lbsr    dotof
        ldq     <PTX
        stq     <X0
        leax    V.PT,y          what the second's STEP is from
        ldd     #V.BS
        lbsr    copy8
        leax    V.P2,y
        ldd     #V.PT
        lbsr    copy8
        tim     #4;<CBIT
        beq     gl4
        lbsr    addbs
gl4     lbsr    dotof
        ldq     <PTX
        stq     <X1
        jmp     [CB]
* pal(colour, value, flags): 1: PALETTE has any; 2: the value is a LONG
g_pal   stu     <USAV
        leay    vars,pcr
        puls    d
        stb     <FLH
        bitb    #2
        beq     pl1
        puls    x               the value, in X and W. (Its first word is on top)
        pulsw
        bra     pl2
pl1     pulsw
        ldx     #0
        tste
        bpl     pl2
        leax    -1,x
pl2     puls    d
        std     <X0
        stx     <X1
        stw     <Y1
        ldx     <SCR
        lbeq    gout            (in text it changes nothing here)
        tim     #1;<FLH
        bne     pl3
        lbsr    allpal
        lbra    gout
pl3     bsr     pals
        lbra    gout
* colour X0 becomes X1, Y1, a LONG
pals    tst     <X0             a colour that QBasic has there and we have not: no error
        lbne    gbad
        ldb     <X0+1
        lda     V.MODE,y
        cmpa    #13
        beq     pl4
        cmpa    #8
        bne     pl3a
        cmpb    #15
        bra     pl3b
pl3a    cmpb    V.LAST,y
pl3b    lbhi    gbad
pl4     ldd     <X1             -1: as it was
        andd    <Y1
        incd
        lbeq    pals9
        lda     V.MODE,y
        cmpa    #13
        beq     pl5
        ldd     <X1
        lbne    gbad
        ldd     <Y1
        cmpd    #15
        lbhi    gbad
        lda     <X0+1
        cmpa    V.LAST,y
        lbhi    pals9
        lbra    pal
pl5     ldd     <X1             blue, green and red, 6 bits each: we have 2
        cmpd    #63
        lbhi    gbad
        ldd     <Y1
        bita    #$C0
        lbne    gbad
        bitb    #$C0
        lbne    gbad
        lda     <Y1+1           red
        bsr     two
        stb     <NM
        lda     <Y1             green
        bsr     two
        lsrb
        orb     <NM
        stb     <NM
        lda     <X1+1           blue
        bsr     two
        lsrb
        lsrb
        orb     <NM
        lda     <X0+1
        cmpa    V.LAST,y
        lbhi    pals9
        lbra    pal1
pals9   rts
* the upper two of six bits, A, as $20 and $04 in B
two     clrb
        bita    #$20
        beq     tw1
        ldb     #$20
tw1     bita    #$10
        beq     tw2
        orb     #$04
tw2     rts

* the sine of D, 0 to 450 degrees, on the stack, its sign in V.DSG
sine    puls    x
        stx     <RET3
        clr     V.DSG,y
        cmpd    #360
        blo     si1
        subd    #360
si1     cmpd    #180
        blo     si2
        subd    #180
        com     V.DSG,y
si2     cmpd    #90
        blo     si3
        beq     si6
        negd
        addd    #180
si3     lsld
        lsld
        leax    sines,pcr
        leax    d,x
        ldq     ,x
        ldx     #$207E
        tstd
        bne     si4
        tstw
        beq     si7
si4     bmi     si5
        addr    w,w
        rold
        leax    -1,x
        tstd
        bra     si4
si6     ldx     #$207F
        ldd     #$8000
        clrw
si5     pshsw
        pshs    d
        pshs    x
        jmp     [RET3]
si7     ldx     #0
        bra     si5
* the sines of 0 to 89 degrees, times 2^32
sines   equ     *
        fdb     $0000,$0000
        fdb     $0477,$C2CB
        fdb     $08EF,$2C65
        fdb     $0D65,$E3A4
        fdb     $11DB,$8F6D
        fdb     $164F,$D6B9
        fdb     $1AC2,$609B
        fdb     $1F32,$D44C
        fdb     $23A0,$D92D
        fdb     $280C,$16CF
        fdb     $2C74,$34FC
        fdb     $30D8,$DBBB
        fdb     $3539,$B359
        fdb     $3996,$646E
        fdb     $3DEE,$97E6
        fdb     $4241,$F706
        fdb     $4690,$2B75
        fdb     $4AD8,$DF3E
        fdb     $4F1B,$BCDD
        fdb     $5358,$6F40
        fdb     $578E,$A1D2
        fdb     $5BBE,$007F
        fdb     $5FE6,$37BC
        fdb     $6406,$F48A
        fdb     $681F,$E484
        fdb     $6C30,$B5DD
        fdb     $7039,$176B
        fdb     $7438,$B8AD
        fdb     $782F,$49D1
        fdb     $7C1C,$7BB8
        fdb     $8000,$0000
        fdb     $83D9,$8908
        fdb     $87A8,$C9F5
        fdb     $8B6D,$76BC
        fdb     $8F27,$4421
        fdb     $92D5,$E7C4
        fdb     $9679,$1824
        fdb     $9A10,$8CA3
        fdb     $9D9B,$FD8E
        fdb     $A11B,$2422
        fdb     $A48D,$BA92
        fdb     $A7F3,$7C0A
        fdb     $AB4C,$24B7
        fdb     $AE97,$71CC
        fdb     $B1D5,$2187
        fdb     $B504,$F334
        fdb     $B826,$A735
        fdb     $BB39,$FF06
        fdb     $BE3E,$BD42
        fdb     $C134,$A5A5
        fdb     $C41B,$7D16
        fdb     $C6F3,$09A9
        fdb     $C9BB,$12A0
        fdb     $CC73,$6075
        fdb     $CF1B,$BCDD
        fdb     $D1B3,$F2C9
        fdb     $D43B,$CE6D
        fdb     $D6B3,$1D45
        fdb     $D919,$AE16
        fdb     $DB6F,$50F4
        fdb     $DDB3,$D743
        fdb     $DFE7,$13BF
        fdb     $E208,$DA7B
        fdb     $E419,$00EA
        fdb     $E617,$5DDB
        fdb     $E803,$C981
        fdb     $E9DE,$1D78
        fdb     $EBA6,$34C1
        fdb     $ED5B,$EBCD
        fdb     $EEFF,$2078
        fdb     $F08F,$B213
        fdb     $F20D,$8160
        fdb     $F378,$709A
        fdb     $F4D0,$6374
        fdb     $F615,$3F1B
        fdb     $F746,$EA3A
        fdb     $F865,$4CFC
        fdb     $F970,$510A
        fdb     $FA67,$E194
        fdb     $FB4B,$EB4A
        fdb     $FC1C,$5C64
        fdb     $FCD9,$24A1
        fdb     $FD82,$354A
        fdb     $FE17,$812D
        fdb     $FE98,$FCA8
        fdb     $FF06,$9DA1
        fdb     $FF60,$5B8C
        fdb     $FFA6,$2F69
        fdb     $FFD8,$13C6
        fdb     $FFF6,$04C0

BUFSIZE equ     256
given   equ     *               in the order of graph2.asm
        fdb     across
        fdb     backvu
        fdb     bytes
        fdb     cdint
        fdb     center
        fdb     copy8
        fdb     dotof
        fdb     dotx
        fdb     down
        fdb     fillvu
        fdb     fits
        fdb     fromlast
        fdb     gdraw
        fdb     goverf
        fdb     lastat
        fdb     line
        fdb     loc
        fdb     noview
        fdb     outside
        fdb     over
        fdb     point
        fdb     put
        fdb     row
        fdb     savevu
        fdb     setlast
        fdb     tovx
        fdb     tovy
        fdb     towx
        fdb     towy
        fdb     vwide
        fdb     wc2
        fdb     wwide
        fdb     pals
        fdb     sine
        fdb     towsx
        fdb     towsy
        fdb     twopts
givene  equ     *
vars    rmb     VSIZE
BUF     rmb     BUFSIZE
        end

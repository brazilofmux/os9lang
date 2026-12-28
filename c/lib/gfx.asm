* int _gfx(struct _gfx *g): what graph.c and sound.c need to be fast, as a native function of the library.
* tools/asmobj.py makes an object file of it; c3 puts it into a page of the programs that use it.
*
* We draw into the screen's memory. For a few bytes at a time interrupts are masked, and the screen's block
* is in place of a page of the program that is in a window, but not ours: only the MMU's register changes, the system
* does not know. gopen maps a page a second time if there is no such window
CC      equ     1
        include defs.asm
MMU     equ     $FFA8
SEG     equ     40              so many bytes with interrupts masked, or DOTS
DOTS    equ     8
D.Tick  equ     $2E             in block 0: down from 60, or 50
CALC    equ     40              the loops in a turn of ca2: sound.c knows how many cycles that is
* the struct: words
G.OP    equ     0
G.X     equ     2
G.Y     equ     4
G.X2    equ     6
G.Y2    equ     8
G.C     equ     10              the colour, in all dots of a byte
G.C2    equ     12
G.E     equ     14
G.M2    equ     16
G.N2    equ     18
G.N     equ     20
G.BUF   equ     22
G.HOW   equ     24
G.W     equ     26              the screen: dots
G.H     equ     28
G.BPR   equ     30              bytes in a row
G.SH    equ     32              dots in a byte: 1 << this
G.PM    equ     34              and that - 1
G.SOFF  equ     36              where it begins
G.SBLK  equ     38
G.SPARE equ     40              a window for us, or 0
G.LN    equ     42              longs
G.LH    equ     46
G.ROW   equ     50              bytes of a row, one more on either side
* scratch: what crun's floats use, but for DRES
        org     SRET
COL     rmb     1
NM      rmb     1               the bits of a byte that stay
DOT     rmb     1               the dot in the byte
BLK     rmb     1
OWN     rmb     1               the block that belongs in the window
WIN     rmb     2               where that is, and ends
WEND    rmb     2
MASKS   rmb     2               a dot's NM; + 8 those before it; + 16 those after it
NB      rmb     2               bytes, or dots, to come
SB      rmb     2               a row on
BAT     rmb     1
FM      rmb     1
LM      rmb     1
SRC     rmb     2
TT      rmb     2
CHAIN   rmb     2
FRAC    rmb     1
MCK     rmb     2
KH      rmb     4               LH
UNI     rmb     2               a byte that all dots of which are not what scan looks for
        ifgt    .-DRES
        error   too much scratch
        endc

        org     0
        fdb     2               the frame, as c2n has it
        fcb     $F8             nat
        pshs    u
        ldy     6,u
        ldx     #WINS
        ldb     <NWIN
fw1     lda     ,x
        cmpa    <PAGE
        beq     fw2
        cmpa    #$FF
        beq     fw2
        lde     1,x
        cmpe    #$E0            (the end of that one cannot be had)
        blo     fw3
fw2     leax    3,x
        decb
        bne     fw1
        clra
        lde     G.SPARE+1,y
        beq     none
fw3     adda    <CODE+1
        sta     <OWN
        tfr     e,a
        clrb
        std     <WIN
        adda    #$20
        std     <WEND
        suba    #$20
        lsra
        lsra
        lsra
        lsra
        lsra
        ldu     #MMU
        leau    a,u
        ldb     G.SH+1,y
        decb
        lda     #24
        mul
        leax    masks1,pcr
        leax    d,x
        stx     <MASKS
        lda     G.C+1,y
        sta     <COL
        ldb     G.OP+1,y
        lslb
        leax    ops,pcr
        ldd     b,x
        jsr     d,x
        bra     fw9
none    ldd     #-1
fw9     puls    u
        jmp     <NVEC+9         (retf)
ops     fdb     dot-ops
        fdb     point-ops
        fdb     rect-ops
        fdb     line-ops
        fdb     scan-ops
        fdb     getrows-ops
        fdb     putrows-ops
        fdb     calib-ops
        fdb     four-ops
        fdb     tone-ops
masks1  fcb     $0F,$F0,0,0,0,0,0,0
        fcb     0,$F0,0,0,0,0,0,0
        fcb     $0F,0,0,0,0,0,0,0
        fcb     $3F,$CF,$F3,$FC,0,0,0,0
        fcb     0,$C0,$F0,$FC,0,0,0,0
        fcb     $3F,$0F,$03,0,0,0,0,0
        fcb     $7F,$BF,$DF,$EF,$F7,$FB,$FD,$FE
        fcb     0,$80,$C0,$E0,$F0,$F8,$FC,$FE
        fcb     $7F,$3F,$1F,$0F,$07,$03,$01,0

* D = the byte that dot X is in, in its row
byteof  ldf     G.SH+1,y
        tfr     x,d
bo1     lsrd
        decf
        bne     bo1
        rts
* the dot X in row B: BLK and X, its address in our window; DOT, and its NM
loc     pshs    b
        bsr     byteof
        tfr     d,w
        puls    b
        lda     G.BPR+1,y
        mul
        addr    w,d
        addd    G.SOFF,y
        pshs    d
        tfr     x,d
        andb    G.PM+1,y
        stb     <DOT
        ldx     <MASKS
        ldb     b,x
        stb     <NM
        lda     ,s
        lsra
        lsra
        lsra
        lsra
        lsra
        adda    G.SBLK+1,y
        sta     <BLK
        puls    d
        anda    #$1F
        ora     <WIN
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
* A = the byte at X
get     pshs    cc
        orcc    #$50
        lda     <BLK
        sta     ,u
        lda     ,x
        ldb     <OWN
        stb     ,u
        puls    cc,pc

* the dot X, Y
dot     ldx     G.X,y
        ldd     G.Y,y
dot1    cmpx    G.W,y           (below 0 it is large)
        bhs     do9
        cmpd    G.H,y
        bhs     do9
        bsr     loc
        bra     put
do9     rts
* four: X2, Y2 from X, Y to each side
four    ldx     G.X,y
        ldd     G.X2,y
        leax    d,x
        bsr     fo1
        ldd     G.X2,y
        beq     do9
        ldd     G.X,y
        subd    G.X2,y
        tfr     d,x
fo1     pshs    x
        ldd     G.Y,y
        addd    G.Y2,y
        bsr     dot1
        puls    x
        ldd     G.Y2,y
        beq     do9
        ldd     G.Y,y
        subd    G.Y2,y
        bra     dot1
* D = its colour, or -1
point   ldx     G.X,y
        cmpx    G.W,y
        bhs     po9
        ldd     G.Y,y
        cmpd    G.H,y
        bhs     po9
        bsr     loc
        bsr     get
        ldb     <NM
        comb
        andr    a,b             the dot's bits, that go down to the lowest
        lda     <NM
po1     bita    #1
        beq     po2
        lsra
        lsrb
        bra     po1
po2     clra
        rts
po9     ldd     #-1
        rts

* all from X, Y to X2, Y2, which are on the screen, and in this order
rect    ldx     G.X2,y
        lbsr    byteof
        tfr     x,w
        pshs    d
        tfr     w,d
        andb    G.PM+1,y
        addb    #16
        ldx     <MASKS
        ldb     b,x
        stb     <LM             those after the last dot stay
        ldx     G.X,y
        lbsr    byteof
        puls    x
        subr    d,x
        stx     G.N,y           bytes from the first to the last
re1     ldx     G.X,y
        ldb     G.Y+1,y
        lbsr    loc
        ldb     <DOT
        addb    #8
        pshs    x
        ldx     <MASKS
        ldb     b,x             and those before the first
        puls    x
        ldw     G.N,y
        beq     re8             in one byte
        stb     <NM
        lbsr    put
        bsr     next
        ldd     G.N,y
        decd
        beq     re7
re2     std     <NB
        bsr     chunk
        pshs    cc
        orcc    #$50
        lda     <BLK
        sta     ,u
        ifdef   M6809
        pshs    y
        ldy     #COL
        lbsr    tfm_yxp
        puls    y
        else
        pshs    u
        ldu     #COL
        tfm     u,x+
        puls    u
        endc
        lda     <OWN
        sta     ,u
        puls    cc
        bsr     over
        ldd     <NB
        bne     re2a
re7     clrb
re8     orb     <LM
        stb     <NM
        lbsr    put
        ldd     G.Y,y
        incd
        std     G.Y,y
        cmpd    G.Y2,y
        ble     re1
        rts
re2a    bra     re2
next    leax    1,x
over    cmpx    <WEND
        blo     nx9
        leax    -$2000,x
        inc     <BLK
nx9     rts
* W = so many of the NB bytes at X now: at most SEG, and what the window still has
chunk   ldd     <WEND
        subr    x,d
        cmpd    <NB
        bls     ch1
        ldd     <NB
ch1     cmpd    #SEG
        bls     ch2
        ldd     #SEG
ch2     tfr     d,w
        ldd     <NB
        subr    w,d
        std     <NB
        rts

* N dots from X, Y on. HOW: 1 the longer side is Y's. E the error, to which N2 is added; from M2 on also a
* step to the side. X2: a row on, in bytes
line    ldd     G.X2,y
        std     <SB
        ldx     G.N,y
        stx     <NB
        ldx     G.X,y
        ldb     G.Y+1,y
        lbsr    loc
        ldw     G.E,y
li1     ldd     <NB             so many now
        beq     nx9
        subd    #DOTS
        bhs     li2
        ldb     <NB+1
        clr     <NB
        clr     <NB+1
        bra     li3
li2     std     <NB
        ldb     #DOTS
li3     stb     <BAT
        pshs    cc
        orcc    #$50
        lda     <BLK
        sta     ,u
        tst     G.HOW+1,y
        bne     ly1
lx1     lda     ,x              along X
        eora    <COL
        anda    <NM
        eora    <COL
        sta     ,x
        bsr     right
        addw    G.N2,y
        cmpw    G.M2,y
        blo     lx2
        subw    G.M2,y
        bsr     updown
lx2     dec     <BAT
        bne     lx1
lx9     lda     <OWN
        sta     ,u
        puls    cc
        bra     li1
ly1     lda     ,x              along Y
        eora    <COL
        anda    <NM
        eora    <COL
        sta     ,x
        bsr     updown
        addw    G.N2,y
        cmpw    G.M2,y
        blo     ly2
        subw    G.M2,y
        bsr     right
ly2     dec     <BAT
        bne     ly1
        bra     lx9
* the next dot; the byte's block is mapped
right   ldb     <DOT
        incb
        cmpb    G.PM+1,y
        bls     ri1
        clrb
        leax    1,x
        cmpx    <WEND
        blo     ri1
        leax    -$2000,x
        inc     <BLK
        lda     <BLK
        sta     ,u
ri1     stb     <DOT
        pshs    x
        ldx     <MASKS
        ldb     b,x
        stb     <NM
        puls    x,pc
* the row above or below
updown  ldd     <SB
        leax    d,x
        cmpx    <WEND
        bhs     ud2
        cmpx    <WIN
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

* in ROW, where a whole row of the screen is: the first dot from X to X2 on (HOW: 1; or 0, back) that has colour C or
* C2, if N is 1; if N is 0 that has another one. D = its column, or one beyond X2
scan    ldx     G.X,y
        lbsr    byteof
        addd    #G.ROW+1
        leax    d,y
        ldb     G.X+1,y
        andb    G.PM+1,y
        stb     <DOT
        ldd     G.X2,y
        subd    G.X,y
        tst     G.HOW+1,y
        bne     sn1
        negd
sn1     incd
        std     <NB             dots to look at
        clr     <UNI
sn2     tst     <UNI
        beq     sn4
        ldd     <NB             bytes as the one before, of which all was passed: so are they
        ldf     G.SH+1,y
sn2a    lsrd
        decf
        bne     sn2a
        std     <TT
        beq     sn3
        tfr     d,w
        lda     <UNI+1
        tst     G.HOW+1,y
        beq     sn2d
sn2b    cmpa    ,x+
        bne     sn2c
        decw
        bne     sn2b
        bra     sn2e
sn2c    leax    -1,x
        bra     sn2e
sn2d    cmpa    ,x
        bne     sn2e
        leax    -1,x
        decw
        bne     sn2d
sn2e    ldd     <TT             so many were
        subr    w,d
        ldf     G.SH+1,y
sn2f    lsld
        decf
        bne     sn2f
        ldw     <NB
        subr    d,w
        stw     <NB
sn3     clr     <UNI
sn4     lda     ,x              a byte
        ldw     <NB
        lbeq    snend
        sta     <TT
        clr     <TT+1           dots of it looked at
sn5     pshs    x
        ldx     <MASKS
        ldb     <DOT
        ldb     b,x
        puls    x
        comb
        lda     <TT
        eora    <COL
        andr    b,a
        beq     sn6
        lda     <TT
        eora    G.C2+1,y
        andr    b,a
        beq     sn6
        tst     G.N+1,y
        beq     snhit
        bra     sn7
sn6     tst     G.N+1,y
        bne     snhit
sn7     ldd     <NB
        decd
        std     <NB
        beq     snend
        inc     <TT+1
        lda     <DOT
        tst     G.HOW+1,y
        beq     sn8
        inca
        cmpa    G.PM+1,y
        bls     sn9
        clra
        bra     sn10
sn8     deca
        bpl     sn9
        lda     G.PM+1,y
        bra     sn10
sn9     sta     <DOT
        bra     sn5
sn10    sta     <DOT            the byte ends: were all its dots passed?
        lda     <TT+1
        deca
        cmpa    G.PM+1,y
        bne     snby
        lda     <TT
        sta     <UNI+1
        lda     #1
        sta     <UNI
snby    leax    1,x
        tst     G.HOW+1,y
        lbne    sn2
        leax    -2,x
        lbra    sn2
snend   ldw     #0
        bra     sne1
snhit   ldw     <NB
sne1    ldd     G.X2,y          W dots before it
        tst     G.HOW+1,y
        beq     sne2
        subr    w,d
        incd
        rts
sne2    addr    w,d
        decd
        rts

* the bytes with the dots X to X2 of rows Y to Y2 to ROW, from its second byte on; then, if there is a BUF, there: N
* bytes a row, moved N2 bits to the left; the last one's bits in C2 become 0
getrows ldx     G.X2,y
        lbsr    byteof
        pshs    d
        ldx     G.X,y
        lbsr    byteof
        puls    x
        subr    d,x
        leax    1,x
        stx     G.M2,y          bytes of the screen
gr1     ldd     G.M2,y
        std     <NB
        leax    G.ROW+1,y
        stx     <SRC
        ldx     G.X,y
        ldb     G.Y+1,y
        lbsr    loc
gr2     lbsr    chunk
        pshs    cc
        orcc    #$50
        lda     <BLK
        sta     ,u
        pshs    u
        ldu     <SRC
        tfm     x+,u+
        stu     <SRC
        puls    u
        lda     <OWN
        sta     ,u
        puls    cc
        lbsr    over
        ldd     <NB
        bne     gr2
        ldx     G.BUF,y
        beq     gr9
        pshs    u
        tfr     x,u
        leax    G.ROW+1,y
        bsr     funnel
        ldb     G.C2+1,y
        comb
        andb    -1,u
        stb     -1,u
        stu     G.BUF,y
        puls    u
        ldd     G.Y,y
        incd
        std     G.Y,y
        cmpd    G.Y2,y
        ble     gr1
gr9     rts
* N bytes from X to U, moved N2 bits to the left
funnel  ldw     G.N,y
        ldb     G.N2+1,y
        beq     fu9
        pshs    y
        leay    fu3,pcr
        lslb                    (lsld has two bytes)
        negb
        leay    b,y
        sty     <CHAIN
fu1     ldd     ,x+
        jmp     [CHAIN]         9: go
        lsld                    9: here
        lsld
        lsld
        lsld
        lsld
        lsld
        lsld
fu3     sta     ,u+
        decw
        bne     fu1
        puls    y,pc
fu9     tfm     x+,u+
        rts

* an image's rows, at BUF, E bytes from one to the next, moved N2 bits to the left, onto the dots X to X2 of rows Y to Y2:
* N bytes. HOW: 0 as they are, 1 exclusive or, 2 and, 3 or, 4 but for dots of colour 0
putrows ldb     G.X+1,y
        andb    G.PM+1,y
        addb    #8
        ldx     <MASKS
        ldb     b,x
        stb     <FM             what stays of the first byte, of the last
        ldb     G.X2+1,y
        andb    G.PM+1,y
        addb    #16
        ldb     b,x
        stb     <LM
pr1     pshs    u
        leau    G.ROW,y
        ldx     G.BUF,y
        bsr     funnel
        puls    u
        ldd     G.BUF,y
        addd    G.E,y
        std     G.BUF,y
        ldx     G.X,y
        ldb     G.Y+1,y
        lbsr    loc
        lda     <BLK
        pshs    a,x
        clrd
        std     <TT             the first byte
        ldb     <FM
        bsr     ends
        ldd     G.N,y           the last one
        decd
        std     <TT
        leax    d,x
        lbsr    over
        ldb     <LM
        bsr     ends
        leax    G.ROW,y
        stx     <SRC
        puls    a,x
        sta     <BLK
        ldd     G.N,y
        std     <NB
pr2     lbsr    chunk
        pshs    cc
        orcc    #$50
        lda     <BLK
        sta     ,u
        pshs    u
        ldu     <SRC
        ldb     G.HOW+1,y
        beq     pset
        decb
        beq     pxor
        decb
        beq     pand
        decb
        beq     por
        lbra    pover
pset    tfm     u+,x+
pr5     stu     <SRC
        puls    u
        lda     <OWN
        sta     ,u
        puls    cc
        lbsr    over
        ldd     <NB
        bne     pr2
        ldd     G.Y,y
        incd
        std     G.Y,y
        cmpd    G.Y2,y
        ble     pr1
        rts
pxor    lda     ,u+
        eora    ,x
        sta     ,x+
        decw
        bne     pxor
        bra     pr5
pand    lda     ,u+
        anda    ,x
        sta     ,x+
        decw
        bne     pand
        bra     pr5
por     lda     ,u+
        ora     ,x
        sta     ,x+
        decw
        bne     por
        bra     pr5
* the byte TT of ROW, that goes to X: its dots in B become what changes nothing
ends    stb     <NM
        tstb
        beq     en9
        ldb     G.HOW+1,y
        beq     en2
        cmpb    #2
        beq     en1
        clra
        bra     en3
en1     lda     #$FF
        bra     en3
en2     lbsr    get
en3     pshs    x
        ldx     <TT
        leax    G.ROW,x
        addr    y,x
        ldb     ,x
        eorr    b,a             ((byte ^ A) & NM) ^ byte
        anda    <NM
        eorr    b,a
        sta     ,x
        puls    x
en9     rts
* dots of colour 0 are not drawn
pover   lda     ,u+
        beq     pv8
        ldb     G.SH+1,y
        cmpb    #1
        beq     pv4
        cmpb    #2
        beq     pv2
        ora     ,x              2 colours
        bra     pv7
pv2     tfr     a,b             the bits of a dot that has any: all of them
        lsrb
        orr     a,b
        andb    #$55
        pshs    a
        lda     #3
        mul
        bra     pv5
pv4     clrb
        bita    #$F0
        beq     pv4a
        ldb     #$F0
pv4a    bita    #$0F
        beq     pv4b
        orb     #$0F
pv4b    pshs    a
pv5     comb
        andb    ,x
        orb     ,s+
        tfr     b,a
pv7     sta     ,x+
        bra     pv9
pv8     leax    1,x
pv9     decw
        bne     pover
        lbra    pr5

* how fast are we? D = how often ca2 can run in 8 ticks of the clock
calib   ldx     <WIN
        leax    D.Tick,x
        lda     #10
        sta     <BAT
ca0     ldy     #0
        bra     ca1a
ca1     leay    1,y
ca1a    orcc    #$50
        clr     ,u
        ldb     ,x
        lda     <OWN
        sta     ,u
        andcc   #$AF
        ifdef   M6809
        lda     #CALC
ca2     deca
        bne     ca2
        else
        ldw     #CALC
ca2     decw
        bne     ca2
        endc
        cmpb    <TT
        beq     ca1
        stb     <TT
        dec     <BAT
        beq     ca5
        lda     <BAT
        cmpa    #8              (the first was no tick, perhaps; the second is where we begin)
        bhs     ca0
        bra     ca1
ca5     tfr     y,d
        rts

* LN halves of a wave, each LH loops of 5 cycles, 8 bits behind the point; C: the bits that change
        ifdef   M6809
* (on a 6809 of 8 cycles, and 38 more for each half)
tone    ldd     G.LH,y
        std     <KH
        ldd     G.LH+2,y
        std     <KH+2
        ldx     #256
        ldd     <KH+1
        cmpd    #256
        blo     to0
        ldx     #16
to0     stx     <MCK
        clr     <FRAC
        pshs    y
        lda     #2
to1     sta     <TT
        ldy     ,s
        ldd     G.LN+2,y
        subd    <MCK
        tfr     d,x
        ldd     G.LN,y
        sbcb    #0
        sbca    #0
        bcs     to2
        std     G.LN,y
        stx     G.LN+2,y
        ldx     <MCK
        bra     to3
to2     ldx     G.LN+2,y        the last
        beq     to9
        clra
        clrb
        std     G.LN,y
        std     G.LN+2,y
to3     ldy     <KH+1           the first is less by what this took
        cmpy    #10
        blo     to4
        leay    -9,y
to4     lda     <TT
        sta     >$FF20
        eora    <COL
        bra     to6
to5     sta     >$FF20
        eora    <COL
        ldb     <FRAC
        addb    <KH+3
        stb     <FRAC
        ldy     <KH+1
        bcc     to6
        leax    ,x              one loop more
        leax    ,x
to6     leay    -1,y
        bne     to6
        leax    -1,x
        bne     to5
        bra     to1
to9     puls    y,pc
        else
tone    ldq     G.LH,y
        stq     <KH
        ldd     #256
        ldw     <KH+1
        cmpw    #256
        blo     to0
        ldd     #16
to0     std     <MCK
        clr     <FRAC
        lda     #2
to1     sta     <TT
        ldq     G.LN,y
        subw    <MCK
        sbcd    #0
        bcs     to2
        stq     G.LN,y
        ldx     <MCK
        bra     to3
to2     ldx     G.LN+2,y        the last
        beq     to9
        clrd
        clrw
        stq     G.LN,y
to3     lda     <TT             the first is less by what this took
        ldw     <KH+1
        cmpw    #17
        blo     to4
        subw    #16
to4     sta     >$FF20
        eora    <COL
        bra     to6
to5     sta     >$FF20
        eora    <COL
        ldb     <FRAC
        addb    <KH+3
        stb     <FRAC
        ldw     <KH+1
        adcr    0,w
to6     decw
        bne     to6
        leax    -1,x
        bne     to5
        bra     to1
to9     rts
        endc

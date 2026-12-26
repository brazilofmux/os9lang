* Graphics, for programs that use them: native code with a window of its own, as dbls.asm has.
* A program knows one routine, graf, whose top argument is the number of one of ours: entry.
* The screen is a window of NitrOS-9's, but we draw into its memory: I$GetStt tells its
* blocks. For a few dots at a time interrupts are masked, the block comes in place of brunlib's
* first part by the MMU's register, and that one goes back. The rules are QBasic's: which
* dots a line has, where it is cut, what a colour is
BASIC   equ     1
        include defs.asm
        include bdefs.asm
I$Dup   equ     $82
SS.ScInf equ    $8F             the screen: A blocks, from B on, X the offset there; Y, U: its size
MMU     equ     $FFA8           a process's registers
LINES   equ     200
BATCH   equ     8               dots drawn with interrupts masked, and bytes filled
FILLED  equ     128

* scratch, in place of LONG's and DOUBLE's, which nothing needs over a statement
        org     XS              while the arguments are read
FLG     rmb     2               what the statement has, see its routine
RET     rmb     2
RET2    rmb     2
TFM     rmb     4               a SINGLE as memory has it
FRC     rmb     2
STK     rmb     1
BSX     rmb     2               what STEP counts from
BSY     rmb     2
PTX     rmb     2               a point
PTY     rmb     2
        org     XS              and while we draw
COL     rmb     1               the colour, in all dots of a byte
NM      rmb     1               the bits of a byte that stay
DOT     rmb     1               the dot in the byte, from the left
BLK     rmb     1               the block, and the window's own
OWN     rmb     1
WEND    rmb     2               the window's end
MAJ4    rmb     2               four times the longer side, and the other
MIN4    rmb     2
NDOT    rmb     2               dots, or bytes, to come
SB      rmb     2               a row down or up, in bytes
BAT     rmb     1
YMAJ    rmb     1               the longer side is Y's
EE      rmb     2
CA      rmb     2               clipping: this end, the other one
        org     XS+24
STY     rmb     2               the style
FLH     rmb     1               FLG's first byte
GC      rmb     2               the colour as it was given
X0      rmb     2               the first point, and the second
Y0      rmb     2
X1      rmb     2
Y1      rmb     2
AX      rmb     2               the line that is drawn: its ends. The order is used
AY      rmb     2
BX      rmb     2
BY      rmb     2
CB      rmb     2
CBIT    rmb     1
CN      rmb     2
CD      rmb     2
CDEN    rmb     2
        ifgt    .-ENDSCR
        error   too much scratch
        endc

* ours, while a screen is open; Y points here. The masks must be first
        org     0
V.NM    rmb     8               by dot: the bits that stay
V.LM    rmb     8               those of the dots before it
V.RM    rmb     8               those of the dots after it
* a mode's: as in modes
V.MODE  rmb     1
V.TYPE  rmb     1               the window's type
V.CHRS  rmb     1               characters in a row
V.W     rmb     2               the last column
V.BPR   rmb     1               bytes in a row
V.S2    rmb     1               more than 2 dots in a byte? more than 4?
V.S3    rmb     1
V.PM    rmb     1               dots in a byte - 1
V.LAST  rmb     1               the last colour
V.MUL   rmb     1               a colour in all dots of a byte is it times this
V.BITS  rmb     1               bits in a dot
V.FG    rmb     1
V.PATH  rmb     1
V.SBLK  rmb     1
V.SOFF  rmb     2
V.OWN   rmb     1
V.REG   rmb     2
V.VX1   rmb     2               what can be drawn on
V.VX2   rmb     2
V.VY1   rmb     2
V.VY2   rmb     2
V.LX    rmb     2               the last point
V.LY    rmb     2
V.SAV   rmb     3               the standard paths that were the text's, + 1
V.WID   rmb     2
VSIZE   equ     .
MSIZE   equ     V.FG-V.MODE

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
        ldx     <OCNT           what was printed comes first
        beq     en1
        lbsr    flush
en1     puls    d
        lslb
        leax    grafs,pcr
        ldd     d,x
        ldx     <GRAFW
        jmp     d,x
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
        rts
gbad    ldb     #5
gerr    ldu     <USAV
        lbra    rterr
goverf  ldb     #6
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
* PTX and PTY: a point, popped; the bit after its two says STEP: from BSX and BSY
point   puls    x
        stx     <RET2
        bsr     coord
        std     <PTY
        bsr     coord
        std     <PTX
        lsr     <FLG+1
        bcc     pt9
        ldd     <PTX
        addd    <BSX
        std     <PTX
        ldd     <PTY
        addd    <BSY
        std     <PTY
pt9     jmp     [RET2]
fromlast ldd    V.LX,y
        std     <BSX
        ldd     V.LY,y
        std     <BSY
        rts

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
        ldq     <PTX
        stq     <X0
        jmp     [CB]
* pset(point, colour, flags)
g_pset  bsr     args
        stq     V.LX,y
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
gl1     clrd                    the second: STEP is from the first, which comes next
        std     <BSX
        std     <BSY
        ldb     <FLG+1
        stb     <CBIT
        lbsr    point
        ldq     <PTX
        stq     <X1
        lbsr    fromlast
        ldq     <BSX
        stq     <X0
        tim     #16;<FLH
        beq     gl3
        lbsr    point
        ldq     <PTX
        stq     <X0
gl3     tim     #4;<CBIT
        beq     gl4
        ldd     <X1
        addd    <X0
        std     <X1
        ldd     <Y1
        addd    <Y0
        std     <Y1
gl4     ldq     <X1
        stq     V.LX,y
        lbsr    gdraw
        lda     <FLH
        bita    #2
        lbne    filled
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
        bgt     gl9
        std     <Y0
        stw     <Y1
fi4     ldd     <Y0
        bsr     across
        ldd     <Y0
        incd
        std     <Y0
        cmpd    <Y1
        ble     fi4
        bra     gl9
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
rw3     tfr     d,w
        pshs    cc,d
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
        ldw     <BY
        subw    <AY
        bge     ln2
        negd
        comw
        incw
ln2     std     <SB             W: how high, D: how wide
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
sc4     leau    V.MODE,y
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
        clrd                    all of it can be drawn on
        std     V.VX1,y
        std     V.VY1,y
        ldd     V.W,y
        std     V.VX2,y
        ldd     #LINES-1
        std     V.VY2,y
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
* the last point in the middle
center  ldd     V.W,y
        incd
        lsrd
        std     V.LX,y
        ldd     #LINES/2
        std     V.LY,y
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
wipe    bsr     hook
        lbsr    center
        lbsr    flush
        lda     #12
        ldw     #1
        lbsr    codes1
        puls    u,pc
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
pl3     tst     <X0             a colour that QBasic has there and we have not: no error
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
        lbeq    gout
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
        lbhi    gout
        lbsr    pal
        lbra    gout
pl5     ldd     <X1             blue, green and red, 6 bits each: we have 2
        cmpd    #63
        lbhi    gbad
        ldd     <Y1
        bitd    #$C0C0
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
        lbhi    gout
        lbsr    pal1
        lbra    gout
* the upper two of six bits, A, as $20 and $04 in B
two     clrb
        bita    #$20
        beq     tw1
        ldb     #$20
tw1     bita    #$10
        beq     tw2
        orb     #$04
tw2     rts

BUFSIZE equ     256
vars    rmb     VSIZE
BUF     rmb     BUFSIZE
        end

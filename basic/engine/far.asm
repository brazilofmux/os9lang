* Large arrays: numbers, records and strings of a fixed length whose arrays have no room in the 64K are in
* blocks of memory of their own. Part of music.asm, but what a program needs at each element is
* copied to the arrays' memory when the first large array is made: res.
* An element is never where the program can point to it. It is copied to a small buffer, whose address the program gets. aixl, for
* reading, uses always the same one, LB: the compiler sees to it that the value is taken at once. The others give one
* of two, W1 and W2, that is written back when the next needs its place; reading looks there first. So
* no more than two elements can wait to be stored in, as SWAP has them, and nothing that may use
* others comes between: the compiler works a value out before the place it goes to.
* For the copy the block comes in place of brunlib's first part, by the MMU's register, while interrupts are masked: the 64K lose no window.
* A record that is a procedure's argument is in a buffer of its own, a pin, until the call ends (apin, aunp), so
* all who use that element meanwhile use the same bytes. One that an error left there goes when the
* next is made and the stack is above it.
* The descriptor of such an array has $80 at 4, its steps count elements, and what it points to is in the arrays' memory:
P.BLK   equ     0               its first block, and how many; they lie side by side
P.CNT   equ     2
P.NEXT  equ     3               the next of these arrays
P.PER   equ     5               elements in a block, bytes of one, how many in all
P.SIZE  equ     7
P.TOT   equ     9
P.LEN   equ     13
* a buffer: the block (0: it is free) and the place there, its bytes, its address
S.BLK   equ     0
S.OFF   equ     1
S.SIZE  equ     3
S.BUF   equ     5
S.LEN   equ     7
* a pin begins as they do, and then: the next, S when it was made, how often it is there, the bytes
N.NEXT  equ     7
N.STK   equ     9
N.CNT   equ     11
N.LEN   equ     12
MMU     equ     $FFA8           a process's registers
SPARE   equ     4096            what must stay free if an array is to have its place in the 64K
OUTS    equ     WORK+100
        include numbers.inc
FN      equ     SRET            what ndim works with: elements so far
FT      equ     FN+4
FCNT    equ     FT+4
FPER    equ     FCNT+2
FBLK    equ     FPER+2
FX      equ     FBLK+2
FBND    equ     FX+2

* ndim(first, last, ..., how many pairs, bytes, at): adim for numbers. Number 3: only if it is not
* there yet, for arrays with fixed bounds, whose DIM may come again; ERASE leaves those, all 0
r_ndim  stb     <FBND
        cmpb    #3
        bne     nd1
        ldd     [,s]
        beq     nd1
        ldd     4,s
        lslb
        lslb
        clra
        addb    #6
        leas    d,s
        lbra    ftend
nd1     ldx     ,s
        ldd     ,x
        lbne    near            (error 10)
        ldd     4,s
        tst     5,x
        beq     nd1a
        cmpb    5,x
        lbne    near            (error 9; and all other mistakes, too)
nd1a    stb     <FCNT
        lslb
        lslb
        clra
        leay    d,s
        leay    6,y             behind the first pair
        clrd
        ldw     #1
        stq     <FN
nd2     leay    -4,y
        ldd     ,y
        subd    2,y
        lbvs    near
        lblt    near
        incd
        lbmi    near
        ldw     <FN             a step has 16 bits
        lbne    nd7
        bsr     times
        stq     <FN
        dec     <FCNT
        bne     nd2
        ldd     <FN             would it have room in the 64K?
        bne     nfar
        ldd     2,s
        bsr     times
        stq     <FT
        tstd
        bne     nfar
        tstw
        bmi     nfar
        bsr     room
        bhs     near
        lbsr    sgc
        bsr     room
        bhs     near
        bra     nfar
* Q = D * the word at FN+2, which has no sign
times   std     <FX
        muld    <FN+2
        tst     <FN+2
        bpl     tm9
        addd    <FX
tm9     rts
room    ldd     <ARRB
        subd    <SPTR
        blo     rm9
        subd    <FT+2
        blo     rm9
        cmpd    #SPARE+4
rm9     rts
* as other arrays: adim does it
near    ldw     #2*N.adim
        ldd     [,s]
        bne     ne1
        ldb     <FBND
        cmpb    #3
        bne     ne1
        ldd     <FT+2           adst does, when there is a place
        lbsr    aget
        ldy     ,s
        sty     -2,x
        pshs    x
        ldw     #2*N.adst
ne1     ldx     <LIBB
        ldd     w,x
        leax    d,x
        pshs    x
        lda     <FPGE           (we may not be there when that comes back: it goes to adim)
        lbra    setpage
nd7     ldb     #7
        lbra    rterr
nfar    ldw     #8192
        clrd
        divq    2,s
        tstw
        beq     nd7             a record that is too large
        stw     <FPER
        ldd     #255            at most so many blocks
        muld    <FPER
        subw    <FN+2
        sbcd    <FN
        blo     nd7
        ldq     <FN
        addw    <FPER
        adcd    #0
        subw    #1
        sbcd    #0
        divq    <FPER
        stf     <FBLK
        ldx     <FARV
        bne     nd4
        ldd     #RESLEN         the first one
        lbsr    aget
        stx     <FARV
        pshs    x
        leay    res,pcr
        ldw     #RESLEN
        tfm     y+,x+
        puls    x
        ldd     rtres+1,pcr     where it goes on, and our window
        std     X.RT+1,x
        ldd     rtend+1,pcr
        std     X.RTD+1,x
        ldd     rterr+1,pcr
        std     X.ERR+1,x
        lda     <LIBB
        lsra
        lsra
        lsra
        lsra
        lsra
        adda    #MMU&255
        sta     X.M1+2,x
        sta     X.M2+2,x
        sta     X.M3+2,x
        sta     X.M4+2,x
        lbsr    ownblk
        sta     X.OWN+1,x
        sta     X.OWN2+1,x
        ldy     <LIBB
        ldd     RLINE+6,y
        leay    d,y
        sty     X.GET+1,x
        ldy     <LIBB
        ldd     RLINE+8,y
        leay    d,y
        sty     X.GIVE+1,x
nd4     ldd     2,s             its elements must fit in the buffers
        cmpd    X.CAP,x
        bls     nd5
        jsr     15,x
        ldx     <FARV
        ldd     X.LB+S.BUF,x
        beq     nd4a
        clrw
        stw     X.CAP,x         (there may be no room for the others)
        stw     X.LB+S.BUF,x
        tfr     d,x
        lbsr    agive
nd4a    ldd     2,s
        muld    #3
        tfr     w,d
        lbsr    aget
        tfr     x,d
        ldx     <FARV
        std     X.LB+S.BUF,x
        addd    2,s
        std     X.W1+S.BUF,x
        addd    2,s
        std     X.W2+S.BUF,x
        ldd     2,s
        std     X.CAP,x
nd5     ldd     #P.LEN
        lbsr    aget
        ldb     <FBLK
        pshs    x
        SYS     F$AllRAM
        puls    x
        bcc     nd6
        lbsr    agive           no blocks: in the 64K, if it can be
        ldd     <FN
        bne     nd7
        ldd     2,s
        bsr     times2
        stq     <FT
        tstd
        lbne    nd7
        lbra    near
times2  lbra    times
nd6     std     P.BLK,x
        lda     <FBLK
        sta     P.CNT,x
        ldd     <FPER
        std     P.PER,x
        ldd     2,s
        std     P.SIZE,x
        ldq     <FN
        stq     P.TOT,x
        ldy     <FARV
        ldd     X.HEAD,y
        std     P.NEXT,x
        stx     X.HEAD,y
        ldy     ,s
        stx     ,y
        sty     -2,x            whose it is
        ldy     <FARV
        jsr     27,y
* and the descriptor
        ldx     ,s
        ldd     2,s
        std     2,x
        ldd     4,s
        stb     <FCNT
        lda     <FBND           ($81: with fixed bounds)
        adda    #$7E
        std     4,x
        lslb
        lslb
        clra
        addd    #6
        leay    d,s
        sty     <FT
        leax    6,x
        ldd     #1
        std     <FN+2
nd8     leay    -4,y
        ldd     2,y
        std     ,x
        ldd     ,y
        subd    2,y
        incd
        std     2,x
        ldw     <FN+2
        stw     4,x
        bsr     times2
        stw     <FN+2
        leax    6,x
        dec     <FCNT
        bne     nd8
        lds     <FT
        lbra    ftend
* A: the block in the window with brunlib's first part
ownblk  tst     <INMEM
        beq     ob1
        lda     BLKS+2*LIBPG+1
        rts
ob1     lda     <CODE+1
        adda    <LPG
        rts
        include arrmem.asm

* ------------------------------------------------- what is copied, and must run anywhere
        pragma  noautobranchlength
res     equ     *
        lbra    xaix            0
        lbra    xaoff           3
        lbra    xaref           6
        lbra    xfree           9
        lbra    xexit           12: FARX
        lbra    xflush          15
        lbra    xpset           18: for GET, PUT and PALETTE USING with such an array
        lbra    xpin            21
        lbra    xpout           24
        lbra    xzero           27
        lbra    xunp            30
rtr     jmp     >0
rtd     jmp     >0
rte     jmp     >0
rtn     jmp     >0
rgv     jmp     >0
CAP     fdb     0               the bytes that a buffer has
PINS    fdb     0               the pins
HEAD    fdb     0               the last of these arrays
TOG     fcb     0               not 0: W2 was used last
LNUM    fdb     0,0             the element found last
DSC     fdb     0
PBASE   fdb     0,0             where the image begins
PBLK    fcb     0
XQ      fdb     0,0
XP      fdb     0
LB      rmb     S.LEN
W1      rmb     S.LEN
W2      rmb     S.LEN
X.RT    equ     rtr-res
X.RTD   equ     rtd-res
X.ERR   equ     rte-res
X.GET   equ     rtn-res
X.GIVE  equ     rgv-res
X.CAP   equ     CAP-res
X.HEAD  equ     HEAD-res
X.LB    equ     LB-res
X.W1    equ     W1-res
X.W2    equ     W2-res
X.M1    equ     cp1-res
X.M2    equ     cp2-res
X.OWN   equ     cpo-res
X.M3    equ     xz3-res
X.M4    equ     xz4-res
X.OWN2  equ     xz5-res
        pragma  autobranchlength
xbad    ldb     #9
        bra     rte
* aix, and the like: X the descriptor, the indexes on the stack
xaix    stx     DSC,pcr
        ldb     5,x
        stb     <SCNT
        lslb
        clra
        leay    d,s
        sty     <SQ2
        leax    6,x
        ldd     ,--y            the first step is 1
        subd    ,x
        cmpd    2,x
        bhs     xbad
        tfr     d,w
        clrd
        stq     <T0
        bra     xa3
xa1     leax    6,x
        ldd     ,--y
        subd    ,x
        cmpd    2,x
        bhs     xbad
        std     <SQ1
        muld    4,x
        tst     4,x             (it has no sign)
        bpl     xa2
        addd    <SQ1
xa2     addw    <T0+2
        adcd    <T0
        stq     <T0
xa3     dec     <SCNT
        bne     xa1
        lds     <SQ2
        ldq     <T0
* element Q
xloc    stq     LNUM,pcr
        ldx     [DSC,pcr]
        divq    P.PER,x         W: the block
        stf     <T0
        muld    P.SIZE,x        W: where in it
        lda     <T0
        adda    P.BLK+1,x
        leay    W1,pcr          is it in one of those?
        cmpw    S.OFF,y
        bne     xl1
        cmpa    S.BLK,y
        bne     xl1
        bsr     xread
        beq     xhit
        clr     TOG,pcr         (that one was used last)
        bra     xhit
xl1     leay    S.LEN,y
        cmpw    S.OFF,y
        bne     xl2
        cmpa    S.BLK,y
        bne     xl2
        bsr     xread
        beq     xhit
        lda     #$FF
        sta     TOG,pcr
        bra     xhit
xl2     ldy     PINS,pcr        or a pin?
        beq     xl2c
xl2a    cmpw    S.OFF,y
        bne     xl2b
        cmpa    S.BLK,y
        beq     xhit
xl2b    ldy     N.NEXT,y
        bne     xl2a
xl2c    sta     <T0
        ldd     P.SIZE,x
        std     <T1
        bsr     xread
        bne     xl4
        leay    LB,pcr
        bra     xl6
xl4     cmpb    #N.apin
        beq     xpin1
        leay    W2,pcr
        com     TOG,pcr         the one that was not taken last
        bne     xl5
        leay    -S.LEN,y
xl5     bsr     back
xl6     lda     <T0
        sta     S.BLK,y
        stw     S.OFF,y
        ldd     <T1
        std     S.SIZE,y
        clra
        bsr     move
xhit    ldx     <IPSAV          (it can be in one of ours already)
        ldb     -1,x
        cmpb    #N.apin
        beq     xh1
xh0     ldd     S.BUF,y
        bra     rtr
xh1     bsr     ispin
        beq     xh2             in W1 or W2: from there
        inc     N.CNT,y
        bra     xh0
xh2     bsr     xflush
        ldq     LNUM,pcr
        lbra    xloc
* Z: Y is W1 or W2, and no pin
ispin   leax    W1,pcr
        cmpr    x,y
        beq     is9
        leax    S.LEN,x
        cmpr    x,y
is9     rts
* a pin: at first those go that nobody can want
xpin1   pshsw
        leay    PINS-N.NEXT,pcr
xi0     ldx     N.NEXT,y
        beq     xi1
        cmps    N.STK,x
        bls     xi0a
        bsr     drop1
        bra     xi0
xi0a    leay    ,x
        bra     xi0
xi1     ldd     <T0             (B is T0+1: nothing)
        pshs    a
        ldd     <T1
        pshs    d
        addd    #N.LEN
        bsr     rtn             (T0 to T2 are its own)
        ldd     PINS,pcr
        std     N.NEXT,x
        stx     PINS,pcr
        leay    ,x
        puls    d
        std     S.SIZE,y
        puls    a
        sta     S.BLK,y
        pulsw
        stw     S.OFF,y
        leax    N.LEN,y
        stx     S.BUF,y
        sts     N.STK,y
        clr     N.CNT,y
        clra
        bsr     move
        bra     xhit
* pin X, which is behind Y, is written back and goes; Y stays
drop1   ldd     N.NEXT,x
        std     N.NEXT,y
        pshs    y
        leay    ,x
        pshs    x
        bsr     back
        puls    x
        bsr     rgv
        puls    y,pc
* aunp(address)
xunp    ldd     ,s++
        leay    PINS-N.NEXT,pcr
xu1     ldx     N.NEXT,y
        beq     xu9             (that array was not a large one)
        cmpd    S.BUF,x
        beq     xu2
        leay    ,x
        bra     xu1
xu2     dec     N.CNT,x
        bne     xu9
        bsr     drop1
xu9     bra     rtd
* Z: it is to be read only
xread   ldx     <IPSAV
        ldb     -1,x
        cmpb    #N.aixl
        beq     xr9
        cmpb    #N.aixnl
xr9     rts
* what is in buffer Y is written back; W and Y stay
back    tst     S.BLK,y
        beq     bk9
        pshsw
        lda     #1
        bsr     move
        clr     S.BLK,y
        pulsw
bk9     rts
* buffer Y from its place (A = 0), or there
move    pshs    y
        tsta
        pshs    cc
        ldx     S.BUF,y
        ldd     S.OFF,y
        addd    <LIBB
        ldw     S.SIZE,y
        pshs    d
        lda     S.BLK,y
        puls    y
        puls    cc
        bsr     copy
        puls    y,pc
* W bytes from block A, at Y in our window, to X (Z), or there from X. Interrupts are masked meanwhile
copy    pshs    cc
        orcc    #$50
cp1     sta     >MMU
        lda     ,s
        bita    #4
        beq     cpy1
        tfm     y+,x+
        bra     cpo
cpy1    tfm     x+,y+
cpo     lda     #0
cp2     sta     >MMU
        puls    cc,pc

* aoff(address, at): the element that was found last
xaoff   leas    2,s
        ldq     LNUM,pcr
        pshsw
        bra     rtr
* aref(element, at)
xaref   stx     DSC,pcr
        ldx     ,x
        puls    d
        pulsw
        stq     <T0
        subw    P.TOT+2,x       (there may be fewer now)
        sbcd    P.TOT,x
        bhs     xbad
        ldq     <T0
        lbra    xloc
* both are written back, and free
xflush  leay    W1,pcr
        bsr     back
        leay    S.LEN,y
        bra     back
* the array of descriptor X goes; X stays. Or if it has fixed bounds, it is all 0, and that was all for aer
xfree   pshs    x
        bsr     xflush
        ldx     ,s
        lda     4,x
        ldx     ,x
        lsra
        bcc     xf0
        bsr     xzero
        ldx     [,s]
        lda     #1
        bsr     pinned
        leas    6,s
        rts
xf0     clra
        bsr     pinned
        leay    HEAD-P.NEXT,pcr
xf1     cmpx    P.NEXT,y
        beq     xf2
        ldy     P.NEXT,y
        bne     xf1
        bra     xf3             (it cannot be)
xf2     ldd     P.NEXT,x
        std     P.NEXT,y
        bsr     xgive
xf3     puls    x,pc
* the pins of the array at X: they are read again (A = 1), or belong to nothing now. X stays
pinned  ldy     PINS,pcr
        beq     pd9
        pshs    a
pd1     lda     S.BLK,y
        suba    P.BLK+1,x
        cmpa    P.CNT,x
        bhs     pd3
        lda     ,s
        bne     pd2
        sta     S.BLK,y
        bra     pd3
pd2     pshs    x
        clra
        bsr     move
        puls    x
pd3     ldy     N.NEXT,y
        bne     pd1
        puls    a
pd9     rts
* the array at X all 0: 512 bytes at a time
xzero   lda     P.CNT,x
        ldb     P.BLK+1,x
        std     <T0
        clr     ,-s
xz1     ldx     <LIBB
        ldb     #16
xz2     ldw     #512
        lda     <T0+1
        orcc    #$50
xz3     sta     >MMU
        tfm     s,x+
xz5     lda     #0
xz4     sta     >MMU
        andcc   #$AF
        decb
        bne     xz2
        inc     <T0+1
        dec     <T0
        bne     xz1
        puls    a,pc
xgive   ldb     P.CNT,x
        ldx     P.BLK,x
        SYS     F$DelRAM
        rts
* all go
xexit   ldy     HEAD,pcr
xe1     beq     xe9
        tfr     y,x
        pshs    y
        bsr     xgive
        puls    y
        ldy     P.NEXT,y
        bra     xe1
xe9     rts

* an image in the array of descriptor X, from its beginning (D = 0) or the element found last on:
* D = how many bytes there are, at most 65535
xpset   pshs    d,x
        bsr     xflush
        ldx     [2,s]
        lda     P.BLK+1,x
        sta     PBLK,pcr
        ldd     ,s++
        beq     xp1
        ldq     LNUM,pcr
        bra     xp2
xp1     clrw
xp2     bsr     xbytes
        stq     PBASE,pcr
        ldq     P.TOT,x
        bsr     xbytes
        subw    PBASE+2,pcr
        sbcd    PBASE,pcr
        beq     xp3
        ldw     #65535
xp3     tfr     w,d
        puls    x,pc
* Q elements are Q bytes: 2, 4 or 8 each
xbytes  pshs    a
        lda     P.SIZE+1,x
        sta     <SCNT
        puls    a
xb1     lsr     <SCNT
        beq     xb2
        addr    w,w
        rold
        bra     xb1
xb2     rts
* W bytes of it, from D on, to X, or there from X
xpin    clr     <T0
        bra     xq1
xpout   clr     <T0
        inc     <T0
xq1     stw     <T1
        stx     <T2
        tfr     d,w
        clrd
        addw    PBASE+2,pcr
        adcd    PBASE,pcr
xq2     stq     XQ,pcr
        divq    #8192           W: the block, D: where in it
        pshs    d
        ldd     #8192
        subd    ,s
        cmpd    <T1
        bls     xq3
        ldd     <T1
xq3     std     XP,pcr
        puls    d
        addd    <LIBB
        tfr     d,y
        tfr     f,a
        adda    PBLK,pcr
        ldw     XP,pcr
        ldx     <T2
        tst     <T0
        bsr     copy
        stx     <T2
        ldd     <T1
        subd    XP,pcr
        std     <T1
        beq     xq9
        ldq     XQ,pcr
        addw    XP,pcr
        adcd    #0
        bra     xq2
xq9     rts
RESLEN  equ     *-res           9: run (a 6809: what stands for its instructions must be copied, too)

* DATE$ and TIME$
now     ldx     #WORK
        SYS     $15             F$Time
        ldy     #OUTS
        rts
two     clra                    B as two digits at Y
        tfr     d,w
        clrd
        divq    #10
        tfr     f,a
        addd    #$3030
        std     ,y++
        rts
r_date  bsr     now
        ldb     1,x
        bsr     two
        lda     #'-
        sta     ,y+
        ldb     2,x
        bsr     two
        lda     #'-
        sta     ,y+
        ldb     ,x
        lda     #19
        cmpb    #100
        blo     dt1
        subb    #100
        inca
dt1     pshs    b
        tfr     a,b
        bsr     two
        puls    b
        bsr     two
        bra     dt2
r_time  bsr     now
        ldb     3,x
        bsr     two
        lda     #':
        sta     ,y+
        ldb     4,x
        bsr     two
        lda     #':
        sta     ,y+
        ldb     5,x
        bsr     two
dt2     ldd     #OUTS
        pshs    d
        subr    d,y
        tfr     y,d
        lbsr    snew
        puls    y
        ldw     <SLEN
        tfm     y+,x+
        lbsr    sresult
        lbra    ftres


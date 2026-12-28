* cb_n(op, ...): all that is done with numbers. A native function; what one looks like is in ../../c/lib/far.asm.
*
* A number between two operations is an entry of a stack in cb_ws: its sign ($40 or 0), 1 if it is none (a division by 0), how many
* of its words are behind the point, how many it has, and these: four digits each, 0 to 9999, the lowest first. So what is before
* the point and behind it is always in other words, and fields of any scale can be added without a multiplication.
*
*  0 load p,f     1 a+b   2 a-b   3 b-a   4 a*b   5 a/b   6 -a   7 a twice   8 a and b change places
*  9 store p,f,how           10 cut f: as a quotient that f would have    11 add p,f,q,g,how,sub: p += q, or -=
* 12 move p,f,q,g: number q into p    13 put p,f,d,neg: digits d, as many as f has
* These have a result (and the others, with 32 added, so that C can call them as well):
* 16 compare a,b  17 compare p,f,q,g  18 get d,p,f: the digits; is it below 0?   19 sign p,f
CC      equ     1
        include defs.asm
* a field's description: see cb.h
TYPE    equ     0
FLAGS   equ     1
SIZE    equ     2
DIGITS  equ     4
SCALE   equ     5
PIC     equ     6
COMP5   equ     7
PACK    equ     8
SIGNED  equ     1
SEPAR   equ     2
LEADING equ     4
BLANKZ  equ     16
ROUND   equ     1
CHECK   equ     2
KEEP    equ     4
AFTER   equ     8
* cb_ws
ERR     equ     0               the size error
TOP     equ     2               the stack's end, from STK
DA      equ     8               digits (some before them may be written)
DD      equ     96              others
TMP     equ     184             words
QB      equ     272
STK     equ     360
ES      equ     40              an entry
MAXN    equ     14              words that one keeps, of the 18 that there is room for

        org     SRET            to $B9 all is ours
WSP     rmb     2               cb_ws
PP      rmb     2               the field that is written
FF      rmb     2               and its description
QQ      rmb     2               the other one
GG      rmb     2
EA      rmb     2               entries: the first operand
EB      rmb     2               the second
DST     rmb     2
BST     rmb     2
SRC     rmb     2
SGN     rmb     1
SGA     rmb     1
HOW     rmb     1
OVER    rmb     1
ND      rmb     1               digits
FN      rmb     1               the field's
FI      rmb     1               those before the point
PT      rmb     1               the point's place in a text of digits
KK      rmb     1               how many digits of it are too much in front
RI      rmb     1               the place of the digit that is rounded
SL      rmb     1               how long it is
LEAD    rmb     1
TRAIL   rmb     1
CI      rmb     1
CF      rmb     1
BS      rmb     1
BIT     rmb     1
KNT     rmb     1
KNT2    rmb     1
LEN     rmb     1               of two that are under each other
LEFT1   rmb     1
NB      rmb     8               a binary number
CAR     rmb     2
AI      rmb     2
TX      rmb     2               a result: where
TN      rmb     1               words
TS      rmb     1               scale
TG      rmb     1               sign
EX      rmb     1
V1      rmb     2
QH      rmb     2
T3      rmb     2
UX      rmb     2
SG      rmb     1               editing: digits have begun
FC      rmb     1
SC      rmb     1
MK      rmb     2
ZERO    rmb     1
COMMA   rmb     1               2: DECIMAL-POINT IS COMMA

        org     0
        fdb     2               the frame, as c2n has it
        fcb     $F8             nat
        pshs    u
wsref   ldx     #0              (c3 puts cb_ws there)
        stx     <WSP
        ldb     4,x
        stb     <COMMA
        ldb     7,u
        andb    #31
        lslb
        leax    table,pcr
        abx
        ldd     ,x
        leax    table,pcr
        jsr     d,x
        puls    u
        lde     7,u
        cmpe    #16
        bhs     result
        jmp     <NVEC+6
result  jmp     <NVEC+9
table   fdb     load-table,plus-table,minus-table,rminus-table,times-table,over-table,neg-table,dup-table,swap-table
        fdb     store-table,cut-table,addf-table,move-table,putd-table,0,0
        fdb     cmp-table,cmpn-table,getd-table,sign-table

* ------------------------------------------------------------------ a field's digits
* X: the field, Y: its description, DST: where to. ND, SGN; up to three bytes before DST are written, too
get     clr     <SGN
        ldb     DIGITS,y
        stb     <ND
        ldu     <DST
        lda     TYPE,y
        cmpa    #5
        beq     gdisp
        cmpa    #PACK
        beq     gpack
        lbra    gbin
gdisp   lda     FLAGS,y
        bita    #SEPAR
        beq     gd3
        bita    #LEADING
        beq     gd1
        lda     ,x+
        bra     gd2
gd1     lda     b,x
gd2     cmpa    #'-
        bne     gd5
        lda     #$40
        bra     gd45
gd3     bita    #SIGNED
        beq     gd5
        bita    #LEADING
        beq     gd4
        clrb
        incb
gd4     decb
        lda     b,x
        anda    #$40
gd45    sta     <SGN
gd5     ldb     <ND
        lsrb
        bcc     gd6
        lda     ,x+
        anda    #15
        ora     #$30
        sta     ,u+
        tstb
        beq     gd9
gd6     tfr     b,e
gd7     ldd     ,x++
        andd    #$0F0F
        ord     #$3030
        std     ,u++
        dece
        bne     gd7
gd9     rts
gpack   lda     SIZE+1,y
        lsla
        deca
        cmpa    <ND
        bls     gp1
        lda     ,x+             half of the first byte is not used
        anda    #15
        ora     #$30
        sta     ,u+
        decb
gp1     lsrb
        beq     gp3
        tfr     b,e
gp2     ldb     ,x+
        tfr     b,a
        lsra
        lsra
        lsra
        lsra
        andb    #15
        ord     #$3030
        std     ,u++
        dece
        bne     gp2
gp3     ldb     ,x
        tfr     b,a
        lsra
        lsra
        lsra
        lsra
        ora     #$30
        sta     ,u+
        andb    #15
        cmpb    #13
        beq     gp4
        cmpb    #11
        bne     gd9
gp4     lda     #$40
        sta     <SGN
        rts
gbin    lde     #0
        ldf     SIZE+1,y
        stf     <BS
        lda     FLAGS,y
        ldy     #NB
        tfm     x+,y+
        bita    #SIGNED
        beq     gb2
        tst     <NB
        bpl     gb2
        ldb     #$40
        stb     <SGN
        lbsr    negate
gb2     ldb     <ND             from the last digits on
        leau    b,u
        addb    #3
        lsrb
        lsrb
        stb     <KNT
        ldx     #NB
        lda     <BS
        lsra
        sta     <KNT2
gb3     ldd     ,x              words that are 0 in front need no division
        bne     gb4
        lda     <KNT2
        deca
        beq     gb4
        sta     <KNT2
        leax    2,x
        bra     gb3
gb4     pshs    x
        ldb     <KNT2
        stb     <LEFT1
        clrd
gb5     ldw     ,x              Q / 10000, by way of half of it, as divq has a sign
        ifdef   M6809
        divq    #10000          (to9.py's has none)
        else
        lsrd
        rorw
        ror     <BIT
        divq    #10000
        rol     <BIT
        rold
        addr    w,w
        cmpd    #10000
        blo     gb6
        subd    #10000
        incw
        endc
gb6     stw     ,x++
        dec     <LEFT1
        bne     gb5
        bsr     dig4
        puls    x
        dec     <KNT
        bne     gb3
        rts

* D as four digits before U
dig4    divd    #100
        pshs    b
        leay    digs,pcr
        tfr     a,b
        clra
        lslb
        ldd     d,y
        std     ,--u
        puls    b
        clra
        lslb
        ldd     d,y
        std     ,--u
        rts
digs    equ     *
        fcc     "00010203040506070809"
        fcc     "10111213141516171819"
        fcc     "20212223242526272829"
        fcc     "30313233343536373839"
        fcc     "40414243444546474849"
        fcc     "50515253545556575859"
        fcc     "60616263646566676869"
        fcc     "70717273747576777879"
        fcc     "80818283848586878889"
        fcc     "90919293949596979899"

* the BS bytes at NB times -1
negate  ldb     <BS
        ldx     #NB
        abx
        lsrb
        tfr     b,e
        andcc   #$FE
ng1     ldd     #0
        sbcd    ,--x
        std     ,x
        dece
        bne     ng1
        rts

* the same to U, with LEAD zeros before it and TRAIL behind it
fget    stu     <BST
        ldb     <LEAD
        leau    b,u
        stu     <DST
        lbsr    get
        lda     #$30
        ldb     <LEAD
        beq     fg2
        ldx     <BST
fg1     sta     ,x+
        decb
        bne     fg1
fg2     lde     <TRAIL
        beq     fg4
        ldx     <DST
        ldb     <ND
        abx
fg3     sta     ,x+
        dece
        bne     fg3
fg4     rts

* ------------------------------------------------------------------ digits as words
* four digits at X: D
quad    lda     ,x+
        anda    #15
        ldb     #10
        mul
        addb    ,x+
        subb    #$30
        lda     #100
        mul
        tfr     d,w
        lda     ,x+
        anda    #15
        ldb     #10
        mul
        addb    ,x+
        subb    #$30
        clra
        addr    w,d
        rts
* B digits, 1 to 4
group   cmpb    #4
        beq     quad
        tfr     b,e
        clrb
gr1     lda     #10
        mul
        addb    ,x+
        adca    #0
        subd    #$30
        dece
        bne     gr1
        rts

* the entry on top: X
topent  ldx     <WSP
        ldd     TOP,x
        addd    #STK-ES
        leax    d,x
        rts
newent  ldx     <WSP
        ldd     TOP,x
        addd    #ES
        std     TOP,x
        addd    #STK-ES
        leax    d,x
        rts
drop    ldy     <WSP
        ldd     TOP,y
        subd    #ES
        std     TOP,y
        rts

load    ldx     8,u
        ldy     10,u
ld0     ldd     <WSP
        addd    #DA
        std     <DST
        pshs    y
        lbsr    get
        puls    y
        ldb     SCALE,y         zeros behind it, up to a whole word
        clra                    words behind the point
        tstb
        beq     ld2
        bmi     ld1
        pshs    b
        addb    #3
        andb    #$FC
        tfr     b,a
        lsra
        lsra
        subb    ,s+
        bra     ld2
ld1     negb
ld2     sta     <TS
        stb     <TRAIL
        addb    <ND
        stb     <KNT            all digits
        ldx     <DST
        ldb     <ND
        abx
        lda     #$30
        ldb     <TRAIL
        beq     ld4
ld3     sta     ,x+
        decb
        bne     ld3
ld4     lbsr    newent
        lda     <SGN
        clrb
        std     ,x
        lda     <TS
        sta     2,x
        stx     <EA
        ldb     <KNT
        addb    #3
        lsrb
        lsrb
        stb     <TN
        lslb
        leau    4,x
        leau    b,u
        ldx     <DST
        ldb     <KNT
        andb    #3
        bne     ld5
        ldb     #4
ld5     lda     <TN
        sta     <KNT
ld6     bsr     group1
        std     ,--u
        ldb     #4
        dec     <KNT
        bne     ld6
        ldx     <EA             words that are 0 in front go
        lda     <TN
        lsla
        leau    4,x
        leau    a,u
ld7     ldd     ,--u
        bne     ld8
        dec     <TN
        bne     ld7
        clr     ,x              0 has no sign
ld8     ldb     <TN
        stb     3,x
        rts
group1  lbra    group

* ------------------------------------------------------------------ results
* the TN words at TX, with scale TS and sign TG, become the entry on top
finish  ldx     <TX
        ldb     <TN
        beq     fi3
        clra
        lsld
        leau    d,x
fi1     ldd     ,--u            words that are 0 in front go
        bne     fi2
        dec     <TN
        bne     fi1
        bra     fi3
fi2     lda     <TS             and behind the point
        beq     fi4
        ldd     ,x
        beq     fi2b
        ldb     <TN             or if there are too many
        cmpb    #MAXN
        bls     fi4
fi2b    leax    2,x
        dec     <TN
        dec     <TS
        bra     fi2
fi3     clr     <TG
        clr     <TS
fi4     tfr     x,y
        lbsr    topent
        lda     <TG
        clrb
        std     ,x
        lda     <TS
        ldb     <TN
        std     2,x
        cmpb    #MAXN
        bhi     bad
        clra
        lsld
        beq     fi5
        tfr     d,w
        leax    4,x
        tfm     y+,x+
fi5     rts
bad     lda     #1
        sta     1,x
        rts

* the operands: EA, EB. The second is off then. Is one no number: carry, and so is the result
two     lbsr    topent
        stx     <EB
        leau    -ES,x
        stu     <EA
        lbsr    drop
        lda     1,x
        ora     1,u
        beq     tw1
        sta     1,u
        orcc    #1
        rts
tw1     andcc   #$FE
tw2     rts

neg     lbsr    topent
        lda     3,x
        beq     tw2
        lda     ,x
        eora    #$40
        sta     ,x
        rts
dup     lbsr    newent
        tfr     x,y
        leax    -ES,x
        ldw     #ES
        tfm     x+,y+
        rts
swap    lbsr    topent
        leay    -ES,x
        ldb     #ES/2
sw1     ldw     ,x
        ldu     ,y
        stw     ,y++
        stu     ,x++
        decb
        bne     sw1
        rts

* ------------------------------------------------------------------ + and -
minus   lbsr    neg
        bra     plus
rminus  bsr     two
        bcs     tw2
        lda     3,u
        beq     pl1
        lda     ,u
        eora    #$40
        sta     ,u
        bra     pl1
plus    bsr     two
        bcs     tw2
pl1     ldx     <EA
        ldy     <EB
        lda     ,x
        sta     <TG
        ldb     2,x             the common scale
        cmpb    2,y
        bhs     pl2
        ldb     2,y
pl2     stb     <TS
        subb    2,x             how far the first one is up from there
        stb     <LEAD
        addb    3,x
        stb     <TN
        ldb     <TS
        subb    2,y
        stb     <TRAIL
        addb    3,y
        cmpb    <TN
        bls     pl3
        stb     <TN
pl3     ldd     <WSP            TMP: the first one with zeros around it
        addd    #TMP
        std     <TX
        tfr     d,u
        ldb     <TN
        incb
        clra
        lsld
        tfr     d,w
        clr     ,-s
        tfm     s,u+
        leas    1,s
        ldu     <TX
        ldb     <LEAD
        lslb
        leau    b,u
        ldb     3,x
        clra
        lsld
        beq     pl4
        tfr     d,w
        leax    4,x
        tfm     x+,u+
pl4     ldx     <TX             and the other one to that
        ldb     <TRAIL
        lslb
        abx
        lda     <TN             (words above it)
        suba    <TRAIL
        suba    3,y
        sta     <KNT
        lde     3,y
        lda     ,y
        leay    4,y
        cmpa    <TG
        bne     mi0
        tste
        beq     plz
        andcc   #$FE
pl5     ldd     ,x
        adcd    ,y++
        subd    #10000
        bhs     pl6
        addd    #10000
        std     ,x++
        andcc   #$FE
        dece
        bne     pl5
        bra     plz
pl6     std     ,x++
        orcc    #1
        dece
        bne     pl5
pl7     ldd     ,x              one more
        incd
        cmpd    #10000
        blo     pl8
        clrd
        std     ,x++
        dec     <KNT
        bpl     pl7
        bra     plz
pl8     std     ,x
plz     inc     <TN
        lbra    finish
mi0     tste
        beq     plz
        andcc   #$FE
mi1     ldd     ,x
        sbcd    ,y++
        bcc     mi2
        addd    #10000          (and there is a carry)
mi2     std     ,x++
        dece
        bne     mi1
        bcc     plz
mi3     tst     <KNT            one less
        beq     mi6
        dec     <KNT
        ldd     ,x
        beq     mi4
        decd
        std     ,x
        bra     plz
mi4     ldd     #9999
        std     ,x++
        bra     mi3
mi6     lda     <TG             below 0: the other sign, 10000... - it
        eora    #$40
        sta     <TG
        ldx     <TX
        lde     <TN
        andcc   #$FE
mi7     ldd     #0
        sbcd    ,x
        bcc     mi8
        addd    #10000
mi8     std     ,x++
        dece
        bne     mi7
        bra     plz

* ------------------------------------------------------------------ *
times   lbsr    two
        bcs     tm9
        ldx     <EA
        ldy     <EB
        lda     ,x
        eora    ,y
        sta     <TG
        lda     2,x
        adda    2,y
        sta     <TS
        lda     3,x
        ldb     3,y
        bne     tm0
        tfr     b,a
tm0     tsta
        bne     tm1
        clr     <TN
        lbra    fi3
tm1     stb     <KNT2
        sta     <KNT
        addr    b,a
        sta     <TN
        ldd     <WSP
        addd    #TMP
        std     <TX
        tfr     d,u
        ldb     <TN
        clra
        lsld
        tfr     d,w
        clr     ,-s
        tfm     s,u+
        leas    1,s
        ldu     <TX
        leax    4,x
tm2     ldd     ,x++            each word of the first one
        beq     tm5
        std     <AI
        pshs    u,x
        ldx     <EB
        leax    4,x
        ldb     <KNT2
        stb     <BS
        clrd
        std     <CAR
tm3     ldd     ,x++
        muld    <AI
        addw    ,u
        adcd    #0
        addw    <CAR
        adcd    #0
        divq    #10000
        std     ,u++
        stw     <CAR
        dec     <BS
        bne     tm3
        stw     ,u
        puls    u,x
tm5     leau    2,u
        dec     <KNT
        bne     tm2
        lbra    finish
tm9     rts

* ------------------------------------------------------------------ /
over    lbsr    two
        bcs     tm9
        ldx     <EA
        ldy     <EB
        lda     ,x
        eora    ,y
        sta     <TG
        lda     3,y
        lbeq    bad
        lda     3,x
        beq     tm9
        ldb     3,y             zeros behind the first one: for some 20 digits, and a scale that is not below 0
        addb    #6
        subb    3,x
        bpl     ov1
        clrb
ov1     lda     2,y
        suba    2,x
        ble     ov2
        cmpr    b,a
        ble     ov2
        tfr     a,b
ov2     stb     <EX
        addb    2,x
        subb    2,y
        stb     <TS
        ldd     <WSP
        addd    #TMP
        tfr     d,u
        ldb     <EX
        clra
        lsld
        beq     ov3
        tfr     d,w
        clr     ,-s
        tfm     s,u+
        leas    1,s
ov3     ldb     3,x
        clra
        lsld
        tfr     d,w
        leax    4,x
        tfm     x+,u+
        clrd
        std     ,u++
        lda     <EX
        ldx     <EA
        adda    3,x
        sta     <TN             words of it, but for the 0 in front
        ldb     3,y
        cmpb    #1
        bne     long
        ldd     4,y             by one word
        std     <V1
        leau    -2,u
        ldd     <WSP
        addd    #TMP
        std     <TX
        lda     <TN
        sta     <KNT
        clrd
ov4     muld    #10000
        addw    ,--u
        adcd    #0
        divq    <V1
        stw     ,u
        dec     <KNT
        bne     ov4
        lbra    finish
* by more, as by hand: a guess from the first word of the divisor, of which the first is made 5000 or more, is right or up to 2 too much
long    stb     <KNT2
        lslb
        leax    4,y
        stx     <QQ
        abx
        stx     <GG             its end
        ldd     #10000
        ldw     ,--x
        incw
        stw     <V1
        tfr     d,w
        clrd
        divq    <V1
        stw     <AI
        cmpw    #1
        beq     lo1
        ldx     <QQ
        lda     <KNT2
        bsr     mulx
        ldx     <WSP
        leax    TMP,x
        lda     <TN
        inca
        bsr     mulx
lo1     ldx     <GG
        ldd     ,--x
        std     <V1
        ldb     <TN             how many words the quotient has
        subb    <KNT2
        incb
        stb     <TN
        stb     <KNT
        ldx     <WSP
        leau    TMP,x
        leax    QB,x
        stx     <TX
        clra
        lsld
        leax    d,x
        stx     <T3             its words from the end on
        leau    d,u
        stu     <UX             the dividend's place under the divisor's first word, and 1
lo2     ldu     <UX
        leau    -2,u
        stu     <UX
        ldb     <KNT2
        clra
        lsld
        leax    d,u             its first word
        ldd     ,x
        muld    #10000
        addw    -2,x
        adcd    #0
        divq    <V1
        cmpw    #9999
        bls     lo3
        ldw     #9999
lo3     stw     <QH
        tstw
        beq     lo7
        ldy     <QQ
        ldb     <KNT2
        stb     <BS
        clrd
        std     <CAR
lo4     ldd     ,y++
        muld    <QH
        addw    <CAR
        adcd    #0
        divq    #10000
        std     <CAR
        ldd     ,u
        subd    <CAR
        bcc     lo5
        addd    #10000
        incw
lo5     std     ,u++
        stw     <CAR
        dec     <BS
        bne     lo4
        ldd     ,u
        subd    <CAR
        bpl     lo7
        std     ,u
lo6     ldw     <QH             too much
        decw
        stw     <QH
        ldu     <UX
        ldy     <QQ
        lde     <KNT2
        andcc   #$FE
lo8     ldd     ,u
        adcd    ,y++
        subd    #10000
        bhs     lo9
        addd    #10000
        std     ,u++
        andcc   #$FE
        dece
        bne     lo8
        bra     lo6
lo9     std     ,u++
        orcc    #1
        dece
        bne     lo8
        ldd     ,u
        incd
        std     ,u
        bmi     lo6
lo7     ldx     <T3
        ldd     <QH
        std     ,--x
        stx     <T3
        dec     <KNT
        bne     lo2
        lbra    finish
* A words at X times AI
mulx    sta     <BS
        clrd
        std     <CAR
mu1     ldd     ,x
        muld    <AI
        addw    <CAR
        adcd    #0
        divq    #10000
        std     ,x++
        stw     <CAR
        dec     <BS
        bne     mu1
        rts

* ------------------------------------------------------------------ a number into a field
* the SL digits at SRC, of which KK (or, if that is below 0, none and as many zeros) are before the field's first one: FN digits at DA.
* OVER: one of those that are lost in front was not 0
align   clr     <OVER
        ldx     <SRC
        ldd     <WSP
        addd    #DA
        std     <DST
        tfr     d,u
        lda     <FN             still to be written
        ldb     <KK
        ble     al3
        cmpb    <SL
        bls     al1
        ldb     <SL
al1     lde     <SL             still there
        subr    b,e
        tstb
        beq     al5
        pshs    a
al2     lda     ,x+
        cmpa    #$30
        beq     al2b
        sta     <OVER
al2b    decb
        bne     al2
        puls    a
        bra     al5
al3     lde     <SL
        negb
        beq     al5
        cmpr    a,b
        bls     al4
        tfr     a,b
al4     subr    b,a
        ldf     #$30
al4b    stf     ,u+
        decb
        bne     al4b
al5     cmpr    a,e             the shorter one of both
        bls     al6
        tfr     a,e
al6     subr    e,a
        tste
        beq     al8
al7     ldb     ,x+
        stb     ,u+
        dece
        bne     al7
al8     tsta
        beq     al9
        ldb     #$30
al8b    stb     ,u+
        deca
        bne     al8b
al9     rts

store   ldd     8,u
        std     <PP
        ldd     10,u
        std     <FF
        ldb     13,u
        stb     <HOW
stor    lbsr    topent
        stx     <EA
        lda     <HOW
        bita    #KEEP
        bne     st1
        lbsr    drop
st1     lda     <HOW
        bita    #AFTER
        beq     st1b
        ldy     <WSP
        ldd     ERR,y
        bne     al9
st1b    tst     1,x
        lbne    serr
        ldb     3,x             the point's place among its digits
        subb    2,x
        lslb
        lslb
        stb     <PT
        lda     ,x
        tst     3,x
        bne     st1a
        clra
st1a    sta     <SGN
        ldy     <FF
        ldb     DIGITS,y
        stb     <FN
        subb    SCALE,y
        stb     <FI
        lda     TYPE,y
        cmpa    #COMP5
        bne     st2
        ldb     <PT             (its bytes say how much it can have)
        bpl     st1c
        clrb
st1c    stb     <FI
        addb    SCALE,y
        bgt     st1d
        negb                    PIC 9PP
        incb
        addb    <FI
        stb     <FI
        ldb     #1
st1d    stb     <FN
st2     ldb     <PT             how many digits of it are wanted, with one for ROUNDED
        subb    <FI
        stb     <KK
        addb    <FN
        stb     <RI
        clr     <SL
        incb
        ble     st5
        addb    #3
        lsrb
        lsrb
        cmpb    3,x
        bls     st3
        ldb     3,x
st3     tstb
        beq     st5
        stb     <KNT
        lda     3,x
        lsla
        leax    4,x
        leax    a,x             (its first word is the last one)
        lslb
        lslb
        stb     <SL
        ldd     <WSP
        addd    #DD
        std     <SRC
        tfr     d,u
        leay    digs,pcr
st4     ldd     ,--x
        divd    #100
        tfr     a,e
        clra
        lslb
        ldd     d,y
        std     ,u++
        tfr     e,b
        clra
        lslb
        ldd     d,y
        std     ,u++
        dec     <KNT
        bne     st4
st5     lbsr    align
        lda     <HOW
        bita    #ROUND
        beq     st7
        ldb     <RI
        blt     st7
        cmpb    <SL
        bge     st7
        ldx     <SRC
        lda     b,x
        cmpa    #'5
        blo     st7
        ldb     <FN
        ldu     <DST
        leau    b,u
st6     lda     ,-u
        cmpa    #'9
        blo     st6b
        lda     #$30
        sta     ,u
        decb
        bne     st6
        inc     <OVER
        bra     st7
st6b    inca
        sta     ,u
st7     tst     <OVER
        beq     put
        lda     <HOW
        bita    #CHECK
        beq     put
serr    ldx     <WSP
        ldd     #1
        std     ERR,x
        rts

putd    ldd     8,u
        std     <PP
        ldy     10,u
        sty     <FF
        ldx     12,u
        ldb     DIGITS,y
        stb     <FN
        clra
        sta     <HOW
        tfr     d,w
        lda     15,u
        beq     pd1
        lda     #$40
pd1     sta     <SGN
        ldd     <WSP
        addd    #DA
        std     <DST
        tfr     d,u
        tfm     x+,u+

* the FN digits at DST, with SGN, into field PP, FF
put     ldy     <FF
        lda     TYPE,y
        cmpa    #5
        lblo    edit
        ldx     <PP
        ldu     <DST
        ldb     FLAGS,y
        bitb    #SIGNED
        bne     pu1
        clr     <SGN
pu1     cmpa    #5
        bne     pu6
        clra
        ldb     <FN
        tfr     d,w
        ldb     FLAGS,y
        bitb    #SEPAR
        bne     pu3
        exg     x,u
        tfm     x+,u+
        lda     <SGN
        beq     pu9
        ldx     <PP
        bitb    #LEADING
        bne     pu2
        ldb     <FN
        abx
        leax    -1,x
pu2     ora     ,x
        sta     ,x
pu9     rts
pu3     lda     #'+
        tst     <SGN
        beq     pu4
        lda     #'-
pu4     bitb    #LEADING
        beq     pu5
        sta     ,x+
        exg     x,u
        tfm     x+,u+
        rts
pu5     exg     x,u
        tfm     x+,u+
        sta     ,u
        rts
pu6     cmpa    #PACK
        bne     pbin
        lda     SIZE+1,y
        lsla
        deca
        ldb     <FN
        cmpr    b,a
        bls     pp1
        lda     ,u+
        anda    #15
        sta     ,x+
        decb
pp1     lsrb
        beq     pp3
        tfr     b,e
pp2     ldd     ,u++
        lsla
        lsla
        lsla
        lsla
        andb    #15
        orr     b,a
        sta     ,x+
        dece
        bne     pp2
pp3     lda     ,u
        lsla
        lsla
        lsla
        lsla
        ldb     #13
        tst     <SGN
        bne     pp4
        decb
        tim     #SIGNED;FLAGS,y
        bne     pp4
        ldb     #15
pp4     orr     b,a
        sta     ,x
        rts

* a binary one
pbin    ldb     SIZE+1,y
        stb     <BS
        cmpb    #2
        bne     pb2
        ldb     <FN
        cmpb    #4
        bhi     pb2
        tfr     u,x
        lbsr    group
        tst     <SGN
        beq     pb1
        negd
pb1     std     [PP]
        rts
pb2     clr     <OVER
        clrd
        std     <NB
        std     <NB+2
        std     <NB+4
        std     <NB+6
        tfr     u,x
        ldb     <FN
        addb    #3
        lsrb
        lsrb
        stb     <KNT
        ldb     <FN
        andb    #3
        bne     pb3
        ldb     #4
pb3     lbsr    group           NB times 10000, and it
        std     <CAR
        ldy     #NB
        ldb     <BS
        leay    b,y
        lsrb
        stb     <LEFT1
pb4     ldd     ,--y
        muld    #10000
        tst     ,y
        bpl     pb5
        addd    #10000          (muld has signs)
pb5     addw    <CAR
        adcd    #0
        stw     ,y
        std     <CAR
        dec     <LEFT1
        bne     pb4
        ldd     <CAR
        beq     pb6
        inc     <OVER
pb6     ldb     #4
        dec     <KNT
        bne     pb3
        ldy     <FF
        lda     FLAGS,y
        bita    #SIGNED
        beq     pb7
        tst     <NB
        bpl     pb7
        tst     <SGN
        beq     pb6b
        ldx     #NB             the lowest number has a place: -32768
        ldb     <BS
        lda     ,x+
        suba    #$80
        decb
pb6a    ora     ,x+
        decb
        bne     pb6a
        tsta
        beq     pb7
pb6b    inc     <OVER
pb7     tst     <OVER
        beq     pb8
        lda     <HOW
        bita    #CHECK
        lbne    serr
pb8     tst     <SGN
        beq     pb9
        lbsr    negate
pb9     ldx     #NB
        ldu     <PP
        clra
        ldb     <BS
        tfr     d,w
        tfm     x+,u+
        rts

* the number on top without what f has no place for behind the point, nor for its sign
cut     lbsr    topent
        ldy     8,u
        tst     1,x
        bne     cu9
        lda     FLAGS,y
        bita    #SIGNED
        bne     cu0
        clr     ,x
cu0     equ     *
        ldb     SCALE,y
        bpl     cu1
        clrb
cu1     tfr     b,a
        adda    #3
        lsra
        lsra
        sta     <TS             the words that stay
        lsla
        lsla
        subr    b,a             and how many digits of the last one go
        sta     <EX
        lda     2,x
        suba    <TS
        blo     cu5             it has not so many
        beq     cu2
        cmpa    3,x
        blo     cu1b
        clr     3,x
        bra     cu5
cu1b    ldb     3,x
        subr    a,b
        stb     3,x
        ldb     <TS
        stb     2,x
        leau    4,x
        tfr     u,y
        lsla
        leay    a,y
        ldb     3,x
        clra
        lsld
        tfr     d,w
        tfm     y+,u+
cu2     lda     <EX
        beq     cu5
        tst     3,x
        beq     cu5
        leay    tens,pcr
        lsla
        leay    a,y
        ldw     4,x
        clrd
        divq    ,y
        ldw     4,x
        subr    d,w
        stw     4,x
        lda     3,x             (it can be 0 now)
        cmpa    #1
        bne     cu5
        tstw
        bne     cu5
        clr     3,x
cu5
cu9     rts
tens    fdb     1,10,100,1000

* ------------------------------------------------------------------ digit by digit
* p += q. Their digits are put under each other, with one place more in front
addf    ldd     8,u
        std     <PP
        ldx     10,u
        stx     <FF
        ldd     12,u
        std     <QQ
        ldy     14,u
        sty     <GG
        lda     17,u
        sta     <HOW
        lda     TYPE,x
        cmpa    #COMP5
        beq     slow
        lda     SCALE,x
        suba    SCALE,y
        blt     slow
        sta     <CF
        ldb     DIGITS,y
        subb    SCALE,y
        stb     <CI
        ldb     DIGITS,x
        stb     <FN
        subb    SCALE,x
        cmpb    <CI
        ble     af1
        stb     <CI
af1     negb
        addb    <CI
        incb
        stb     <LEAD
        clr     <TRAIL
        lda     19,u            1: -
        beq     af2
        lda     #$40
af2     sta     <SGA
        ldu     <WSP
        leau    DA,u
        ldx     <PP
        ldy     <FF
        lbsr    fget
        lda     <LEAD
        sta     <EX
        adda    <FN
        sta     <LEN
        lda     <SGN
        sta     <TG
        ldy     <GG
        ldb     <CI
        subb    DIGITS,y
        addb    SCALE,y
        incb
        stb     <LEAD
        lda     <CF
        sta     <TRAIL
        ldu     <WSP
        leau    DD,u
        ldx     <QQ
        lbsr    fget
        ldx     <WSP
        leay    DA,x
        leax    DD,x
        ldb     <LEN
        leay    b,y
        abx
        lda     <SGN
        eora    <SGA
        cmpa    <TG
        bne     af5
        andcc   #$FE
af3     lda     ,-x
        eora    #$50            (so the nibbles above make 9: a carry goes on)
        adca    ,-y
        daa
        anda    #15
        ora     #$30
        sta     ,y
        decb
        bne     af3
        bra     af9
slow    ldx     <PP
        ldy     <FF
        lbsr    ld0
        ldx     <QQ
        ldy     <GG
        lbsr    ld0
        ldu     2,s             (the frame)
        lda     19,u
        beq     sl1
        lbsr    minus
        bra     sl2
sl1     lbsr    plus
sl2     lbra    stor
af5     andcc   #$FE
af6     lda     ,-y
        sbca    ,-x
        bcc     af7
        adda    #10
af7     ora     #$30
        sta     ,y
        decb
        bne     af6
        bcc     af8
        com     <TG             below 0: the other sign, and 0 - it
        ldb     <LEN
        leay    b,y
        andcc   #$FE
af7b    lda     #0
        sbca    ,-y
        adda    #$30
        bcs     af7c
        adda    #10
        orcc    #1
        bra     af7d
af7c    andcc   #$FE
af7d    ora     #$30
        sta     ,y
        decb
        bne     af7b
af8     lda     <TG
        anda    #$40
        sta     <TG
        beq     af9
        ldb     <LEN            0 has no sign
        lda     #$30
af8b    cmpa    ,y+
        bne     af9
        decb
        bne     af8b
        clr     <TG
af9     lda     <TG
        sta     <SGN
        ldx     <WSP
        leax    DA,x
        ldb     <EX
        lda     #$30
af10    cmpa    ,x+             were there more digits than p has?
        bne     af11
        decb
        bne     af10
        bra     af12
af11    abx
        leax    -1,x
        lda     <HOW
        bita    #CHECK
        lbne    serr
af12    stx     <DST
        lbra    put

move    ldd     8,u
        std     <PP
        ldd     10,u
        std     <FF
        ldx     12,u
        ldy     14,u
        clr     <HOW
        ldd     <FF
        tfr     d,w
        lda     TYPE,w
        cmpa    #COMP5
        bne     mo1
        lbsr    ld0
        lbra    stor
mo1     sty     <GG
        ldd     <WSP
        addd    #DD
        std     <DST
        std     <SRC
        lbsr    get
        ldy     <GG
        ldb     <ND
        stb     <SL
        subb    SCALE,y
        ldy     <FF
        lda     DIGITS,y
        sta     <FN
        suba    SCALE,y
        subr    a,b
        stb     <KK
        tst     <SGN
        beq     mo3
        ldx     <SRC            0 has no sign
        ldb     <SL
        lda     #$30
mo2     cmpa    ,x+
        bne     mo3
        decb
        bne     mo2
        clr     <SGN
mo3     lbsr    align
        lbra    put

* ------------------------------------------------------------------ with a result
cmp     lbsr    minus
        lbsr    topent
        lbsr    drop
        tst     3,x
        beq     zero
        tst     ,x
        bne     less
more    ldd     #1
        rts
less    ldd     #-1
        rts
zero    clrd
        rts

getd    ldx     10,u
        ldy     12,u
        ldd     8,u             (not there at once: a binary one is written with up to three more before it)
        std     <BST
        ldd     <WSP
        addd    #DA
        std     <DST
        lbsr    get
        ldx     <DST
        ldu     <BST
        clra
        ldb     <ND
        tfr     d,w
        tfm     x+,u+
        clra
        ldb     <SGN
        beq     gt1
        ldb     #1
gt1     rts

sign    ldx     8,u
        ldy     10,u
        ldd     <WSP
        addd    #DA
        std     <DST
        lbsr    get
        ldx     <DST
        ldb     <ND
        lda     #$30
sg1     cmpa    ,x+
        bne     sg2
        decb
        bne     sg1
        bra     zero
sg2     tst     <SGN
        bne     less
        bra     more

* p and q: digits under each other, too
cmpn    ldx     8,u
        stx     <PP
        ldy     10,u
        sty     <FF
        ldd     12,u
        std     <QQ
        ldx     14,u
        stx     <GG
        lda     DIGITS,y        before the point
        suba    SCALE,y
        ldb     DIGITS,x
        subb    SCALE,x
        cmpr    b,a
        bge     cn1
        tfr     b,a
cn1     sta     <CI
        lda     SCALE,y         and behind it
        cmpa    SCALE,x
        bge     cn2
        lda     SCALE,x
cn2     sta     <CF
        adda    <CI
        sta     <LEN
        ldu     <WSP
        leau    DA,u
        ldx     <PP
        bsr     cnget
        lda     <SGN
        sta     <SGA
        ldu     <WSP
        leau    DD,u
        ldx     <QQ
        ldy     <GG
        bsr     cnget
        ldx     <WSP
        leay    DD,x
        leax    DA,x
        ldb     <LEN
cn3     lda     ,x+
        cmpa    ,y+
        bne     cn5
        decb
        bne     cn3
        lda     <SGA            the same digits
        cmpa    <SGN
        beq     zero
        ldb     <LEN
        lda     #$30
cn4     cmpa    ,-x
        bne     cn6
        decb
        bne     cn4
        bra     zero
cn5     bhi     cn7
        lda     <SGA            p's digits are less
        cmpa    <SGN
        bne     cn6
        tsta
        beq     less
        bra     more
cn7     lda     <SGA
        cmpa    <SGN
        bne     cn6
        tsta
        lbeq    more
        lbra    less
cn6     tst     <SGA
        lbeq    more
        lbra    less
cnget   lda     <CI
        suba    DIGITS,y
        adda    SCALE,y
        sta     <LEAD
        lda     <CF
        suba    SCALE,y
        sta     <TRAIL
        lbra    fget

* ------------------------------------------------------------------ editing
* The picture as cob1 has written it (../src/gen.c): 1: every place can be suppressed, + 2: by *; the character that floats, or 0; then for each place
*  1 a digit  2 one that can be suppressed  3 one that something floats over  4 c: an insertion among those  5 the point  6 the point, floating
*  7 c: an insertion where something floats  8 c: one that is always there  9 where the floating begins  10 where it ends  11 +  12 -  13 c d: CR or DB
edit    ldu     <PP
        ldx     <DST
        ldb     <FN             is it 0?
        lda     #$30
ed1     cmpa    ,x+
        bne     ed2
        decb
        bne     ed1
        clr     <SGN
        lda     FLAGS,y
        bita    #BLANKZ
        bne     blank
        ldx     PIC,y
        lda     ,x
        bita    #1
        beq     ed2
        bita    #2
        bne     stars
blank   ldw     SIZE,y
        lda     #$20
        pshs    a
        tfm     s,u+
        leas    1,s
        rts
stars   leax    2,x
sr1     ldb     ,x+
        beq     sr9
        lda     #'*
        cmpb    #13
        bne     sr2
        leax    1,x
        sta     ,u+
sr2     cmpb    #4
        beq     sr3
        cmpb    #8
        bne     sr4
sr3     leax    1,x
sr4     cmpb    #13
        bne     sr5
        leax    1,x
sr5     cmpb    #5
        bne     sr6
        lda     #'.
        suba    <COMMA
sr6     sta     ,u+
        bra     sr1
sr9     rts
ed2     ldy     PIC,y
        lda     ,y+             what is where digits are suppressed
        ldb     #$20
        bita    #2
        beq     ed3
        ldb     #'*
ed3     stb     <FC
        lda     ,y+             and before the first digit
        tsta
        beq     ed3b
        cmpa    #'+
        beq     ed3b
        cmpa    #'-
        bne     ed5             the currency sign, whichever it is
ed3b    tst     <SGN
        beq     ed4
        lda     #'-
        bra     ed5
ed4     cmpa    #'+
        beq     ed5
        lda     #$20
ed5     sta     <SC
        clr     <SG
        ldx     <DST
ed6     ldb     ,y+             ---- each place
        beq     sr9
        decb
        beq     e1
        decb
        beq     e2
        decb
        beq     e3
        decb
        beq     e4
        decb
        beq     e5
        decb
        beq     e6
        decb
        beq     e7
        decb
        beq     e8
        decb
        beq     e9
        decb
        beq     e10
        decb
        beq     e11
        decb
        beq     e12
        ldd     ,y++            CR, DB
        tst     <SGN
        bne     e13
        ldd     #$2020
e13     std     ,u++
        bra     ed6
e1      lda     ,x+
e1b     inc     <SG
        sta     ,u+
        bra     ed6
e2      lda     ,x+
        tst     <SG
        bne     e2b
        cmpa    #$30
        bne     e1b
        lda     <FC
e2b     sta     ,u+
        bra     ed6
e3      lda     ,x+
        tst     <SG
        bne     e2b
        cmpa    #$30
        beq     e9
        bsr     mark
        bra     e2b
e4      lda     ,y+
        tst     <SG
        bne     e2b
        lda     <FC
        bra     e2b
e5      lda     #'.
        suba    <COMMA
        bra     e1b
e6      lda     #'.
        suba    <COMMA
        tst     <SG
        bne     e2b
        bsr     mark
        bra     e2b
e7      lda     ,y+
        tst     <SG
        bne     e2b
e9      stu     <MK
        lda     #$20
        bra     e2b
e8      lda     ,y+
        bra     e2b
e10     tst     <SG
        bne     ed6
        bsr     mark
        bra     ed6
e11     lda     #'+
        bra     e12b
e12     lda     #$20
e12b    tst     <SGN
        beq     e2b
        lda     #'-
        bra     e2b
mark    inc     <SG
        ldb     <SC
        stb     [MK]
        rts

        fdb     wsref+1         9: run (to9.py's routines go before it). Where c3 puts addresses, and how many
        fdb     1

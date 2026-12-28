* What programs with strings, INPUT, DATA or arrays of a size not known use beyond the
* engine: native code that pasm.py puts in a page of the program's, like funcs.asm.
BASIC   equ     1
        include defs.asm
        include bdefs.asm
SBIAS   equ     $207F           as in single.asm
OUTS    equ     WORK+100        as in fops.asm
        org     0
        include links.asm
* the routines, as in pcode.txt after %rr strs
        include strs.inc
        ifdef   M6809
        fdb     0               (there it is in funcs.asm's page)
        else
        fdb     errline         brun knows its place in the table, RLINE, and these are behind it
        endc
        fdb     pend
        fdb     pstop
        fdb     r_graf
        fdb     r_music
        fdb     aget            (for far.asm)
        fdb     agive

bad     ldb     #5
        lbra    rterr
* the operand is popped, and the string last made is the result
sret2   ldx     ,s
        lbsr    spop
        leas    2,s
sret    lbsr    sresult
        lbra    rtres
r_len   ldx     ,s
        ldd     2,x
        bra     onestr
r_asc   ldx     ,s
        ldd     2,x
        beq     bad
        ldb     [,x]
        clra
onestr  std     ,--s
        ldx     2,s
        lbsr    spop
        puls    d
        leas    2,s
        lbra    rtres
r_chr   ldd     ,s
        tsta
        bne     bad
        ldd     #1
        lbsr    snew
        ldb     1,s
        stb     ,x
        leas    2,s
        bra     sret
* left(s, n), right(s, n), mid(s, from, n), mid2(s, from)
r_left  puls    d
        tsta
        bmi     bad
        ldx     ,s
        cmpd    2,x
        bls     lf1
        ldd     2,x
lf1     clrw
* D characters of s, from W on
part    pshsw
        lbsr    snew
        ldd     ,s
        ldw     <SLEN
        ldy     [2,s]
        leay    d,y
        tfm     y+,x+
        leas    2,s
        bra     sret2
r_right puls    d
        tsta
        bmi     bad
        ldx     ,s
        ldw     2,x
        subr    d,w
        bcc     part
        ldd     2,x
        clrw
        bra     part
r_mid2  ldd     #32767
        pshs    d
r_mid   puls    d
        tsta
        lbmi    bad
        pulsw
        tstw
        ble     bad1
        decw                    W before it
        ldx     ,s
        ldx     2,x
        cmpr    w,x
        bls     md0
        subr    w,x             X there are from it on
        cmpr    x,d
        bls     part
        tfr     x,d
        bra     part
md0     clrd
        clrw
        bra     part
bad1    lbra    bad
* instr(from, s, t): 0 if t is not there
r_instr ldx     ,s
        ldy     2,s
        ldd     4,s
        ble     bad1
        cmpd    2,y
        bhi     is0
        decd
        std     <T1             before the place
        ldd     2,y
        subd    2,x
        blo     is0
        std     <T2             the last such
        ldd     <T1
is1     cmpd    <T2
        bhi     is0
        ldx     ,s
        ldw     2,x
        beq     is3
        ldx     ,x
        ldy     [2,s]
        leay    d,y
is2     lda     ,x+
        cmpa    ,y+
        bne     is4
        decw
        bne     is2
is3     ldd     <T1
        incd
        bra     is5
is4     ldd     <T1
        incd
        std     <T1
        bra     is1
is0     clrd
is5     std     4,s
        puls    x
        lbsr    spop
        puls    x
        lbsr    spop
        puls    d
        lbra    rtres
* space(n), strng(n, code), strna(n, s)
r_space ldd     #32
        bra     sg1
r_strna ldx     ,s
        ldd     2,x
        beq     bad1
        ldb     [,x]
        clra
        std     ,--s
        ldx     2,s
        lbsr    spop
        puls    d
        leas    2,s
        bra     sg1
r_strng puls    d
        tsta
        bne     bad1
sg1     stb     <NEG
        ldd     ,s
        lbmi    bad1
        lbsr    snew
        ldw     <SLEN
        leas    2,s
        ldy     #NEG
        tfm     y,x+
        lbra    sret
* a copy of s: its characters are at X, W of them; none: gone back
copy    puls    y
        sty     <T1
        ldx     ,s
        ldd     2,x
        lbsr    snew
        pshs    x
        ldy     [2,s]
        ldw     <SLEN
        tfm     y+,x+
        puls    x
        ldw     <SLEN
        lbeq    sret2
        jmp     [T1]
r_ucase bsr     copy
uc1     lda     ,x
        cmpa    #'a
        blo     uc2
        cmpa    #'z
        bhi     uc2
        suba    #32
uc2     sta     ,x+
        decw
        bne     uc1
        lbra    sret2
r_lcase bsr     copy
lc1     lda     ,x
        cmpa    #'A
        blo     lc2
        cmpa    #'Z
        bhi     lc2
        adda    #32
lc2     sta     ,x+
        decw
        bne     lc1
        lbra    sret2
r_ltrim ldx     ,s
        ldw     2,x
        ldy     ,x
        clrd
lt1     tstw
        beq     lt2
        ldb     ,y+
        cmpb    #32
        bne     lt2
        decw
        bra     lt1
lt2     tfr     w,d             what is left
        ldw     2,x
        subr    d,w
        lbra    part
r_rtrim ldx     ,s
        ldd     2,x
        ldy     ,x
        leay    d,y
        tfr     d,w
rt1     tstw
        beq     rt2
        lda     ,-y
        cmpa    #32
        bne     rt2
        decw
        bra     rt1
rt2     tfr     w,d
        clrw
        lbra    part
* str of an INTEGER, of a SINGLE: as PRINT has it, less the blank at its end
r_stri  puls    d
        lbsr    fmti
        bra     st1
r_strf  lbsr    fmtf
st1     pshs    x
        ldd     <WLEN
        decd
        bra     st2
* the D characters at the address on the stack are the result
st2     lbsr    snew
        puls    y
        ldw     <SLEN
        tfm     y+,x+
        lbra    sret
r_hex   lda     #4
        ldb     #15
        bra     hx0
r_oct   lda     #3
        ldb     #7
hx0     sta     <SCNT
        stb     <T0
        ldy     #OUTS+20
        puls    d
hx1     pshs    b
        andb    <T0
        addb    #'0
        cmpb    #'9
        bls     hx2
        addb    #7
hx2     stb     ,-y
        puls    b
        lde     <SCNT
hx3     lsrd
        dece
        bne     hx3
        tstd
        bne     hx1
        ldd     #OUTS+20
        subr    y,d
        pshs    y
        bra     st2

* ----------------------------------------------------- numbers from text
* the W characters at X are a number: it is pushed. Blanks do not count. Carry if there
* is more than the number, or none; W: what is left
number  puls    d
        std     <KRET
        stw     <CY
        clrd
        clrw
        stq     <XM             the digits, 64 bits
        stq     <XM+4
        std     <EXPN           the point's place, and the exponent
        std     <INV            INV: after the point; ADD4: digits seen
        sta     <NEG
        sta     <STICKY
        lbsr    nchar
        beq     nu4
        cmpa    #'+
        beq     nu1
        cmpa    #'-
        bne     nu2
        sta     <NEG
nu1     lbsr    nchar
        beq     nu4
nu2     tst     <ADD4
        bne     nu3
        cmpa    #'&
        lbeq    nubase
nu3     cmpa    #'.
        bne     nu5
        tst     <INV
        lbne    nuend
        inc     <INV
        bra     nu1
nu4     lbra    nudone
nu5     cmpa    #'0
        lblo    nuend
        cmpa    #'9
        lbhi    nuexp
        suba    #'0
        sta     <SCNT
        lda     #1
        sta     <ADD4
        ldd     <XM
        ord     <XM+2
        bne     nu8
        ldq     <XM+4
        cmpd    #$1999          32 bits: room for 10 times it?
        bhs     nu8
        addr    w,w             * 10
        rold
        pshsw
        pshs    d
        addr    w,w
        rold
        addr    w,w
        rold
        addw    2,s
        adcd    ,s
        leas    4,s
        pshs    d
        clra
        ldb     <SCNT
        addr    d,w
        puls    d
        adcd    #0
        stq     <XM+4
nu6     tst     <INV
        beq     nu1
        ldd     <EXPN
        decd
nu6a    std     <EXPN
        bra     nu1
nu8     ldd     <XM
        cmpd    #$1999
        bhs     nu7
        clra
        ldb     <SCNT
        bsr     m10
        bra     nu6
nu7     lda     <SCNT           no room: only its place counts
        ora     <STICKY
        sta     <STICKY
        tst     <INV
        lbne    nu1
        ldd     <EXPN
        incd
        bra     nu6a
* XM * 10 + D; D is what comes out at the top. X stays
m10     std     <T0
        pshs    x
        ldx     #XM+8
mt1     ldd     ,--x
        muld    #10
        tst     ,x              it takes it as signed
        bpl     mt2
        addd    #10
mt2     addw    <T0
        adcd    #0
        stw     ,x
        std     <T0
        cmpx    #XM
        bne     mt1
        puls    x,pc
* the next character that is no blank, a capital, in A; Z if there is none. nraw: a
* blank too
nchar   bsr     nraw
        beq     nc9
        cmpa    #32
        beq     nchar
        cmpa    #9
        beq     nchar
        cmpa    #10
        beq     nchar
        rts
nraw    ldw     <CY
        beq     nc9
        decw
        stw     <CY
        lda     ,x+
        cmpa    #'a
        blo     nc1
        cmpa    #'z
        bhi     nc1
        suba    #32
nc1     tsta
        bne     nc9
        lda     #1              (no number has a 0)
nc9     rts
nuexp   cmpa    #'E
        beq     ne1
        cmpa    #'D
        bne     nuend
ne1     tst     <ADD4
        beq     nuend
        clrd
        std     <T0
        std     <T1             its sign; are there digits
        bsr     nchar
        beq     ne5
        cmpa    #'+
        beq     ne2
        cmpa    #'-
        bne     ne3
        sta     <T1
ne2     bsr     nchar
        beq     ne5
ne3     suba    #'0
        blo     ne6
        cmpa    #9
        bhi     ne6
        pshs    a
        ldd     <T0
        cmpd    #1000
        bhs     ne4
        muld    #10
        tfr     w,d
ne4     addb    ,s+
        adca    #0
        std     <T0
        lda     #1
        sta     <T1+1
        bra     ne2
ne6     ldd     <CY             it is not the number's
        incd
        std     <CY
ne5     tst     <T1+1
        bne     ne5a
        clrd                    an E and no digits: QBasic makes it all 0
        clrw
        stq     <XM
        stq     <XM+4
ne5a    ldd     <T0
        tst     <T1
        beq     ne7
        negd
ne7     addd    <EXPN
        std     <EXPN
        bra     nudone
nuend   lda     -1,x            a type's mark may end it
        cmpa    #'!
        beq     nudone
        cmpa    #'#
        beq     nudone
        cmpa    #'%
        beq     nudone
        cmpa    #'&
        beq     nudone
        ldd     <CY
        incd
        std     <CY
nudone  tst     <ADD4
        bne     nd1
        ldd     #$FFFF          no digits
        std     <CY
nd1     ldd     #SBIAS+63
        std     <SEXP
        ldd     <XM
        ord     <XM+2
        ord     <XM+4
        ord     <XM+6
        bne     nd2
        std     <SEXP
        std     <EXPN
nd2     ldd     <EXPN           far enough to be 0, or too large
        cmpd    #99
        ble     nd3
        ldd     #99
nd3     cmpd    #-99
        bge     nd4
        ldd     #-99
nd4     std     <EXPN
nd5     ldd     <SEXP           its top bit is to be set
        lbeq    nd12
nd5a    ldd     <XM
        bmi     nd6
        ldd     <SEXP
        decd
        std     <SEXP
        ldd     <XM+6
        lsld
        std     <XM+6
        ldd     <XM+4
        rold
        std     <XM+4
        ldd     <XM+2
        rold
        std     <XM+2
        ldd     <XM
        rold
        std     <XM
        bra     nd5a
nd6     lda     <EXPN+1
        beq     nd12
        bmi     nd9
        dec     <EXPN+1
        clrd                    times 10: up to four bits more
        lbsr    m10
        tfr     d,w
nd7     lsrw
        ror     <XM
        ror     <XM+1
        ror     <XM+2
        ror     <XM+3
        ror     <XM+4
        ror     <XM+5
        ror     <XM+6
        ror     <XM+7
        bcc     nd8
        oim     #1;<STICKY
nd8     ldd     <SEXP
        incd
        std     <SEXP
        tstw
        bne     nd7
        bra     nd5
nd9     inc     <EXPN+1         divided by 10: 8 bits more, up to 4 of them count
        clr     <XM+8
        ldy     #XM
        clrd
nd10    tfr     b,e
        ldf     ,y
        clrd
        divq    #10
        stf     ,y+
        cmpy    #XM+9
        bne     nd10
        tstb
        beq     nd11
        oim     #1;<STICKY
nd11    ldd     <XM
        bmi     nd11a
        ldd     <SEXP
        decd
        std     <SEXP
        ldx     #XM+9
        ldb     #9
        andcc   #$FE
nd11b   rol     ,-x
        decb
        bne     nd11b
        bra     nd11
nd11a   lda     <XM+8
        beq     nd6
        oim     #1;<STICKY
        bra     nd6
nd12    lda     <XM+4
        sta     <SLOW
        lda     <XM+5
        ora     <XM+6
        ora     <XM+7
        ora     <STICKY
        sta     <SLOST
        ldd     <SEXP
        beq     nd13
        tst     <NEG
        beq     nd13
        ora     #$80
        std     <SEXP
nd13    ldq     <XM
        lbsr    sround
        pshsw
        pshs    d
        ldd     <SEXP
        pshs    d
nd14    clrd
        cmpd    <CY
        jmp     [KRET]
* &H, &O: of 16 bits it is an INTEGER, else a LONG, or with a &
nubase  lda     #3
        sta     <SCNT
        lbsr    nraw
        cmpa    #'O
        beq     nb1
        cmpa    #'H
        bne     nb2
        lda     #4
        sta     <SCNT
nb1     lbsr    nraw
nb2     beq     nb8
        suba    #'0
        blo     nb7
        cmpa    #9
        bls     nb3
        suba    #7
        cmpa    #10
        blo     nb7
nb3     cmpa    #8              (a hexadecimal digit is below 16)
        blo     nb4
        ldb     <SCNT
        cmpb    #3
        beq     nb7
        cmpa    #16
        bhs     nb7
nb4     pshs    a
        lda     #1
        sta     <ADD4
        lda     <SCNT
        sta     <STMP
        ldq     <XM+4
nb5     addr    w,w
        rold
        lbcs    ovflow
        dec     <STMP
        bne     nb5
        stq     <XM+4
        puls    a
        ora     <XM+7
        sta     <XM+7
        bra     nb1
nb7     lda     -1,x
        cmpa    #'&             a LONG
        beq     nb9
        cmpa    #'%
        beq     nb8
        ldd     <CY
        incd
        std     <CY
nb8     ldd     <XM+4
        bne     nb9
        ldw     <XM+6
        sexw
        stq     <XM+4
nb9     ldq     <XM+4
        tsta
        lbpl    nudone
        comd                    below 0
        comw
        addw    #1
        adcd    #0
        stq     <XM+4
        com     <NEG
        lbra    nudone
        fqb     $A0000000
        fdb     SBIAS+6
        fqb     $C8000000
        fdb     SBIAS+13
        fqb     $9C400000
        fdb     SBIAS+26
        fqb     $BEBC2000
        fdb     SBIAS+53
        fqb     $8E1BC9BF
        fdb     SBIAS+106
        fqb     $9DC5ADA8
        fdb     SBIAS+212
        fqb     $C2781F4A
r_val   ldx     ,s
        ldw     2,x
        ldx     ,x
        lbsr    number
        ldx     6,s             under it
        lbsr    spop
        ldq     2,s
        stq     4,s
        ldd     ,s
        std     2,s
        leas    2,s
        lbra    rtend

* mids(s, from, n, t): MID$(s, from, n) = t
r_mids  ldd     4,s
        lble    bad
        decd
        ldx     6,s
        cmpd    2,x
        lbhs    bad
        ldw     2,x
        subr    d,w             there are from there on
        ldx     ,x
        leax    d,x
        ldd     2,s
        lbmi    bad
        ldy     ,s
        cmpd    2,y
        bls     ms1
        ldd     2,y
ms1     cmpr    w,d
        bhs     ms2
        tfr     d,w
ms2     ldy     ,y
        cmpr    y,x             from the end if they may overlap so
        bls     ms3
        leay    w,y
        leay    -1,y
        leax    w,x
        leax    -1,x
        tfm     y-,x-
        bra     ms4
ms3     tfm     y+,x+
ms4     equ     *
        ldx     ,s
        lbsr    spop
        ldx     6,s             (a STRING * n came as one of TEMPS)
        lbsr    spop
        leas    8,s
        lbra    rtend

* fixl(address, n): the n bytes there as a string
r_fixl  clrd
        lbsr    snew
        ldx     <TDES
        puls    d
        std     2,x
        puls    d
        std     ,x
        tfr     x,d
        lbra    rtres
* sadr(s, n): where its characters are, at least n: CVI and the like
r_sadr  ldx     2,s
        puls    d
        cmpd    2,x
        lbhi    bad
        ldd     ,x
        std     ,s
        lbsr    spop
        lbra    rtend
* WRITE's items: a string in quotes, a number (as STR$ has it) without its blank; and
* the comma between them. They are not kept whole on a line
r_wrs   bsr     wquote
        ldx     ,s
        ldw     2,x
        ldx     ,x
        bsr     wchars
        bsr     wquote
wr9     ldx     ,s
        lbsr    spop
        leas    2,s
        lbra    rtend
r_wrn   ldx     ,s
        ldw     2,x
        ldx     ,x
        lda     ,x
        cmpa    #32
        bne     wn1
        leax    1,x
        decw
wn1     bsr     wchars
        bra     wr9
r_wrc   leax    wcomma,pcr
        ldw     #1
        bsr     wchars
        lbra    rtend
wquote  leax    wcomma+1,pcr
        ldw     #1
wchars  tstw
        beq     wc9
        pshs    x
        pshsw
        ldd     #1
        std     <WLEN
        lbsr    putstr
        pulsw
        puls    x
        leax    1,x
        decw
        bra     wchars
wc9     rts
wcomma  fcc     /,"/
* sfix(address, s, n), rfix: s to the left or right in n bytes, blanks in the rest.
* lset(t, s), rset: the same with the bytes of string t
r_rfix  lda     #1
        bra     sf0
r_sfix  clra
sf0     sta     <SCNT
        puls    d
        ldy     2,s
        bra     sf1
r_rset  lda     #1
        bra     sf0a
r_lset  clra
sf0a    sta     <SCNT
        ldx     2,s
        ldy     ,x
        ldd     2,x
        beq     sf9
sf1     ldx     ,s
        ldw     2,x
        cmpr    d,w             s, or as much of it as there is room for
        bls     sf2
        tfr     d,w
sf2     ldx     ,x
        subr    w,d             blanks
        std     <T0
        tst     <SCNT
        bne     sf3
        tfm     x+,y+
        ldw     <T0
        bsr     blanks
        bra     sf9
sf3     stw     <T1
        tfr     d,w
        bsr     blanks
        ldw     <T1
        tfm     x+,y+
sf9     ldx     ,s
        lbsr    spop
        leas    4,s
        lbra    rtend
blanks  lda     #32
        pshs    a
        tfm     s,y+
        puls    a,pc

* ------------------------------------------------------ DATA and INPUT
* the DATA is in pages of the code: each item its length and characters; 255: on at the
* page and place that follow, or the end if that page is 255 too
r_rest  puls    d
        std     <DOFF
        puls    d
        incb
        stb     <DPAGE          (0: there is none)
        lbra    rtend
* the next item, in INBUF: X there, W characters
nxdat   lda     <DPAGE
        beq     nodata
        deca
        ldb     <PAGE
        pshs    b
        lbsr    setpage
nx1     ldx     <WBASE
        ldd     <DOFF
        leax    d,x
        ldb     ,x+
        cmpb    #255
        beq     nx3
        lda     <DPAGE          if it is no good for the variable it stays the next
        sta     OLDPG
        ldw     <DOFF
        stw     OLDOF
        ldw     <IPSAV
        stw     <RDIP
        stw     RDEND
        clra
        tfr     d,w
        ldy     #INBUF
        stw     <WLEN
        tfm     x+,y+
        tfr     x,d
        subd    <WBASE
        std     <DOFF
        puls    a
        lbsr    setpage
        ldw     <WLEN
        ldx     #INBUF
        rts
nx3     lda     ,x
        cmpa    #255
        beq     nx4
        ldw     1,x
        stw     <DOFF
        inca
        sta     <DPAGE
        lda     ,s              by way of the program's page: setpage never takes the
        lbsr    setpage         window of the page it leaves, and IPSAV is in that one
        lda     <DPAGE
        deca
        lbsr    setpage
        bra     nx1
nx4     puls    a
        lbsr    setpage
nodata  clrd
        std     <RDIP
        ldb     #4
        lbra    rterr
* the next one, for a number: READ takes no &H
nxnum   bsr     nxdat
        tstw
        beq     nx9
        lda     ,x
        cmpa    #'&
        lbeq    gn2
nx9     rts
* the next of INPUT's
nxfld   lbsr    field
        rts
r_ini   bsr     nxfld
        bra     gi1
r_rdi   bsr     nxnum
gi1     bsr     getnum
        ldy     <IPSAV
        lbsr    f2int
        std     [,s++]
        lbra    rtend
r_inf   bsr     nxfld
        bra     gf1
r_rdf   bsr     nxnum
gf1     bsr     getnum
        ldx     6,s
        lbsr    sstore
        lbcs    ovflow
        leas    2,s
        lbra    rtend
* a LONG's or DOUBLE's characters, for dnum: their address and how many
r_inn   bsr     nxfld
        bra     gn0
r_rdn   bsr     nxnum
        ldd     #6              dnum, and perhaps d2l, are still to come
        addd    <IPSAV
        std     RDEND
gn0     pshs    x
        tfr     w,d
        lbra    rtres
* a string: in quotes, or as it is
r_ins   bsr     nxfld
        bra     gs1
r_rds   lbsr    nxdat
        tstw
        beq     gs1
        lda     ,x              quoted: its quote is there still, so that it is no number
        cmpa    #'"
        bne     gs1
        leax    1,x
        decw
gs1     pshs    x
        tfr     w,d
        lbsr    snew
        puls    y
        ldw     <SLEN
        tfm     y+,x+
        ldd     <TDES
        pshs    d
        lbra    sasg            its arguments are as they should be
ovflow  ldb     #E.OVF
        lbra    rterr
getnum  puls    y
        sty     <T2
        tstw
        beq     gn1             nothing is 0
        lbsr    number
        bcs     gn2
        jmp     [T2]
gn1     clrd
        lbsr    i2fs
        jmp     [T2]
gn2     ldb     #2
        lbra    rterr

* one field from FP on: X its characters, W how many; FP goes behind its comma. Carry if
* there is none
field   ldx     <FP
        cmpx    <FEND
        bhi     fdnone
fd1     lda     ,x
        cmpa    #32
        bne     fd2
        leax    1,x
        cmpx    <FEND
        blo     fd1
fd2     cmpx    <FEND
        bhs     fd6
        cmpa    #'"
        beq     fd7
        tfr     x,y             to the comma, less the blanks before it
        clrw
fd3     cmpy    <FEND
        bhs     fd5
        lda     ,y+
        cmpa    #',
        beq     fd4
        cmpa    #32
        beq     fd3
        tfr     y,w
        subr    x,w
        bra     fd3
fd4     sty     <FP
        andcc   #$FE
        rts
fd5     ldy     <FEND
        leay    1,y             nothing after it
        bra     fd4
fd6     clrw
        bra     fd5
fd7     leax    1,x
        tfr     x,y
fd8     cmpy    <FEND
        bhs     fd9
        lda     ,y+
        cmpa    #'"
        bne     fd8
        leay    -1,y
        tfr     y,w
        subr    x,w
        leay    1,y
fda     cmpy    <FEND           behind it only blanks and a comma
        bhs     fd5
        lda     ,y+
        cmpa    #32
        beq     fda
        cmpa    #',
        beq     fd4
        bra     fdnone
fd9     tfr     y,w
        subr    x,w
        bra     fd5
fdnone  orcc    #1
        rts
* a line into INBUF: X its end
getline lbsr    flush
        lbsr    echoon
        ldx     #INBUF
        ldy     #255
        clra
        SYS     I$ReadLn
        bcs     gl8
        clrd
        tst     <TTY
        beq     gl1
        std     <POS
gl1     leax    INBUF,y
        leay    ,y
        beq     gl2
        lda     -1,x
        cmpa    #13
        bne     gl2
        leax    -1,x
* a line from a file is shown: the output then looks as from the keyboard
gl2     pshs    x
        ldx     #WORK
        clrd                    SS.Opt
        SYS     I$GetStt
        lda     WORK
        beq     gl9
        ldd     ,s
        subd    #INBUF
        std     <WLEN
        ldx     #INBUF
        lbsr    putstr
        lbsr    newline
gl9     puls    x,pc
gl8     cmpb    #211            E$EOF
        bne     gl7
        ldb     #62
        lbra    rterr
gl7     lbra    oserr
* input(prompt, types, mark): a line with a value for each type; till it is one
r_input ldx     4,s
        ldd     2,x
        std     <WLEN
        ldx     ,x
        lbsr    putstr
        ldd     ,s
        beq     ip1
        ldx     #2
        stx     <WLEN
        leax    mark,pcr
        lbsr    putstr
ip1     bsr     getline
        stx     <FEND
        ldx     #INBUF
        stx     <FP
        ldx     2,s
        ldy     ,x
        ldb     3,x
        pshs    b,y
ip2     lbsr    field
        bcs     ip8
        lda     [1,s]
        cmpa    #'$
        beq     ip4
        tstw
        beq     ip4
        lbsr    number
        ror     <SCNT           its carry
        leas    6,s
        tst     <SCNT
        bmi     ip8
ip4     ldy     1,s
        leay    1,y
        sty     1,s
        dec     ,s
        bne     ip2
        ldx     <FP             and no more
        cmpx    <FEND
        bls     ip8
        leas    3,s
        ldx     #INBUF
        stx     <FP
        ldx     2,s
        lbsr    spop
        ldx     4,s
        lbsr    spop
        leas    6,s
        lbra    rtend
ip8     leas    3,s
        lbsr    newline
        ldx     #redoe-redo
        stx     <WLEN
        leax    redo,pcr
        lbsr    putstr
        lbsr    newline
        lbra    r_input
mark    fcc     /? /
redo    fcc     /Redo from start/
redoe   equ     *
* inln(prompt, to): LINE INPUT
r_inln  ldx     2,s
        ldd     2,x
        std     <WLEN
        ldx     ,x
        lbsr    putstr
        ldx     2,s
        lbsr    spop
        lbsr    getline
        tfr     x,w
        ldx     #INBUF
        subr    x,w
        ldd     ,s
        leas    2,s
        std     ,s
        lbra    gs1

* ------------------------------------------------------- the terminal
echoon  clra
        bra     echo1
echooff lda     #1
echo1   lbra    echo            in the engine, which must put it right at the end
* inkey: a key that waits, or nothing
r_inkey lbsr    flush
        bsr     echooff
        clra
        ldb     #1              SS.Ready
        SYS     I$GetStt
        bcs     ik0
        ldx     #WORK
        ldy     #1
        clra
        SYS     I$Read
        bcs     ik0             (a file's end)
        ldd     #1
        lbsr    snew
        lda     WORK
        sta     ,x
        lbra    sret
ik0     clrd
        lbsr    snew
        lbra    sret
* inch(n): INPUT$
r_inch  lbsr    flush
        bsr     echooff
        puls    d
        tstd
        lbmi    bad
        lbsr    snew
        ldy     <SLEN
        beq     ik9
        clra
        SYS     I$Read
        lbcs    gl8
ik9     lbra    sret
* cls(what), -1: CLS alone
r_cls   puls    d
        ldx     <SCR
        beq     cl1
        jsr     9,x             9: wants c
        bcs     cl3
        bra     cl2
cl1     decb
        beq     cl3             (1 is a picture's)
        lda     #12
        lbsr    putc
cl2     clrd
        std     <POS
cl3     lbra    rtend
* locat(row, column), from 1; 0: as it was, the column 1
r_locat ldd     ,s              the column
        bne     lo1
        incd
        std     ,s
lo1     ldd     2,s
        beq     lo4
        lda     #2              cursor to: column + 32, row + 32
        lbsr    putc
        lda     1,s
        adda    #31
        lbsr    putc
        lda     3,s
        adda    #31
        lbsr    putc
        bra     lo8
lo4     ldd     ,s              in the same row: left or right by so many
        decd
        subd    <POS
        beq     lo8
        tfr     d,w
        lda     #6
        tste
        bpl     lo5
        lda     #8
        comw
        incw
lo5     pshs    a
        pshsw
        lbsr    putc
        pulsw
        puls    a
        decw
        bne     lo5
lo8     puls    d
        decd
        std     <POS
        leas    2,s
        lbsr    flush
        lbra    rtend
* sleep(seconds)
r_sleep lbsr    flush
        puls    d
        muld    #60
        tfr     w,x
        leax    ,x
        beq     sl9
        SYS     $0A             F$Sleep
        stx     SLPT            what is left, if Break came
sl9     lbra    rtend

* ------------------------------------------------------------ arrays
* sswap(p, q): two strings change places; nswap(p, q, n): n bytes do
r_sswap ldx     ,s
        ldy     2,s
        ldd     ,x              FIELD's are in the lists of their files
        cmpd    <SPTR
        bhs     sp0
        ldd     ,y
        cmpd    <SPTR
        blo     sp0a
sp0     stx     <T1
        sty     <T2
        ldb     #4
        lbsr    fileh
        ldx     ,s
        ldy     2,s
sp0a    equ     *
        ldd     ,x              (their blocks know whose they are; FIELD's have none)
        cmpd    <SBOT
        bls     sp1
        cmpd    <SPTR
        bhs     sp1
        ifdef   M6809
        tfr     d,x
        sty     -2,x
        ldx     ,s
        else
        tfr     d,w
        sty     -2,w
        endc
sp1     ldd     ,y
        cmpd    <SBOT
        bls     sp2
        cmpd    <SPTR
        bhs     sp2
        tfr     d,w
        stx     -2,w
sp2     ldd     #4
        pshs    d
r_nswap ldx     2,s
        ldy     4,s
        ldw     ,s
sp3     lda     ,x
        ldb     ,y
        sta     ,y+
        stb     ,x+
        decw
        bne     sp3
        leas    6,s
        lbra    rtend
* An array of a size known only now has this at its G: its address (0: none yet), the
* bytes of an element with $80 before it for strings, how many indexes, and for each its
* first value, how many there are, how many bytes one step is.
* Such arrays are in the memory from ARRB up, in blocks: size, 0 if it is free.
* adim(first, last, ..., how many pairs, bytes, at)
* adst: the same for an array that has a place, which is on top; 4,x is not 0 then
r_adst  puls    d
        ldx     ,s
        std     ,x
        ldd     4,s
        inca
        bra     ad1a
r_adim  ldx     ,s
        ldd     ,x
        beq     ad1
        ldb     #10             it is there already
        lbra    rterr
ad1     ldd     4,s
        tst     5,x             a parameter's: it has a number of indexes
        beq     ad1a
        cmpb    5,x
        bne     adbad
ad1a    std     4,x
        ldd     2,s
        std     2,x
        anda    #$7F
        std     <T1             bytes so far
        ldb     5,s
        stb     <SCNT
        leay    6,s             the last pair; the first is behind them all
        lslb
        lslb
        clra
        leay    d,y             behind the first pair
        leax    6,x
ad2     leay    -4,y
        ldd     2,y             first
        std     ,x
        ldd     ,y
        subd    2,y
        bvs     adbad
        blt     adbad
        incd
        std     2,x
        ldw     <T1
        stw     4,x
        tstd
        bmi     adbig
        tstw
        bmi     adbig
        muld    <T1
        tstd
        bne     adbig
        stw     <T1
        leax    6,x
        dec     <SCNT
        bne     ad2
        ldd     4,s
        lslb
        lslb
        addb    #6
        leay    d,s
        sty     <T2             the stack after it
        ldy     ,s
        lda     4,y
        bne     ad3
        ldd     <T1
        lbsr    aget
        ldy     ,s
        stx     ,y
        sty     -2,x            whose it is
ad3     lds     <T2
        lbra    rtend
adbad   ldb     #9
        lbra    rterr
adbig   ldb     #7
        lbra    rterr
* aixn(indexes, how many, at): the same for a parameter's. aixl and aixnl: what is there is only
* read, at once
r_aixnl equ     *
r_aixn  puls    x
        ldd     ,x
        beq     adnone
        puls    d
        cmpb    5,x
        bne     adbad
        pshs    x
* aix(indexes, at): the element's address
r_aixl  equ     *
r_aix   puls    x
        ldd     ,x
        beq     adnone
        std     <T0
        ldd     4,x
        bmi     axfar
        stb     <SCNT
        lslb
        clra
        leay    d,s             behind the first index
        sty     <T2
        leax    6,x
ax1     ldd     ,--y
        subd    ,x
        cmpd    2,x
        bhs     adbad
        muld    4,x
        addw    <T0
        stw     <T0
        leax    6,x
        dec     <SCNT
        bne     ax1
        lds     <T2
        ldd     <T0
        lbra    rtres
adnone  bra     adbad
axfar   ldy     <FARV           a large one: see far.asm
        jmp     ,y
* D: the bytes of the array of descriptor X
asize   lda     5,x
        deca
        ldb     #6
        mul
        leay    d,x
        ldd     8,y
        muld    10,y
        tfr     w,d
        rts
* aoff(address, at): which element that is, a LONG; aref(which, at): the address again
r_aoff  puls    x
        tst     4,x
        bmi     aofar
        ldd     2,x
        anda    #$7F            (a string's flag)
        std     <T0
        puls    d
        subd    ,x
        tfr     d,w
        clrd
        divq    <T0
        pshsw
        clrd
        lbra    rtres
aofar   ldy     <FARV
        jmp     3,y
r_apin  equ     *               (and it stays there until aunp(address))
r_aref  puls    x
        ldd     ,x
        beq     adnone
        tst     4,x
        bmi     arfar
        puls    d
        tstd
        bne     adnone
        ldd     2,x
        anda    #$7F
        muld    ,s
        stw     ,s
        bsr     asize
        cmpd    ,s
        bls     adnone
        puls    d
        addd    ,x
        lbra    rtres
arfar   ldy     <FARV
        jmp     6,y
r_aunp  ldy     <FARV
        beq     au1
        jmp     30,y
au1     leas    2,s
        lbra    rtend
* aeras(at): its memory is given back; and its strings'
r_aeras ldy     ,s
        ldd     ,y
        beq     ae9
        tst     4,y             it has its place always: all 0
        ble     ae0
        tfr     y,x
        bsr     asize
        ldx     ,s
        ldw     2,x
        ldx     ,x
        stx     ,s
        pshs    d
        tfr     e,b
        clra
        andb    #$80
        pshs    d
        lbra    r_aclr
ae0     tfr     y,x
        bsr     aer
ae9     leas    2,s
        lbra    rtend
* the memory of the array of descriptor X, and its strings, given back
aer     pshs    x
        tst     4,x
        bpl     aer1
        ldy     <FARV           (X stays)
        jsr     9,y
aer1    ldb     2,x
        ldx     ,x
        tstb
        bpl     ae1
        ldd     -4,x
        subd    #4
        lbsr    sclear
        ldx     [,s]
ae1     clrd
        std     [,s]
        lbsr    agive
        puls    x,pc
        include arrmem.asm
* the strings of the D bytes at X
sclear  pshs    d,x
sc1     ldx     2,s
        lbsr    sfree
        ldx     2,s
        clrd
        std     ,x++
        std     ,x++
        stx     2,s
        ldd     ,s
        subd    #4
        std     ,s
        cmpd    #4
        bhs     sc1
        leas    4,s
        rts
* aclr(address, bytes, strings): ERASE of one that has its place always
r_aclr  ldx     4,s
        ldd     2,s
        ldw     ,s
        beq     al1
        bsr     sclear
        bra     al2
al1     tfr     d,w
        clr     ,-s
        tfm     s,x+
        leas    1,s
al2     leas    6,s
        lbra    rtend
* bound(at, which, upper)
r_bound ldx     4,s
        ldd     ,x
        lbeq    adnone
        ldd     2,s
        lble    adnone
        tsta
        lbne    adnone
        cmpb    5,x
        lbhi    adnone
        decd
        muld    #6
        leax    w,x
        ldd     6,x
        ldw     ,s
        beq     bn1
        addd    8,x
        decd
bn1     leas    6,s
        lbra    rtres

* ---------------------------------------------------------- ON ERROR
* pasm.py puts a table of the statements at the end of each page of a program with ON
* ERROR; the page's last 2 bytes say where. For each: its place, with flags on top:
S.NEXT  equ     $80             page and place of what RESUME NEXT goes to follow (page
*                               255: it is no statement). Else it is the one behind it
S.ERL   equ     $40             ERL from here on (it is 0 at the page's start)
S.FROM  equ     $20             page and place of what RESUME goes to
STABP   equ     $1DFE

* an error, by way of rterr: on in the handler, with the stack below what it needs
trap    clrd
        std     <TRAPV
        ldb     #2              PRINT # is over
        lbsr    fileh
        clra
        ldb     <ERRNO
        std     ERRV
        clr     <ERRNO
        ldd     <RDIP           in reading DATA?
        beq     tr0
        cmpd    <IPSAV
        bhi     tr0
        ldd     RDEND
        cmpd    <IPSAV
        blo     tr0
        lda     OLDPG
        sta     <DPAGE
        ldd     OLDOF
        std     <DOFF
tr0     ldd     <IPSAV
        subd    <WBASE
tr1     decd                    in the instruction before
        std     <T0
        ldx     <WBASE
        ldd     STABP,x
        leax    d,x
        clrd
        std     ERLV
        leay    ,x
tr2     ldd     ,x
        cmpd    #$FFFF
        beq     tr5
        anda    #$1F
        cmpd    <T0
        bhi     tr5
        leay    ,x              the last one so far
        lda     ,x++
        bita    #S.NEXT
        beq     tr3
        leax    3,x
tr3     bita    #S.ERL
        beq     tr4
        ldw     ,x++
        stw     ERLV
tr4     bita    #S.FROM
        beq     tr2
        leax    3,x
        bra     tr2
tr5     lda     ,y
        bita    #S.NEXT
        beq     tr6
        lda     2,y
        ldw     3,y
        cmpa    #255
        bne     tr7
* not in a statement: a DEF FN's expression, or what a procedure does first. It is an
* error of the statement that called it
        lda     2,u
        ldx     3,u
        ldu     ,u
        lbsr    setpage
        tfr     x,d
        bra     tr1
tr6     lda     ,x
        anda    #$1F
        ldb     1,x
        tfr     d,w
        lda     <PAGE
tr7     sta     TNPG
        stw     TNPL
        ldd     ,y
        anda    #$1F
        tfr     d,w
        ldb     ,y++
        lda     <PAGE
        bitb    #S.FROM
        beq     tr9
        bitb    #S.NEXT
        beq     tr8
        leay    3,y
tr8     bitb    #S.ERL
        beq     tr8a
        leay    2,y
tr8a    lda     ,y
        ldw     1,y
tr9     sta     TRPG
        stw     TRPL
        stu     TRU
        bsr     unwind
        ldd     HIGH
        std     TRS
        tfr     d,s
        ldx     MAINU          the handler has a stack of its own
        ldq     -6,x
        stq     TM6
        ldd     -2,x
        std     TM2
        sts     -2,x
        sts     -4,x
        ldd     <TSP
        std     -6,x
        inc     <BUSY
        tfr     x,u
        lda     <ONPG
        deca
        ldx     <ONPL
* on at page A, place X
goon    lbsr    setpage
        ldy     <WBASE
        exg     x,d
        leay    d,y
nexte   lde     #TAB/256
        NEXT

* all that is below what S is between frame U's statements is dropped: strings and arrays
* of procedures, and TEMPS. HIGH: that S
unwind  sts     LOW
        ldd     -4,u
        std     HIGH
un0     ldx     <SBOT
un1     cmpx    <SPTR
        bhs     un3
        ldd     2,x
        bsr     within
        bcs     un2
        clrd
        std     2,x
un2     ldd     ,x
        leax    4,x
        leax    d,x
        bra     un1
un3     ldx     <ARRB
un4     cmpx    <ATOP
        bhs     un6
        ldd     2,x
        bsr     within
        bcs     un5
        pshs    x
        tfr     d,x
        lbsr    aer
        puls    x
un5     ldd     ,x
        leax    d,x
        bra     un4
un6     ldx     <TSP
        cmpx    -6,u
        bls     un7
        leax    -4,x
        lbsr    spop
        bra     un6
un7     rts
* is D in that part of the stack? No: carry
within  cmpd    LOW
        blo     wi9
        cmpd    HIGH
        blo     wi1
        orcc    #1
        rts
wi1     andcc   #$FE
wi9     rts

* onerr(page, place); onoff: ON ERROR GOTO 0
r_onerr puls    d
        std     <ONPL
        puls    d
        incb
        stb     <ONPG
        bsr     arm
        lbra    rtend
r_onoff clr     <ONPG
        bsr     arm
        tst     <BUSY
        lbeq    rtend
        ldb     ERRV+1         in the handler: now it ends the program
        lbra    rterr
arm     clrd
        tst     CONTS           not while a stopped program waits: the handler would use its frame
        bne     arm1
        tst     <BUSY
        bne     arm1
        tst     <ONPG
        beq     arm1
        leax    trap,pcr
        tfr     x,d
arm1    std     <TRAPV
        rts
* res, resn, resl: RESUME, RESUME NEXT, and to a line, which a jump after it does
r_res   lda     TRPG
        ldx     TRPL
        bra     rm1
r_resn  lda     TNPG
        ldx     TNPL
rm1     bsr     handled
        ldu     TRU
        lds     TRS
        lbra    goon
r_resl  bsr     handled
        lbsr    unwind
        lds     HIGH
        ldy     <IPSAV
        lbra    nexte
handled tst     <BUSY
        bne     hd1
        ldb     #20
        lbra    rterr
hd1     pshs    a,x
        clr     <BUSY
        bsr     arm
        ldx     MAINU
        ldq     TM6
        stq     -6,x
        ldd     TM2
        std     -2,x
        clrd
        std     ERRV
        puls    a,x,pc
r_error puls    d
        tsta
        bne     er5
        tstb
        bne     er6
er5     ldb     #5
er6     lbra    rterr
r_err   ldd     ERRV
        lbra    rtres
r_erl   ldd     ERLV
        bmi     el1
        lbsr    i2fs
        lbra    rtend
el1     clrw
        pshsw
        ldx     #SBIAS+15
        pshs    d
        pshs    x
        lbra    rtend
* graf(..., which): graph.asm's
r_music lda     <PAGE           SOUND and PLAY: their page comes in place of one of the program's
        sta     <FPGE
        lda     <LIBM
        deca
        lbsr    setpage
        ldx     <WBASE
        bra     gr1
r_graf  ldx     <GRAFW
gr1     jmp     GENTRY,x
* a run-time error, where brun has not been told to leave that to another
        ifndef  M6809
errline equ     *
        include errline.asm
        include inexec.asm
        include digits.asm
        endc

* ------------------------------------------ for basic: we pause, and it tells what comes next
* STOP, or Break: D is on the stack, Y the next instruction. What CONT needs goes there, too.
* (In a statement without a line that is the end of it)
pstop   sty     <IPSAV
        tst     DIRF
        bne     pend
        tfr     y,d
        subd    <WBASE
        pshs    d,u
        lda     <PAGE
        pshs    a
        ldd     <TSP
        pshs    d
        sts     CONTS
        bra     pn2
* the end, or an error: back to where a stopped program is, if there is one
pend    tst     DIRF
        bne     pe1
        clrd
        std     CONTS
pe1     tst     CONTS
        bne     pe2
        clr     <BUSY
pe2     lbsr    drop
pn2     clr     DIRF
        ldx     <SCR
        beq     pn2a
        jsr     ,x
pn2a    lbsr    sayby
        ldd     <IPSAV
        subd    <WBASE
        pshs    d
        lda     <PAGE
        ldb     <ERRNO
        exg     a,b
        pshs    d
        clr     WAKE
        ldx     #WINS
pn3     ldu     1,x
        ldb     #1
        SYS     F$ClrBlk
        leax    3,x
        dec     <NWIN
        bne     pn3
        lbsr    mapcb
        puls    d
        std     C.ERR,u
        puls    d
        std     C.OFF,u
        lda     CONTS           is there a way on?
        sta     C.CMD,u
        leau    1,u             (as clrcb wants it)
        lbsr    clrcb
        lda     PARNT
        beq     pn9
        ldb     #128
        SYS     F$Send
        lbcs    pbye
pn4     tst     WAKE
        bne     pn5
        ldx     #30             (it could come just before this)
        SYS     F$Sleep
        bra     pn4
pn9     clr     <LIBF           nobody is there: the files are closed
        ldb     <ERRNO
        beq     pn9a
        ldb     #2
pn9a    lbra    oserr
pn5     lbsr    mapcb
        leax    ,u
        ldy     #WORK
        ldw     #HLEN
        tfm     x+,y+
        leax    C.BLKS-HLEN,x
        ldy     #BLKS
        ldw     #64
        tfm     x+,y+
        ldd     C.CMD,u
        pshs    d
        leau    1,u             (as clrcb wants it)
        lbsr    clrcb
        lda     WORK+10
        sta     <T1
        adda    #2              (as with files.asm and extra.asm)
        sta     <T2
        lda     WORK+22         parts of brunlib that we do not have yet
        ifdef   M6809
        tfr     a,b
        tstb
        else
        sta     <T0
        endc
        beq     pn6
        lbsr    libs2
pn6     ldx     <SCR
        beq     pn6a
        jsr     3,x
pn6a    lbsr    windows
        lda     #$FF
        sta     <PAGE
        puls    d
        tstb
        beq     pn7
        ldb     WORK+23         another program: its DATA, and no ON ERROR
        incb
        stb     <DPAGE
        ldw     WORK+24
        stw     <DOFF
        clr     <ONPG
pn7     cmpa    #3
        beq     pcont
        bhi     pbye
        cmpa    #2
        beq     pgo
        clrd
        std     <TRAPV
        inc     DIRF
        bsr     pframe
        bra     pn8
pgo     clrd                    into the program: what was stopped is over
        std     CONTS
        sta     <BUSY
        bsr     drop
        lbsr    arm
        bsr     pframe
        stu     MAINU
pn8     lda     WORK+11
        lbsr    setpage
        ldy     <WBASE
        leay    7,y             (behind init)
        bra     pn10
pcont   lds     CONTS
        clrd
        std     CONTS
        puls    d
        std     <TSP
        lbsr    arm
        puls    a
        lbsr    setpage
        puls    d,u
        ldy     <WBASE
        leay    d,y
pn10    puls    d
        lbra    nexte
pbye    lda     WORK+11         (closing the files comes back to a page)
        lbsr    setpage
        clrb
        stb     PARNT
        lbra    oserr
* a frame like the main program's
pframe  puls    x
        leau    ,s
        ldd     <TSP
        pshs    d,x,y
        sts     -2,u
        sts     -4,u
        pshs    d               (what pn10 takes)
        jmp     ,x
* the stack back to CONTS, or all of it; what it had of strings and arrays is given back
drop    puls    x
        stx     RETA
        ldx     CONTS
        beq     dr1
        ldd     ,x
        bra     dr2
dr1     ldx     <STOP
        ldd     #TEMPS
dr2     tfr     x,u
        sts     LOW
        stx     HIGH
        std     -6,u
        lbsr    un0
        leas    ,u
        jmp     [RETA]

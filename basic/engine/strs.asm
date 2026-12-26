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
        fdb     r_len
        fdb     r_asc
        fdb     r_chr
        fdb     r_left
        fdb     r_right
        fdb     r_mid
        fdb     r_mid2
        fdb     r_instr
        fdb     r_space
        fdb     r_strng
        fdb     r_strna
        fdb     r_ucase
        fdb     r_lcase
        fdb     r_ltrim
        fdb     r_rtrim
        fdb     r_stri
        fdb     r_strf
        fdb     r_hex
        fdb     r_oct
        fdb     r_val
        fdb     r_mids
        fdb     r_rest
        fdb     r_rdi
        fdb     r_rdf
        fdb     r_rds
        fdb     r_input
        fdb     r_ini
        fdb     r_inf
        fdb     r_ins
        fdb     r_inln
        fdb     r_inkey
        fdb     r_inch
        fdb     r_date
        fdb     r_time
        fdb     r_cls
        fdb     r_locat
        fdb     r_sleep
        fdb     r_sswap
        fdb     r_nswap
        fdb     r_adim
        fdb     r_aix
        fdb     r_aeras
        fdb     r_aclr
        fdb     r_bound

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
lf1     ldw     #0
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
        stq     <FM             the digits
        std     <EXPN           the point's place, and the exponent
        std     <INV            INV: after the point; ADD4: digits seen
        sta     <NEG
        lbsr    nchar
        beq     nu4
        cmpa    #'+
        beq     nu1
        cmpa    #'-
        bne     nu2
        sta     <NEG
nu1     bsr     nchar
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
        ldq     <FM
        cmpd    #$1999          room for 10 times it?
        bhs     nu7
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
        stq     <FM
        tst     <INV
        beq     nu1
        ldd     <EXPN
        decd
nu6     std     <EXPN
        bra     nu1
nu7     tst     <INV            no room: only its place counts
        bne     nu1
        ldd     <EXPN
        incd
        bra     nu6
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
        stq     <FM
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
nd1     ldd     #SBIAS+31
        tst     <NEG
        beq     nd2
        ora     #$80
nd2     std     <SEXP
        ldq     <FM
        lbsr    snorm
        pshsw
        pshs    d
        ldd     <SEXP
        pshs    d
        beq     nd9
        ldd     <EXPN
        beq     nd9
        bpl     nd3
        negd
nd3     cmpd    #99
        bls     nd4
        ldd     #99
nd4     stb     <PSGN
        ldx     #SBIAS          10 ^ that
        stx     <SEXP
        ldd     #$8000
        clrw
        pshsw
        pshs    d
        ldd     <SEXP
        pshs    d
        leax    tens,pcr
nd5     lsr     <PSGN
        bcc     nd6
        stx     <PX
        ldq     2,x
        pshsw
        pshs    d
        ldd     ,x
        pshs    d
        lbsr    smul
        ldx     <PX
nd6     leax    6,x
        tst     <PSGN
        bne     nd5
        tst     <EXPN
        bpl     nd7
        lbsr    sdiv
        bra     nd9
nd7     lbsr    smul
nd9     clrd
        cmpd    <CY
        jmp     [KRET]
* &H, &O: 16 bits
nubase  clrd
        std     <T0
        lda     #3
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
nb4     equ     *
        pshs    a
        lda     #1
        sta     <ADD4
        ldd     <T0
        ldf     <SCNT
nb5     lsld
        decf
        bne     nb5
        orb     ,s+
        std     <T0
        bra     nb1
nb7     ldd     <CY
        incd
        std     <CY
nb8     ldd     <T0
        lbsr    i2fs
        bra     nd9
tens    fdb     SBIAS+3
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
        leas    8,s
        lbra    rtend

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
nodata  ldb     #4
        lbra    rterr
* the next of INPUT's
nxfld   lbsr    field
        rts
r_ini   bsr     nxfld
        bra     gi1
r_rdi   bsr     nxdat
gi1     lbsr    getnum
        ldy     <IPSAV
        lbsr    f2int
        std     [,s++]
        lbra    rtend
r_inf   bsr     nxfld
        bra     gf1
r_rdf   bsr     nxdat
gf1     lbsr    getnum
        ldx     6,s
        lbsr    sstore
        lbcs    ovflow
        leas    2,s
        lbra    rtend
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
        cmpy    #0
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
r_cls   lda     #12
        lbsr    putc
        clrd
        std     <POS
        lbra    rtend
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
        cmpx    #0
        beq     sl9
        SYS     $0A             F$Sleep
sl9     lbra    rtend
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
        lbra    st2

* ------------------------------------------------------------ arrays
* sswap(p, q): two strings change places; nswap(p, q, n): n bytes do
r_sswap ldx     ,s
        ldy     2,s
        ldd     ,x
        beq     sp1
        tfr     d,w
        sty     -2,w
sp1     ldd     ,y
        beq     sp2
        tfr     d,w
        stx     -2,w
sp2     ldd     #4
        pshs    d
r_nswap ldx     2,s
        ldy     4,s
        ldb     1,s
sp3     lda     ,x
        lde     ,y
        sta     ,y+
        ste     ,x+
        decb
        bne     sp3
        leas    6,s
        lbra    rtend
* An array of a size known only now has this at its G: its address (0: none yet), the
* bytes of an element with $80 before it for strings, how many indexes, and for each its
* first value, how many there are, how many bytes one step is.
* Such arrays are in the memory from ARRB up, in blocks: size, 0 if it is free.
* adim(first, last, ..., how many pairs, bytes, at)
r_adim  ldx     ,s
        ldd     ,x
        beq     ad1
        ldb     #10             it is there already
        lbra    rterr
ad1     ldd     2,s
        std     2,x
        clra
        std     <T1             bytes so far
        ldd     4,s
        std     4,x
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
        cmpd    #0
        bmi     adbig
        cmpw    #0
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
        ldd     <T1
        bsr     aget
        ldy     ,s
        stx     ,y
        lds     <T2
        lbra    rtend
adbad   ldb     #9
        lbra    rterr
adbig   ldb     #7
        lbra    rterr
* a block of D bytes, all 0: X
aget    addd    #4
        bcs     adbig
        std     <T0
        ldx     <ARRB
ag1     cmpx    <ATOP
        bhs     ag4
        ldd     2,x
        bne     ag3
        ldd     ,x              free: with those behind it that are free too
ag2     leay    d,x
        cmpy    <ATOP
        bhs     ag2a
        ldw     2,y
        bne     ag2a
        addd    ,y
        std     ,x
        bra     ag2
ag2a    ldd     ,x
        cmpd    <T0
        blo     ag3
        subd    <T0             what is over stays free
        cmpd    #4
        blo     ag2b
        std     ,x
        leax    d,x
        ldd     <T0
        std     ,x
ag2b    ldd     <T0
        bra     ag6
ag3     ldd     ,x
        leax    d,x
        bra     ag1
ag4     ldd     <ARRB           none: below them all
        subd    <T0
        blo     ag5
        cmpd    <SPTR
        bhi     ag5a
ag5     lbsr    sgc
        ldd     <ARRB
        subd    <T0
        blo     adbig
        cmpd    <SPTR
        bls     adbig
ag5a    std     <ARRB
        tfr     d,x
        ldd     <T0
        std     ,x
ag6     ldd     #1
        std     2,x
        ldw     <T0
        subw    #4
        leax    4,x
        pshs    x
        clr     ,-s
        tfm     s,x+
        leas    1,s
        puls    x,pc
* aix(indexes, at): the element's address
r_aix   puls    x
        ldd     ,x
        beq     adnone
        std     <T0
        ldb     5,x
        stb     <SCNT
        lslb
        clra
        leay    d,s             behind the first index
        sty     <T2
        leax    6,x
ax1     ldd     ,--y
        subd    ,x
        cmpd    2,x
        lbhs    adbad
        muld    4,x
        addw    <T0
        stw     <T0
        leax    6,x
        dec     <SCNT
        bne     ax1
        lds     <T2
        ldd     <T0
        lbra    rtres
adnone  lbra    adbad
* aeras(at): its memory is given back; and its strings'
r_aeras ldy     ,s
        ldd     ,y
        beq     ae9
        tfr     d,x
        ldb     2,y
        beq     ae1
        ldd     -4,x
        subd    #4
        bsr     sclear
        ldx     [,s]
ae1     clrd
        std     -2,x
        std     [,s]
        leax    -4,x            the lowest: the strings may have it
        cmpx    <ARRB
        bne     ae9
ae2     ldd     ,x
        leax    d,x
        stx     <ARRB
        cmpx    <ATOP
        bhs     ae9
        ldd     2,x
        beq     ae2
ae9     leas    2,s
        lbra    rtend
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
        beq     adnone
        ldd     2,s
        ble     adnone
        cmpd    4,x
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

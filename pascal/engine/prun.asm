* prun: runs p7's P-code under NitrOS-9 Level 2 on a 6309
*   prun file [parameters]
* docs/pcode.md describes the machine and the file. In short:
*   D  the top of the evaluation stack      S  the rest of it
*   Y  the next instruction                 U  the frame
*   E  always 1, the page of the jump table; W is an instruction's address
* The program's data is at 0, as Level 2 has it. The P-code is in blocks of
* its own, up to MAXWIN of them mapped at a time.
        ifndef  NOFAST
FASTMAP equ     1               setpage changes the blocks itself
        endc
        include defs.asm
MAGIC   equ     $7037           p7P3: the file's first bytes
MAGIC2  equ     $5033
E.OVF   equ     19              errors of the shared part, by number
E.ZERO  equ     3
E.IDX   equ     4
E.VAL   equ     5
E.NIL   equ     6
E.STACK equ     25
E.MEM   equ     9
TRUE    equ     1

        mod     eom,name,$11,$81,start,MEMORY
name    fcs     /prun/
        fcb     1

        include start.asm
        include code.asm
o_retr  clra
        ldb     ,y+
        bra     retr2
o_retrw ldd     ,y++
retr2   std     <T1
        ldq     -8,u
        stq     <XM
        ldq     -4,u
        stq     <XM+4
        bsr     unframe
        ldd     <XM+6
        pshs    d
        ldd     <XM+4
        pshs    d
        ldd     <XM+2
        pshs    d
        ldd     <XM
        NEXTE
* reals: four words, the highest in D
o_ldir  addd    ,y++
        tfr     d,x
        ldd     6,x
        pshs    d
        ldd     4,x
        pshs    d
        ldd     2,x
        pshs    d
        ldd     ,x
        NEXT
o_stor  ldx     6,s
        pshs    d
        ldd     ,y++
        leax    d,x
        puls    d
        std     ,x
        puls    d
        std     2,x
        puls    d
        std     4,x
        puls    d
        std     6,x
        leas    2,s
        puls    d
        NEXT
o_stir  tfr     d,x
        puls    d
        std     ,x
        puls    d
        std     2,x
        puls    d
        std     4,x
        puls    d
        std     6,x
        puls    d
        NEXT
        include frame.asm
* out of routines, to a label, which sets the stack
o_goto  ldb     ,y+
gt1     ldu     5,u
        decb
        bne     gt1
        bsr     gofar
        sty     <IPSAV
        lda     ,y              there is a sets or setd: what is below its
        cmpa    #X.setd         place in the stack goes, with the files in it
        bne     gt2
        ldd     1,y
        ldd     d,u
        subd    3,y
        bra     gt3
gt2     tfr     u,d
        subd    1,y
gt3     equ     *
        std     <T2
        sts     <T1
        lbsr    closerng
        bra     nexte
o_sets  ldd     ,y++
        negd
        leas    d,u
        NEXT
o_setd  ldd     ,y++
        ldx     d,u
        ldd     ,y++
        negd
        leas    d,x
        NEXT
o_lsp   ldd     ,y++
        leax    d,u
        sts     ,x
        NEXT
* a conformant array of D bytes: copied to the stack, its slot to the copy
o_conf  leas    2,s
        tfr     d,w
        ldd     ,y++
        leax    d,u
        sty     <IPSAV
        tfr     s,d
        subr    w,d
        lblo    stkov2
        cmpd    <HLIM
        lblo    stkov2
        tfr     d,s             (first, for interrupts use the stack)
        ldy     ,x
        std     ,x
        tfr     d,x
        tfm     y+,x+
        ldy     <IPSAV
        lbra     nexte
* i, lo, hi: i - lo
o_cidx  cmpd    2,s
        lblt    badidx
        ldd     2,s
        cmpd    ,s
        lblt    badidx
        subd    ,s
        leas    4,s
        NEXT
o_mulu  muld    ,s++
        tfr     w,d
        NEXTE
o_err   ldb     ,y+
        lbra    operr

        include arith.asm
* ---------------------------------------------------- the run-time routines
* All their arguments are on the stack, the last one on top; one with a
* result leaves by NEXTE with it in D, the others by rtend
o_rt    pshs    d
        ldb     ,y+
        clra
        sty     <IPSAV
        lslb
        rola
        leax    rttab,pcr
        ldd     d,x
        jmp     d,x
* a routine of reals.asm, at its address
o_rtr   pshs    d
        ldx     ,y++
        sty     <IPSAV
        jmp     ,x
* rfix: where reals.asm finds the engine
r_rfix  leay    rfixt,pcr
        sty     <T0
        ldx     #DATA0+1
        lda     #(rfixe-rfixt)/2
rx1     ldw     ,y++
        addw    <T0
        stw     ,x
        leax    3,x
        deca
        bne     rx1
        lbra    rtend
rfixt   equ     *
        fdb     rterr-rfixt
        fdb     rtend-rfixt
        fdb     rtres-rfixt
        fdb     drop2-rfixt
        fdb     width-rfixt
        fdb     wfile-rfixt
        fdb     putc-rfixt
        fdb     digits-rfixt
        fdb     blanks-rfixt
        fdb     peek-rfixt
rfixe   equ     *
* movv(to, from, n)
r_movv  ldw     ,s
        ldy     2,s
        ldx     4,s
        tfm     y+,x+
        bra    drop6
drop10  leas    2,s
drop8   leas    2,s
drop6   leas    2,s
drop4   leas    2,s
drop2   leas    2,s
rtend   ldy     <IPSAV
        puls    d
        NEXTE
rtres   ldy     <IPSAV
        NEXTE

* init(input, output)
r_init  ldx     ,s
        stx     <OUTF
        ldd     #$0102
        std     f.path,x
        ldd     #OUTBUF
        std     f.buf,x
        clrd
        std     f.cnt,x
        lda     #FSTD+FTEXT
        sta     f.flag,x
        lda     #1
        lbsr    kind
        ldx     2,s
        ldd     #$0001
        std     f.path,x
        ldd     #INBUF
        std     f.buf,x
        lda     #1
        sta     f.last,x
        clra
        lbsr    kind
        lda     f.flag,x        never more than a line of input: the rest of
        ora     #FSTD+FTEXT+FLINE it may be for others
        sta     f.flag,x
        bra    drop4
r_done  clrb
        lbra    quit

* what waits for output goes out
flushout ldx    <OUTF
        beq     fl9
* what waits for file X, open for writing
flush   pshs    d,x,y
        ldy     f.cnt,x
        beq     fl2
        clrd
        std     f.cnt,x
        lda     f.path,x
        bne     fl0
        ldb     f.flag,x
        bitb    #FTEMP
        beq     fl0
        lbsr    create          (Y stays)
fl0     ldb     f.flag,x
        ldx     f.buf,x
        bitb    #FLINE
        beq     fl1
        SYS     I$WritLn
        bra     fl3
fl1     SYS     I$Write
fl3     bcc     fl2
        tst     <CATCH          Break is not an error if it is asked for
        lbeq    oserr
        cmpb    #3
        lbhi    oserr
fl2     puls    d,x,y
fl9     rts
* character A to file X; all registers stay
putc    pshs    d,x,u
        ldd     f.buf,x
        addd    f.cnt,x
        tfr     d,u
        lda     ,s
        sta     ,u
        ldd     f.cnt,x
        incd
        std     f.cnt,x
        tsta                    256 are waiting
        bne     pc1
        lda     ,s
        cmpa    #13
        bne     pc2
        lda     f.flag,x
        bita    #FLINE
        beq     pc2
pc1     bsr     flush
pc2     puls    d,x,u,pc

* the file FID must be open for writing: X is it
wfile   ldx     <FID
        ldb     f.mode,x
        cmpb    #2
        bne     wf1
        rts
wf1     ldb     #13
        lbra    rterr
* string WSTR of WLEN characters in a field of WWID, at least as wide
wout    pshs    u
        ldu     <WSTR
        bsr     wfile
        ldd     <WWID
        subd    <WLEN
        ble     wo2
        std     <WWID
wo1     lda     #32
        bsr     putc
        ldd     <WWID
        decd
        std     <WWID
        bne     wo1
wo2     ldd     <WLEN
        beq     wo4
wo3     lda     ,u+
        bsr     putc
        ldd     <WLEN
        decd
        std     <WLEN
        bne     wo3
wo4     puls    u,pc
* the width D must be 1 or more
width   std     <WWID
        ble     wd1
        rts
wd1     ldb     #22
        lbra    rterr
        include digits.asm
* wri(v, w, f), wrc(c, w, f), wrb(b, w, f), wrs(w, s, n, f)
r_wri   ldd     ,s
        std     <FID
        ldd     2,s
        bsr     width
        ldd     4,s
        sta     <NEG
        bpl     wi1
        negd
wi1     bsr     digits
        tst     <NEG
        bpl     wi2
        lda     #'-
        sta     ,-x
wi2     stx     <WSTR
        ldd     #NUMEND
        subd    <WSTR
        std     <WLEN
        bsr     wout
        lbra    drop6
r_wrc   ldd     ,s
        std     <FID
        ldd     2,s
        bsr     width
        leax    5,s
        stx     <WSTR
        ldd     #1
        std     <WLEN
        lbsr     wout
        lbra    drop6
r_wrb   ldd     ,s
        std     <FID
        ldd     2,s
        bsr     width
        leax    s_false,pcr
        ldd     #5
        tst     5,s
        beq     wb1
        leax    s_true,pcr
        ldd     #4
wb1     stx     <WSTR
        bsr     cut
        lbra    drop6
s_true  fcc     "True"
s_false fcc     "False"
r_wrs   ldd     ,s
        std     <FID
        ldd     6,s
        lbsr     width
        ldd     4,s
        std     <WSTR
        ldd     2,s
        bsr     cut
        lbra    drop8
* a string of D characters, cut to its field
cut     cmpd    <WWID
        bls     cut1
        ldd     <WWID
cut1    std     <WLEN
        lbra    wout
r_wln   ldd     ,s
        std     <FID
        lbsr    wfile
        lda     #13
        lbsr    putc
        lbra    drop2
r_page  ldd     ,s
        std     <FID
        lbsr    wfile
        lda     #12
        lbsr    putc
        lbra    drop2

* ---------------------------------------------------------------- the heap
* A block has its size before it, 2 bytes more than was asked for. The free
* ones are listed by address: size, next
r_new   puls    d
        bsr     alloc
        tfr     x,d
        lbra    rtres
* the same for a type with files in it: they begin as 0
r_newz  ldd     ,s
        bsr     alloc
        ldw     ,s
        clr     ,s
        pshs    x
        leay    2,s
        tfm     y,x+
        puls    d
        leas    2,s
        lbra    rtres
        include alloc.asm
r_disp  puls    x
        cmpx    #0
        bne     ds1
        ldb     #7
        lbra    rterr
ds1     bsr     free
        lbra    rtend
* dspf(p, n): files may be in it
r_dspf  ldd     2,s
        beq     ds0
        std     <T1
        addd    ,s
        std     <T2
        lbsr    closerng
ds0     leas    2,s
        bra     r_disp
        include free.asm
* ------------------------------------------------------------------- sets
* 32 bytes; element k is bit k mod 8 of byte k div 8
r_szero puls    x
        ldb     #16
        stb     <T0
        clrd
sz1     std     ,x++
        dec     <T0
        bne     sz1
        lbra    rtend
badelt  ldb     #8
        lbra    rterr
* element B of the set at X: X its byte, A its bit
bitof   pshs    b
        lsrb
        lsrb
        lsrb
        abx
        puls    b
        andb    #7
        lda     #1
bo1     decb
        bmi     bo2
        lsla
        bra     bo1
bo2     rts
r_sadd  puls    d,x             sadd(e, set): D the set
        exg     d,x
        tsta
        bne     badelt
        bsr     bitof
        ora     ,x
        sta     ,x
        lbra    rtend
r_srng  ldd     4,s             srng(a, b, set)
        cmpd    2,s
        lbgt    drop6
        tsta
        bne     badelt
        tst     2,s
        bne     badelt
sr1     ldx     ,s
        ldb     5,s
        bsr     bitof
        ora     ,x
        sta     ,x
        ldb     5,s
        inc     5,s
        cmpb    3,s
        bne     sr1
        lbra    drop6
* op(x, y, to)
r_sunn  pshs    u
        ldx     6,s
        ldy     4,s
        ldu     2,s
        lda     #16
        sta     <T0
su1     ldd     ,x++
        ord     ,y++
        std     ,u++
        dec     <T0
        bne     su1
        puls    u
        lbra    drop6
r_sint  pshs    u
        ldx     6,s
        ldy     4,s
        ldu     2,s
        lda     #16
        sta     <T0
si1     ldd     ,x++
        andd    ,y++
        std     ,u++
        dec     <T0
        bne     si1
        puls    u
        lbra    drop6
r_sdif  pshs    u
        ldx     6,s
        ldy     4,s
        ldu     2,s
        lda     #16
        sta     <T0
sd1     ldd     ,y++
        comd
        andd    ,x++
        std     ,u++
        dec     <T0
        bne     sd1
        puls    u
        lbra    drop6
r_seq   puls    x,y             seq(x, y)
        lda     #16
        sta     <T0
sq1     ldd     ,x++
        cmpd    ,y++
        bne     no
        dec     <T0
        bne     sq1
yes     ldd     #1
        lbra    rtres
no      clrd
        lbra    rtres
r_sle   puls    x,y             sle(x, y): x is Y, y is X; none of x outside y
        lda     #16
        sta     <T0
sl1     ldd     ,x++
        comd
        andd    ,y++
        bne     no
        dec     <T0
        bne     sl1
        bra     yes
r_in    puls    x               in(e, set)
        puls    d
        tsta
        bne     no
        lbsr    bitof
        anda    ,x
        bne     yes
        bra     no
r_schk  ldd     #0              schk(set, lo, hi)
sc1     std     <T1
        ldx     4,s
        bitb    #7
        bne     sc3
        lsrb                    a byte without elements is passed over
        lsrb
        lsrb
        tst     b,x
        bne     sc3
        ldd     <T1
        addd    #8
        bra     sc4
sc3     ldb     <T1+1
        lbsr    bitof
        anda    ,x
        beq     sc2
        ldd     <T1
        cmpd    2,s
        lblt    badelt
        cmpd    ,s
        lbgt    badelt
sc2     ldd     <T1
        incd
sc4     cmpd    #256
        bne     sc1
        lbra    drop6
* scmp(a, b, n): below, at or above 0
r_scmp  puls    d
        tfr     d,w
        puls    y
        puls    x
        tstw
        beq     no
sm1     lda     ,x+
        cmpa    ,y+
        bne     sm2
        decw
        bne     sm1
        lbra    no
sm2     lbhi    yes
        ldd     #-1
        lbra    rtres

* --------------------------------------------------- files, and reading
notread ldb     #14
        lbra    rterr
pastend ldb     #15
        lbra    rterr
* the kind of device on path A, into the flags of file X
kind    pshs    x,y,u
        clrb                    SS.Opt
        ldx     #WORK
        SYS     I$GetStt
        puls    x,y,u
        bcs     kd1
        ldb     WORK
        cmpb    #1              a disk
        beq     kd9
        tstb
        bne     kd1
        ldb     #FLINE+FTTY
        bra     kd2
kd1     ldb     #FLINE
kd2     orb     f.flag,x
        stb     f.flag,x
kd9     rts

* f^ of file X there, unless it is the end
fill    ldb     f.mode,x
        cmpb    #1
        bne     notread
        ldb     f.state,x
        beq     fi1
        rts
fi1     ldb     f.flag,x
        bitb    #FTEXT
        beq     fitype
        ldd     f.cnt,x
        bne     fi2
        bsr    refill
        bcs     fiend
        ldd     f.cnt,x
fi2     decd
        std     f.cnt,x
        pshs    u
        ldu     f.ptr,x
        ldb     ,u+
        stu     f.ptr,x
        puls    u
        cmpb    #13
        beq     filine
        clra
        std     f.elt,x
        clrb
        std     f.eoln,x        and f.last
        inc     f.state,x
        rts
filine  ldd     #32             a line's end reads as a blank
        std     f.elt,x
        ldd     #$0101
        std     f.eoln,x
        inc     f.state,x
        rts
fiend   tst     f.last,x        the last line gets an end if it has none
        beq     filine
fiend2  lda     #2
        sta     f.state,x
        rts
fitype  pshs    y,u
        leau    f.elt,x
        ldd     f.size,x
        cmpd    #1              one byte: a word's low one
        bne     ft0
        clr     ,u+
ft0     std     <T2             bytes to come
ft1     ldd     f.cnt,x
        bne     ft2
        bsr     refill
        bcs     ft9
        ldd     f.cnt,x
ft2     cmpd    <T2
        bls     ft3
        ldd     <T2
ft3     std     <T1
        ldy     f.ptr,x
        tfr     d,w
        tfm     y+,u+
        sty     f.ptr,x
        ldd     f.cnt,x
        subd    <T1
        std     f.cnt,x
        ldd     <T2
        subd    <T1
        std     <T2
        bne     ft1
        inc     f.state,x
        puls    y,u,pc
ft9     bsr     fiend2
        puls    y,u,pc

* the buffer of file X filled again; carry: there is no more
refill  lda     f.flag,x
        bita    #FEND
        bne     rf9
        bita    #FTTY
        beq     rf1
        pshs    x               a question is seen before it is answered
        lbsr    flushout
        puls    x
rf1     pshs    x,y
        lda     f.path,x
        ldb     f.flag,x
        ldx     f.buf,x
        ldy     #256
        bitb    #FLINE
        beq     rf2
        SYS     I$ReadLn
        bra     rf3
rf2     SYS     I$Read
rf3     tfr     y,w
        puls    x,y
        bcs     rf8
        stw     f.cnt,x
        beq     rf9
        ldd     f.buf,x
        std     f.ptr,x
        andcc   #$FE
        rts
rf8     cmpb    #211            the end
        lbne    oserr
rf9     lda     f.flag,x
        ora     #FEND
        sta     f.flag,x
        clrd
        std     f.cnt,x
        orcc    #1
        rts

* fbuf(f): f^'s address
r_fbuf  ldx     ,s
        lda     f.mode,x
        beq     fb2
        deca
        beq     fb1
        sta     f.last,x        being given a value
        bra     fb2
fb1     lbsr    fill
fb2     puls    d
        addd    #f.elt
        lbra    rtres
r_eof   puls    x
        lda     f.mode,x
        cmpa    #2
        beq     eo1
        lbsr    fill
        lda     f.state,x
        cmpa    #2
        beq     eo1
        clrd
        lbra    rtres
eo1     ldd     #1
        lbra    rtres
* file X's f^ must be there
there   lbsr    fill
        lda     f.state,x
        cmpa    #2
        lbeq    pastend
        rts
r_eoln  puls    x
        bsr     there
        ldb     f.eoln,x
        clra
        lbra    rtres
r_get   ldx     ,s
        bsr     there
        clr     f.state,x
        lbra    drop2
r_rdc   puls    x
        bsr     there
        clr     f.state,x
        ldd     f.elt,x
        lbra    rtres
r_rdln  ldx     ,s
rl1     bsr     there
        clr     f.state,x
        tst     f.eoln,x
        beq     rl1
        lbra    drop2
* the next character of X's line in A, 0 at its end
peek    lbsr    fill
        lda     f.state,x
        cmpa    #1
        bne     pk0
        tst     f.eoln,x
        bne     pk0
        lda     f.elt+1,x
        rts
pk0     clra
        rts
* past blanks and line ends
blanks  bsr    there
        lda     f.elt+1,x
        cmpa    #32
        bne     bl9
        clr     f.state,x
        bra     blanks
bl9     rts
r_rdi   puls    x
        bsr     blanks
        clrd
        std     <T0
        sta     <NEG
        sta     <ANY
        lda     f.elt+1,x
        cmpa    #'+
        beq     ri1
        cmpa    #'-
        bne     ri2
        inc     <NEG
ri1     clr     f.state,x
ri2     bsr     peek
        suba    #'0
        cmpa    #10
        bhs     ri5
        inc     <ANY
        pshs    a
        ldd     <T0
        muld    #10
        cmpd    #0
        bne     toobig
        puls    b
        addr    d,w             (A is 0)
        bcs     toobig
        cmpw    #32767
        bls     ri3
        cmpw    #32768
        bne     toobig
        tst     <NEG
        beq     toobig
ri3     stw     <T0
        clr     <ANY
        inc     <ANY
        clr     f.state,x
        bra     ri2
toobig  ldb     #18
        lbra    rterr
ri5     tst     <ANY
        beq     nodigit
        ldd     <T0
        tst     <NEG
        beq     ri6
        negd
ri6     lbra    rtres
nodigit ldb     #17
        lbra    rterr
r_put   ldx     ,s
        lda     f.mode,x
        cmpa    #2
        lbne    wf1
        tst     f.last,x
        bne     pu1
        ldb     #21
        lbra    rterr
pu1     clr     f.last,x
        lda     f.flag,x
        bita    #FTEXT
        beq     pu2
        lda     f.elt+1,x
        lbsr    putc
        lbra    drop2
pu2     pshs    u
        leau    f.elt,x
        ldy     f.size,x
        beq     pu4
        cmpy    #1              one byte: a word's low one
        bne     pu3
        leau    1,u
pu3     lda     ,u+
        lbsr    putc
        leay    -1,y
        bne     pu3
pu4     puls    u
        lbra    drop2

* files in a routine's variables, made and gone: (address, n)
r_finit ldw     ,s
        ldx     2,s
        clr     ,-s
        tfm     s,x+
        leas    1,s
        lbra    drop4
r_fcls  ldd     2,s
        std     <T1
        addd    ,s
        std     <T2
        lbsr    closerng
        lbra    drop4
* fbind(f, k): parameter k names it
r_fbind ldd     ,s
        ldx     2,s
        stb     f.arg,x
        lbra    drop4
* fname(s, n, f): the string names it
r_fname pshs    u
        ldx     2,s
        bsr    unname
        ldd     4,s
        ldu     6,s
        leay    d,u             Y: the end, blanks dropped
fn1     cmpd    #0
        lbeq    cannot
        decd
        lda     ,-y
        cmpa    #32
        bne     fn2
        tfr     y,d
        subr    u,d
        bra     fn1
fn2     leay    1,y
        tfr     y,d
        subr    u,d
        pshs    d,x
        incd
        lbsr    alloc
        pulsw
        puls    y               the file
        stx     f.name,y
        lda     #$FF
        sta     f.arg,y
        tfm     u+,x+
        lda     #13
        sta     ,x
        puls    u
        lbra    drop6
unname  lda     f.arg,x
        cmpa    #$FF
        bne     un9
        clr     f.arg,x
        pshs    x
        ldx     f.name,x
        lbsr    free
        puls    x
un9     rts

* reset, rewrite(f, element's size, is it text)
r_reset clra
        bra     op0
r_rwrt  lda     #1
op0     sta     <WR
        pshs    u
        ldx     6,s
        ldb     f.flag,x
        bitb    #FSTD
        beq     op1
        lda     f.arg,x         unless it has been given a name
        beq     op0a
        ldb     f.mode,x
        cmpb    #2
        bne     op1
        lbsr    flush
        bra     op1
op0a    equ     *
        lda     f.mode,x        input and output: nothing is taken back
        deca
        cmpa    <WR
        lbeq    op9
        lda     <WR
        lbeq    notread
        ldb     #13
        lbra    rterr
op1     lda     f.arg,x
        lbeq     temp
        ldu     f.name,x
        cmpa    #$FF
        beq     named
        ldu     #PARMS          word A after the program's name
op2     ldb     ,u+
        cmpb    #13
        beq     temp            there is none: a temporary file
        cmpb    #32
        bne     op2
op3     ldb     ,u+
        cmpb    #32
        beq     op3
        leau    -1,u
        cmpb    #13
        beq     temp
        deca
        bne     op2
* the file named by U
named   lbsr    closef
        ldx     6,s
        lbsr    unlist
        tfr     u,x
        lda     #1
        tst     <WR
        beq     nm2
        lda     #2
        ldb     #$0B            the owner's to read and write, others' to read
        SYS     I$Create
        lbcc    op5
        cmpb    #218            there is one: emptied
        lbne    cannot
        tfr     u,x
        lda     #2
        SYS     I$Open
        lbcs    cannot
        pshs    a
        bsr     empty
        puls    a
        lbra    op5
nm2     bsr     inexec
        SYS     I$Open
        lbcs    cannot
        lbra    op5
        include inexec.asm
* path A's file, positioned at 0, gets size 0. (It must be at 0 first:
* RBF can lose track of its sector otherwise)
empty   pshs    x,u
        ldx     #0
        ldu     #0
        SYS     I$Seek
        ldb     #2              SS.Size
        SYS     I$SetStt
        puls    x,u,pc
* a temporary file: X
temp    ldb     f.flag,x
        bitb    #FOPEN
        bne     tm0
        tst     <WR
        bne     tm4
        ldb     #24
        lbra    rterr
tm4     clr     f.path,x
        clr     f.flag,x
        ldb     #FTEMP+FOPEN
        lbra     op5b
tm0     andb    #255-FEND
        stb     f.flag,x
        lda     f.path,x
        bne     tm1
        tst     <WR             still in its buffer
        lbne     op7
        orb     #FEND
        stb     f.flag,x
        ldd     f.cnt,x
        ldw     f.buf,x
        dec     f.mode,x
        bne     tm5
        addd    f.ptr,x         read before: what has been, too
        subr    w,d
tm5     stw     f.ptr,x
        lbra     op7m
tm1     tst     <WR
        beq     tm2
        bsr     empty
        lbra     op7
tm2     lda     f.mode,x
        cmpa    #2
        bne     tm3
        lbsr    flush
tm3     pshs    x
        lda     f.path,x
        ldx     #0
        ldu     #0
        SYS     I$Seek
        lbcs    oserr
        puls    x
        lbra     op7
* temporary file X goes to the disk
create  pshs    x
cr0     inc     <TMPNO
        lda     <TMPNO
        bsr     tname
        lda     #3
        ldb     #3
        SYS     I$Create
        bcc     cr3
        cmpb    #218
        beq     cr0
cannot  ldb     #16
        lbra    rterr
cr3     puls    x
        sta     f.path,x
        ldb     <TMPNO
        stb     f.tmp,x
        rts
* X: the name of temporary file A, p7t, the process and A in hex
tname   pshs    a,y
        SYS     F$ID
        pshs    a
        ldx     #TNAME
        ldd     #$7037
        std     ,x++
        lda     #'t
        sta     ,x+
        puls    a
        bsr     hex
        lda     ,s
        bsr     hex
        lda     #13
        sta     ,x
        ldx     #TNAME
        puls    a,y,pc
hex     pshs    a
        lsra
        lsra
        lsra
        lsra
        bsr     hex1
        puls    a
        anda    #15
hex1    adda    #'0
        cmpa    #'9
        bls     hex2
        adda    #39
hex2    sta     ,x+
        rts
* it is open, on path A
op5     ldx     6,s
        clr     f.flag,x
        sta     f.path,x
        lbsr    kind
        ldb     #FOPEN
op5b    orb     f.flag,x
        stb     f.flag,x
        ldd     <OPENL
        std     f.next,x
        stx     <OPENL
        ldd     f.buf,x
        bne     op7
        tfr     x,y
        ldd     #256
        lbsr    alloc
        stx     f.buf,y
        tfr     y,x
* and ready, as it is after every reset and rewrite
op7     clrd
op7m    std     f.cnt,x
        clra
        sta     f.state,x
        sta     f.eoln,x
        ldd     4,s
        std     f.size,x
        ldb     f.flag,x
        andb    #255-FTEXT
        tst     3,s
        beq     op8
        orb     #FTEXT
op8     stb     f.flag,x
        lda     <WR
        inca
        sta     f.mode,x
        lda     <WR
        eora    #1
        sta     f.last,x
op9     puls    u
        lbra    drop6

* close file X, if it is open; X, Y and U stay
closef  lda     f.flag,x
        bita    #FOPEN
        beq     cl9
        ldb     f.path,x
        beq     cl2             a temporary one, never on the disk
        ldb     f.mode,x
        cmpb    #2
        bne     cl1
        lbsr    flush
cl1     lda     f.path,x
        SYS     I$Close
cl2     lda     f.flag,x
        anda    #255-FOPEN
        sta     f.flag,x
        clr     f.mode,x
        tst     f.path,x
        beq     cl9
        bita    #FTEMP
        beq     cl9
        pshs    x
        lda     f.tmp,x
        lbsr     tname
        SYS     I$Delete
        puls    x
cl9     rts
* X is not among the open files any more
unlist  pshs    y
        ldy     #OPENL-f.next
ul1     cmpx    f.next,y
        beq     ul2
        ldy     f.next,y
        bne     ul1
        puls    y,pc
ul2     ldd     f.next,x
        std     f.next,y
        puls    y,pc
* at the end: every file closed. An entry goes first, so an error in here
* does not come back to it
closeall ldx    <OPENL
        lbeq    flushout
        ldd     f.next,x
        std     <OPENL
        bsr     closef
        bra     closeall
* storage from T1 up to T2 is about to be something else: the files in it
* are closed, and what they had is free
closerng pshs   y,u
        ldy     #OPENL-f.next
cr1     ldx     f.next,y
        beq     cr9
        cmpx    <T1
        blo     cr2
        cmpx    <T2
        bhs     cr2
        ldd     f.next,x
        std     f.next,y
        lbsr    closef
        lbsr    unname
        pshs    x
        ldx     f.buf,x
        lbsr    free
        puls    x
        clrd
        std     f.buf,x
        bra     cr1
cr2     tfr     x,y
        bra     cr1
cr9     puls    y,u,pc

* pack and unpack: (from, to, n, size there, size here)
r_pack  pshs    u
        ldy     10,s
        ldu     8,s
        ldx     6,s
        beq     pa9
        ldd     4,s
        cmpd    2,s
        bne     pa2
pa1     ldw     4,s
        tfm     y+,u+
        leax    -1,x
        bne     pa1
        bra     pa9
pa2     cmpd    #1
        beq     pa4
pa3     ldd     ,y++            words to bytes
        stb     ,u+
        leax    -1,x
        bne     pa3
        bra     pa9
pa4     ldb     ,y+             bytes to words
        clra
        std     ,u++
        leax    -1,x
        bne     pa4
pa9     puls    u
        lbra    drop10

* ------------------------------------------ memory outside the 64K, a child
* blknew(n): the number of the first of n new blocks, or 0
r_blknew puls   d
        SYS     F$AllRAM
        bcc     bn1
        clrd
bn1     lbra    rtres
* blkfree(block, n)
r_blkfree ldb   1,s
        ldx     2,s
        SYS     F$DelRAM
        lbra    drop4
* blkget(block, place in it, var buffer, index there, n), and blkput the other way
r_blkget bsr    stmap
        beq     bg9
        tfm     u+,x+
bg9     ldu     <T0
        leas    10,s
        lbra    rtend
r_blkput bsr    stmap
        beq     bg9
        tfm     x+,u+
        bra     bg9
* the block at 10,s here: its address and the place's in U, the buffer's in X, n in W (and Z);
* T0: what U was. It takes the window whose turn it is, but not that of the page that we
* are in, and keeps it, as page STORE
stmap   stu     <T0
        ldx     #WINS
        ldb     <NWIN
        decb
        bne     bw0
        inc     <NWIN           a small program with one window: one more
        leax    3,x
        pshs    x
        bra     bw8
bw0     incb
bw1     lda     ,x
        cmpa    #STORE
        beq     bw5
        leax    3,x
        decb
        bne     bw1
        ldb     <VICT
bw3     incb
        cmpb    <NWIN
        blo     bw4
        clrb
bw4     ldx     #WINS
        abx
        abx
        abx
        lda     ,x
        cmpa    <PAGE
        beq     bw3
        stb     <VICT
        bra     bw6
bw5     ldd     10,s
        cmpd    <STB
        beq     bw7
bw6     ldu     1,x
        pshs    x
        ldb     #1
        SYS     F$ClrBlk
bw8     ldx     12,s
        stx     <STB
        ldb     #1
        SYS     F$MapBlk
        lbcs    oserr
        puls    x
        lda     #STORE
        sta     ,x
        stu     1,x
bw7     ldu     1,x
        ldd     8,s
        leau    d,u
        ldd     6,s
        addd    4,s
        tfr     d,x
        ldw     2,s
        rts
* runit(var line): a program, a blank and its parameters, up to a CR. Its status, or below 0
* if it could not start
r_runit lbsr    flushout
        pshs    u
        ldx     2,s
        leau    ,x
ru1     lda     ,u+
        cmpa    #32
        bne     ru1
        leay    ,u              the parameters: U, and Y bytes
ru2     lda     ,y+
        cmpa    #13
        bne     ru2
        subr    u,y
        clr     <CHSIG          (before: its signal can be here before we go on)
        lda     #$11
        clrb
        SYS     F$Fork
        bcs     ru8
        sta     <CHILD
        bra     ru4
ru8     clra                    an error: below 0
        negd
        bra     ru9
* until it ends: its status; or it pauses: 1000
ru4     tst     <CHSIG
        bne     ru6
        tst     <SIGNO
        bne     ru7
ru5     SYS     F$Wait
        bcs     ru8
        cmpa    <CHILD
        bne     ru4             only a signal
        clr     <CHILD
        clra
        bra     ru9
ru7     ldb     <SIGNO          Break goes to the child if it came here
        clr     <SIGNO
        lda     <CHILD
        SYS     F$Send
        bra     ru4
ru6     ldd     #1000
ru9     puls    u
        leas    2,s
        lbra    rtres
* goon(0): the child goes on: as runit
r_goon  pshs    u
        clr     <CHSIG
        lda     <CHILD
        ldb     #128
        SYS     F$Send
        bra     ru4
* myid: this process
r_myid  pshs    y
        SYS     F$ID
        puls    y
        tfr     a,b
        clra
        lbra    rtres

* osio(what, path, var buffer, index there, n): the system call what, I$Read and the like: how
* many bytes; an error is below 0, and does not end the program
r_osio  lbsr    flushout
        ldd     #$103F
        std     <SCALL
        lda     9,s
        ldb     #$39            rts
        std     <SCALL+2
        ldd     4,s
        addd    2,s
        tfr     d,x
        ldy     ,s
        lda     7,s
        jsr     SCALL
        bcs     oi1
        tfr     y,d
        bra     oi2
oi1     clra
        negd
oi2     leas    10,s
        lbra    rtres
* fopen(how, var name, index there): a path to read from it, 0, or to write it anew, 1; an
* error is below 0
r_fopen puls    d
        addd    ,s++
        tfr     d,x
        puls    d
        pshs    u
        tstb
        bne     fo1
        lbsr    inexec
        SYS     I$Open
        bra     fo3
fo1     pshs    x
        lda     #2
        ldb     #$0B
        SYS     I$Create
        puls    x
        bcc     fo4
        cmpb    #218
        bne     fo5
        lda     #2
        SYS     I$Open
        bcs     fo5
        pshs    a
        lbsr    empty
        puls    a
        bra     fo4
fo3     bcs     fo5
fo4     tfr     a,b
        clra
        bra     fo6
fo5     clra
        negd
fo6     puls    u
        lbra    rtres
* breaks: from now on a signal does not end the program. Which one came, or 0
r_breaks ldb    <SIGNO
        clr     <SIGNO
        lda     #1
        sta     <CATCH
        clra
        lbra    rtres
* stkleft: how many bytes the stack has left
r_stkleft tfr   s,d
        subd    <HLIM
        lbra    rtres
* cmdline(var into, index there): what the program was started with, 80 characters
r_cmdline pshs  u
        ldd     2,s
        addd    4,s
        tfr     d,x
        ldu     #PARMS
        ldw     #80
        tfm     u+,x+
        puls    u
        lbra    drop4

        include tables.inc
        emod
eom     equ     *
        end

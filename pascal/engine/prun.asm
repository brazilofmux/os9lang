* prun: runs p7's P-code under NitrOS-9 Level 2 on a 6309
*   prun file [parameters]
* docs/pcode.md describes the machine and the file. In short:
*   D  the top of the evaluation stack      S  the rest of it
*   Y  the next instruction                 U  the frame
*   E  always 1, the page of the jump table; W is an instruction's address
* The program's data is at 0, as Level 2 has it. The P-code is in blocks of
* its own, up to MAXWIN of them mapped at a time.
        include defs.asm

        mod     eom,name,$11,$81,start,MEMORY
name    fcs     /prun/
        fcb     1

* ---------------------------------------------------------------- starting
start   sty     <STOP
        stx     <T2
        clr     <HAVE
        clr     <TMPNO
        ldb     #26
        stb     <RERR
        ldd     #0
        std     <OUTF
        std     <OPENL
        cmpu    #0              only Level 2 puts the data at 0
        lbne    badmem
        ldx     <T2
        ldu     #PARMS          keep the command line
        ldb     #127
st1     lda     ,x+
        sta     ,u+
        cmpa    #13
        beq     st2
        decb
        bne     st1
        lda     #13
        sta     ,u
st2     lds     <STOP           (not before: the line was up there, and an
*                               interrupt uses the stack)
        lbsr    openpc
        lbcs    oserr
        pshs    a
        ldx     #WORK
        ldy     #22
        SYS     I$Read
        lbcs    oserr
        ldd     WORK
        cmpd    #$7037          p7P3
        lbne    badfile
        ldd     WORK+2
        cmpd    #$5033
        lbne    badfile
        ldd     WORK+8          the end of static storage
        std     <HTOP
        addd    #256
        std     <HLIM
        ldd     #0
        std     <FREEL
        ldd     WORK+8          room for the heap and the stack: STKBIG if
        addd    #STKBIG         that is not beyond MEMBIG, and at least what
        bcs     st2a            the file says that it needs
        cmpd    #MEMBIG
        bls     st2c
st2a    ldd     #MEMBIG
st2c    cmpd    WORK+20
        bhs     st2b
        ldd     WORK+20
st2b    addd    #$1FFF          the rest of the last block is free
        bcs     st2d
        clrb
        anda    #$E0
        bra     st2e
st2d    ldd     WORK+20
st2e    cmpd    <STOP
        bls     st3
        SYS     F$Mem           more memory than we were given
        lbcs    oserr
        lda     ,s
        sty     <STOP
        lds     <STOP
        pshs    a
st3     lda     ,s
        ldx     WORK+4          the static data
        ldy     WORK+6
        beq     st4
        SYS     I$Read
        lbcs    oserr
st4     ldd     WORK+4          and the storage after it, cleared
        addd    WORK+6
        tfr     d,x
        ldd     WORK+8
        subd    WORK+4
        subd    WORK+6
        tfr     d,w
        clr     ,-s
        tfm     s,x+
        leas    1,s
* the code
        ldb     WORK+10
        stb     <PAGES
        SYS     F$AllRAM
        lbcs    oserr
        std     <CODE
        inc     <HAVE
        leax    sig,pcr
        ldu     #0
        SYS     F$Icpt
        clra
st5     pshs    a
        lbsr    mapblk          page A: at U
        lbcs    oserr
        lda     1,s
        leax    ,u
        ldy     #PGSIZE
        SYS     I$Read
        lbcs    oserr
        ldb     #1
        SYS     F$ClrBlk
        puls    a
        inca
        cmpa    <PAGES
        bne     st5
        puls    a
        SYS     I$Close
* as many windows as there are pages and room
        clr     <NWIN
        clr     <VICT
        ldx     #WINS
st6     lda     <NWIN
        cmpa    <PAGES
        beq     st7
        cmpa    #MAXWIN
        beq     st7
        pshs    x
        bsr    mapblk
        puls    x
        bcs     st7
        lda     <NWIN
        sta     ,x+
        stu     ,x++
        inc     <NWIN
        bra     st6
st7     tst     <NWIN
        lbeq    badmem
* the jump table
        leax    optab,pcr
        tfr     x,d
        std     <T0
        ldu     #TAB
        ldb     #OPS
        pshs    b
st8     ldd     ,x++
        addd    <T0
        std     ,u++
        dec     ,s
        bne     st8
        leas    1,s
* the program
        lda     #$FF
        sta     <PAGE
        lda     WORK+11
        bsr    setpage
        ldy     <WBASE
        ldd     WORK+12
        leay    d,y
        leau    ,s
        ldd     ,y++
        negd
        leas    d,s
        NEXTE

* open the P-code file, whose name starts the command line: path A
openpc  ldx     #PARMS
        lbsr    inexec
        SYS     I$Open
        rts

* map page A of the code: its address in U
mapblk  tfr     a,b
        clra
        addd    <CODE
        tfr     d,x
        ldb     #1
        SYS     F$MapBlk
        rts

* make page A the current one; X, Y, U and B stay
setpage cmpa    <PAGE
        beq     sp9
        pshs    b,x,y,u
        ldx     #WINS
        ldb     <NWIN
sp1     cmpa    ,x
        beq     sp3
        leax    3,x
        decb
        bne     sp1
* not there: in place of the window whose turn it is, but not of the page that
* we are in: a call soon returns to it
        ldb     <VICT
sp2a    incb
        cmpb    <NWIN
        blo     sp2
        clrb
sp2     ldx     #WINS
        abx
        abx
        abx
        ldf     <PAGE
        cmpf    ,x
        bne     sp2b
        lde     <NWIN           (unless there is no other)
        dece
        bne     sp2a
sp2b    stb     <VICT
        ldu     1,x
        pshs    a,x
        ldb     #1
        SYS     F$ClrBlk
        lda     ,s
        bsr    mapblk
        lbcs    oserr
        puls    a,x
        sta     ,x
        stu     1,x
        lde     #TAB/256        in case the system kept only D
sp3     sta     <PAGE
        ldx     1,x
        stx     <WBASE
        ldd     #3
        subr    x,d
        std     <RBASE
        puls    b,x,y,u
sp9     rts

* ------------------------------------------------------- the instructions
o_c0    pshs    d
        clrd
        NEXT
o_c1    pshs    d
        ldd     #1
        NEXT
o_conb  pshs    d
        ldb     ,y+
        clra
        NEXT
o_conw  pshs    d
        ldd     ,y++
        NEXT
o_ldl   pshs    d
        ldf     ,y+
        ldd     f,u
        NEXT
o_ldlw  pshs    d
        ldd     ,y++
        ldd     d,u
        NEXT
o_stl   ldf     ,y+
        std     f,u
        puls    d
        NEXT
o_stlw  ldw     ,y++
        std     w,u
        puls    d
        NEXTE
o_lal   pshs    d
        ldf     ,y+
        leax    f,u
        tfr     x,d
        NEXT
o_lalw  ldx     ,y++
        pshs    d
        tfr     u,d
        leax    d,x
        tfr     x,d
        NEXT
o_ldi   tfr     d,x
        ldd     ,x
        NEXT
o_ldo   tfr     d,x
        ldb     ,y+
        abx
        ldd     ,x
        NEXT
o_sti   std     [,s++]
        puls    d
        NEXT
o_sto   puls    x
        tfr     d,w
        ldb     ,y+
        abx
        stw     ,x
        puls    d
        NEXTE
o_ldib  tfr     d,x
        ldb     ,x
        clra
        NEXT
o_stib  stb     [,s++]
        puls    d
        NEXT
o_ldg   pshs    d
        ldd     [,y++]
        NEXT
o_stg   std     [,y++]
        puls    d
        NEXT
o_ldx   pshs    d
        bsr    link
        ldd     ,y++
        ldd     d,x
        NEXT
o_stx   bsr     link
        ldw     ,y++
        std     w,x
        puls    d
        NEXTE
o_lax   pshs    d
        bsr     link
        ldd     ,y++
        leax    d,x
        tfr     x,d
        NEXT
* X: the frame as many static links up as the next byte says; D stays
link    ldf     ,y+
        ldx     5,u
        decf
        beq     lk9
lk1     ldx     5,x
        decf
        bne     lk1
lk9     rts
o_adiw  addd    ,y++
        lbvs    ovf
        NEXT
o_adpw  addd    ,y++
        NEXT
o_adu   ldw     ,y++
        addw    ,s
        stw     ,s
        NEXTE
o_addp  addd    ,s++
        NEXT
badidx1 lbra    badidx
o_idx1  subd    ,y++
        cmpd    ,y++
        bhs     badidx1
        NEXT
o_idx2  subd    ,y++
        cmpd    ,y++
        bhs     badidx1
        lsld
        NEXT
* the same, and the address of the element: the array's is given
o_ixg1  subd    ,y++
        cmpd    ,y++
        bhs     badidx1
        addd    ,y++
        NEXT
o_ixg2  subd    ,y++
        cmpd    ,y++
        bhs     badidx1
        lsld
        addd    ,y++
        NEXT
* add the address of a variable further out, or here
o_adx   bsr     link
        ldw     ,y++
        leax    w,x
        leax    d,x
        tfr     x,d
        NEXTE
o_adl   ldw     ,y++
        leax    w,u
        leax    d,x
        tfr     x,d
        NEXTE
o_ldag  tfr     d,x             what is this far from an address
        ldw     ,y++
        ldd     w,x
        NEXTE
o_stic  tfr     d,x             store a constant there
        ldd     ,y++
        ldw     ,y++
        stw     d,x
        puls    d
        NEXTE
o_sil   ldf     ,y+             and in a variable
        leax    f,u
        ldw     ,y++
        stw     ,x
        NEXTE
o_sig   ldx     ,y++
        ldw     ,y++
        stw     ,x
        NEXTE
o_mvl   ldf     ,y+             from one to another
        ldx     f,u
        ldf     ,y+
        stx     f,u
        NEXT
o_mvg   ldx     [,y++]
        stx     [,y++]
        NEXT
o_tel   ldf     ,y+             store and keep
        std     f,u
        NEXT
o_teg   std     [,y++]
        NEXT
o_incl  ldf     ,y+             a constant added to a variable
        leax    f,u
        bra     inc1
o_incg  ldx     ,y++
inc1    ldw     ,x
        addw    ,y++
        lbvs    ovf
        stw     ,x
        NEXTE
o_addl  ldf     ,y+             a variable added to the top
        addd    f,u
        lbvs    ovf
        NEXT
o_subl  ldf     ,y+
        subd    f,u
        lbvs    ovf
        NEXT
o_addg  addd    [,y++]
        lbvs    ovf
        NEXT
o_subg  subd    [,y++]
        lbvs    ovf
        NEXT
o_idxn  subd    ,y++
        tsta
        lbne    badidx
        cmpb    ,y+
        lbhs    badidx
        lda     ,y+
        mul
        NEXT
o_idxw  subd    ,y++
        cmpd    ,y++
        lbhs    badidx
        muld    ,y++
        tfr     w,d
        NEXTE
o_chk   cmpd    ,y++
        lblt    badval
        cmpd    ,y++
        lbgt    badval
        NEXT
o_chk2  cmpd    ,y
        lblt    badval
        cmpd    2,y
        lbgt    badval
        pshs    d
        ldd     2,s
        cmpd    ,y++
        lblt    badval
        cmpd    ,y++
        lbgt    badval
        puls    d
        NEXT
o_nil   cmpd    #0
        lbeq    badnil
        NEXT
o_mov   tfr     d,x
        puls    d
        ldw     ,y++
        tfm     x+,d+
        puls    d
        NEXTE

* jumps: from the operand's own address
o_jmp   ldf     ,y
        leay    f,y
        NEXT
o_jmpw  ldw     ,y
        leay    w,y
        NEXTE
* compare two, or one with a constant; on if it is so, a jump if not
o_jeq    cmpd    ,s++
        beq     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jne    cmpd    ,s++
        bne     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jlt    cmpd    ,s++
        bgt     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jle    cmpd    ,s++
        bge     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jgt    cmpd    ,s++
        blt     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jge    cmpd    ,s++
        ble     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
jskip   leay    2,y
        puls    d
        NEXT
o_jieq   cmpd    ,y++
        beq     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jine   cmpd    ,y++
        bne     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jilt   cmpd    ,y++
        blt     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jile   cmpd    ,y++
        ble     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jigt   cmpd    ,y++
        bgt     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jige   cmpd    ,y++
        bge     jskip
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jf    tstb
        beq     jshort
        leay    1,y
        puls    d
        NEXT
jshort  ldf     ,y
        leay    f,y
        puls    d
        NEXT
o_jfw   tstb
        beq     jlong
        leay    2,y
        puls    d
        NEXT
jlong   ldd     ,y
        leay    d,y
        puls    d
        NEXT
o_jfk   tstb
        lbeq     o_jmp
        leay    1,y
        puls    d
        NEXT
o_jfkw  tstb
        lbeq     o_jmpw
        leay    2,y
        puls    d
        NEXT
o_jtk   tstb
        lbne     o_jmp
        leay    1,y
        puls    d
        NEXT
o_jtkw  tstb
        lbne     o_jmpw
        leay    2,y
        puls    d
        NEXT
* a for's first and last values: go on, or drop both and jump
o_forup cmpd    ,s
        blt     fskip
        leay    2,y
        NEXT
o_fordn cmpd    ,s
        bgt     fskip
        leay    2,y
        NEXT
fskip   leas    2,s
        bra     jlong
o_caseqw cmpd   ,y++
        lbeq     o_jmpw
        leay    2,y
        NEXT
* the address of a string that is here in the code. The page stays while
* what comes next uses it
o_lac   pshs    d
        clra
        ldb     ,y+
        tfr     y,x
        leay    d,y
        tfr     x,d
        NEXT
* a for's end: x and its last value; unless they are equal, on by one and
* round again
o_nxtulw ldw    ,y++
        leax    w,u
        bra     nxup
o_nxtug ldx     ,y++
nxup    ldw     ,y++
        ldw     w,u
        cmpw    ,x
        beq     nxlend
        ldw     ,x
        incw
nxlgo   stw     ,x
        ldw     ,y
        leay    w,y
        NEXTE
nxlend  leay    2,y
        NEXTE
o_nxtdlw ldw    ,y++
        leax    w,u
        bra     nxdn
o_nxtdg ldx     ,y++
nxdn    ldw     ,y++
        ldw     w,u
        cmpw    ,x
        beq     nxlend
        ldw     ,x
        decw
        bra     nxlgo

* calls. A frame, from U up: the caller's U, its page, where to go on in
* it, the static link; then the arguments
o_callx pshs    d
        lbsr    link
        bra     call2
o_call  pshs    d
        tfr     u,x
call2   pshs    x
        ldd     <RBASE
        addr    y,d
        pshs    d
        ldb     <PAGE
        pshs    b
        pshs    u
        cmpb    ,y+
        bne     callf
        ldx     ,y
callg   ldy     <WBASE
        addr    x,y
        leau    ,s
        tfr     s,d
        subd    ,y++            the frame
        blo     stkovf
        cmpd    <HLIM
        blo     stkovf
        tfr     d,s
        NEXT
callf   lda     -1,y
        ldx     ,y
callh   lbsr    setpage
        bra     callg
* the procedure whose descriptor is under its static link
o_calli puls    x
        pshs    d
        ldd     <RBASE
        leay    -3,y
        addr    y,d
        pshs    d
        ldb     <PAGE
        pshs    b
        pshs    u
        lda     ,x
        ldx     1,x
        bra     callh
stkovf  leay    1,y             in its first instruction
        sty     <IPSAV
stkov2  ldb     #25             (there are 256 bytes under S)
        lbra    rterr
o_ret   ldf     ,y+
        leas    ,u
        puls    u
        puls    a,y             the page and the place
        cmpa    <PAGE
        bne     rt8
rt7     ldd     <WBASE
        leay    d,y
        leas    2,s
        leas    f,s
        puls    d
        NEXT
rt8     stf     <T0
        lbsr    setpage
        ldf     <T0
        bra     rt7
o_retf  ldf     ,y+
        ldx     -8,u
        leas    ,u
        puls    u
        puls    a,y
        cmpa    <PAGE
        bne     rf8a
rf7a    ldd     <WBASE
        leay    d,y
        leas    2,s
        leas    f,s
        tfr     x,d
        NEXT
rf8a    stf     <T0
        lbsr    setpage
        ldf     <T0
        bra     rf7a
o_retw  ldd     ,y++
ret2    std     <T1
        lbsr     unframe
        puls    d
        NEXT
o_retfw ldd     ,y++
retf2   std     <T1
        ldd     -8,u
        std     <T2
        lbsr     unframe
        ldd     <T2
        NEXT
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
unframe puls    x               our own return
        stx     <T0
        leas    ,u
        puls    u
        puls    a,x             the page and the place
        leas    2,s
        cmpa    <PAGE
        beq     unf1
        lbsr    setpage
unf1    ldy     <WBASE
        addr    x,y
        ldd     <T1
        leas    d,s
        jmp     [T0]
* on to a place in another page: a routine of several pages
gofar   lda     ,y+
        ldx     ,y
        lbsr    setpage
        ldy     <WBASE
        addr    x,y
        rts
o_far   std     <T1
        bsr     gofar
        ldd     <T1
nexte   NEXTE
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

o_drop  puls    d
        NEXT
o_nip   leas    2,s
        NEXT
o_swp   ldx     ,s
        std     ,s
        tfr     x,d
        NEXT
o_pick  pshs    d
        ldb     ,y+
        clra
        lslb
        rola
        ldd     d,s
        NEXT

o_add   addd    ,s++
        lbvs     ovf
        NEXT
o_sub   tfr     d,w
        puls    d
        subr    w,d
        lbvs    ovf
        NEXTE
o_sqr   pshs    d
o_mul   muld    ,s++
        tstw
        bmi     mul1
        cmpd    #0
        lbne     ovf
        tfr     w,d
        NEXTE
mul1    cmpd    #-1
        lbne     ovf
        tfr     w,d
        NEXTE
o_div   std     <T0
        lbeq     badzero
        ldw     ,s++
        sexw
        divq    <T0
        lbvs     ovf
        tfr     w,d
        NEXTE
o_mod   std     <T0
        lble     badmod
        ldw     ,s++
        sexw
        divq    <T0
        tsta
        bpl     mod1
        addd    <T0
mod1    lde     #TAB/256
        NEXT
o_abs   tsta
        bpl     abs1
o_neg   negd
        bvs     ovf
abs1    NEXT
o_odd   andd    #1
        NEXT
o_not   eorb    #1
        NEXT
o_and   andd    ,s++
        NEXT
o_or    ord     ,s++
        NEXT
* a comparison: D is the right side, the stack has the left
true    ldd     #1
        NEXT
o_eq    cmpd    ,s++
        beq     true
        clrd
        NEXT
o_ne    cmpd    ,s++
        bne     true
        clrd
        NEXT
o_lt    cmpd    ,s++
        bgt     true
        clrd
        NEXT
o_le    cmpd    ,s++
        bge     true
        clrd
        NEXT
o_gt    cmpd    ,s++
        blt     true
        clrd
        NEXT
o_ge    cmpd    ,s++
        ble     true
        clrd
        NEXT

* ----------------------------------------------------------------- errors
ovf     ldb     #19
        bra     operr
badzero ldb     #3
        bra     operr
badmod  ldb     #2
        bra     operr
badidx  ldb     #4
        bra     operr
badval  ldb     #5
        bra     operr
badnil  ldb     #6
operr   sty     <IPSAV
* run-time error B in the instruction before IPSAV: its line is found in the
* P-code file
rterr   stb     <ERRNO
        lbsr    closeall        while the stack still holds them
        lds     <STOP
        ldb     <ERRNO
        pshs    b
        ldd     #0
        std     <LFOUND
        ldd     <IPSAV
        subd    <WBASE
        std     <T0
        lbsr    openpc
        lbcs     re9
        pshs    a
        ldx     #WORK           the header again
        ldy     #22
        SYS     I$Read
        lda     ,s
        ldx     WORK+14
        ldu     WORK+16
        SYS     I$Seek
        ldd     #5
        muld    WORK+18
        addw    WORK+16
        adcd    WORK+14
        std     <T1
        stw     <T2
        ldu     WORK+18         the entries left
re1     cmpu    #0
        beq     re8
        lda     ,s
        ldx     #WORK
        ldy     #120            24 of them
        SYS     I$Read
        bcs     re8
        ldb     #24
re2     lda     ,x
        cmpa    <PAGE
        blo     re4
        bhi     re8
        pshs    d
        ldd     1,x
        cmpd    <T0
        puls    d
        bhs     re8
        pshs    d
        ldd     3,x
        std     <LFOUND
        puls    d
re4     leax    5,x
        leau    -1,u
        cmpu    #0
        beq     re8
        decb
        bne     re2
        bra     re1
re8     leax    m_err,pcr
        bsr    errmsg
        ldd     <LFOUND
        lbsr    digits
        clr     NUMEND
        bsr    errmsg
        leax    m_colon,pcr
        bsr    errmsg
        ldx     <T1             the messages, a line each, after the lines
        ldu     <T2
        lda     ,s
        SYS     I$Seek
re10    lda     ,s
        ldx     #WORK
        ldy     #100
        SYS     I$ReadLn
        dec     1,s
        bpl     re10
        lda     #2
        SYS     I$WritLn
re9     ldb     #2
        bra    quit
* write X, up to a 0, as an error message
errmsg  pshs    x
        ldy     #0
em1     tst     ,x+
        beq     em2
        leay    1,y
        bra     em1
em2     puls    x
        lda     #2
        SYS     I$WritLn
        rts
m_err   fcc     "p7: run-time error at line "
        fcb     0
m_colon fcc     ": "
        fcb     0
badfile leax    m_bad,pcr
        bsr    errmsg
        ldb     #1
        bra     quit
m_bad   fcc     "prun: not a P-code program"
        fcb     13,0
badmem  ldb     #$CF            E$MemFul
oserr   equ     *
* end with status B, the files closed and the blocks given back
quit    pshs    b
        lbsr    closeall
        tst     <HAVE
        beq     qt9
        clr     <HAVE
        ldx     #WINS
qt1     tst     <NWIN
        beq     qt2
        ldu     1,x
        ldb     #1
        SYS     F$ClrBlk
        leax    3,x
        dec     <NWIN
        bra     qt1
qt2     ldx     <CODE
        ldb     <PAGES
        SYS     F$DelRAM
qt9     puls    b
        SYS     F$Exit
r_halt  puls    d
        bra     quit
* a signal ends the program: Break and the like
sig     bsr    quit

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
fl3     lbcs    oserr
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
* D, not negative, as digits ending at NUMEND: from X
digits  tfr     d,w
        ldx     #NUMEND
dg1     clrd
        divq    #10
        addb    #'0
        stb     ,-x
        tstw
        bne     dg1
        rts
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
* D bytes: their address in X; Y and U stay
alloc   addd    #2
        bcs     nomem
        cmpd    #4
        bhs     nw1
        ldd     #4
nw1     std     <T0
        pshs    u
        ldu     #FREEL
nw2     ldx     ,u
        beq     nw5
        ldd     ,x
        subd    <T0
        bhs     nw3
        leau    2,x
        bra     nw2
nw3     cmpd    #4
        blo     nw4
        std     ,x              its end is ours, the rest stays free
        leax    d,x
        ldd     <T0
        std     ,x
        bra     nw6
nw4     ldd     2,x             all of it
        std     ,u
        bra     nw6
nw5     ldx     <HTOP           none: at the end
        tfr     x,d
        addd    <T0
        bcs     nomem
        addd    #512
        bcs     nomem
        tfr     d,u
        cmpr    s,u
        bhs     nomem
        leau    -256,u
        stu     <HLIM
        leau    -256,u
        stu     <HTOP
        ldd     <T0
        std     ,x
nw6     puls    u
        leax    2,x
        rts
nomem   ldb     #9
        lbra    rterr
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
* the block at X is free
free    leax    -2,x
        pshs    y,u
        ldu     #FREEL          U: where the link to it goes
ds2     ldd     ,u
        beq     ds3
        cmpr    x,d
        bhi     ds3
        ldu     ,u
        leau    2,u
        bra     ds2
ds3     std     2,x             D: the next one
        stx     ,u
        ldd     ,x              does it reach that one?
        leay    d,x
        cmpy    2,x
        bne     ds4
        addd    ,y
        std     ,x
        ldd     2,y
        std     2,x
ds4     cmpu    #FREEL          does the one before reach it?
        beq     ds5
        leau    -2,u
        ldd     ,u
        leay    d,u
        cmpr    x,y
        bne     ds5
        addd    ,x
        std     ,u
        ldd     2,x
        std     2,u
ds5     puls    y,u,pc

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
        cmpd    #256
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
        bra     no
sm2     bhi     yes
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
* the name X, for reading: @ before it says that it is in the execution directory
inexec  lda     #1
        ldb     ,x
        cmpb    #'@
        bne     ix9
        leax    1,x
        lda     #5
ix9     rts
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

        include tables.inc
        emod
eom     equ     *
        end

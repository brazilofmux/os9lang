* shared by prun and brun: starting: the program read, its code in blocks, the windows
* ---------------------------------------------------------------- starting
start   sty     <STOP
        stx     <T2
        clr     <HAVE
        ifdef   BASIC
        lbsr    startup
        else
        clr     <TMPNO
        ldb     #26
        stb     <RERR
        endc
        ldd     #0
        ifndef  BASIC
        std     <OUTF
        std     <OPENL
        endc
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
        ldy     #HLEN
        SYS     I$Read
        lbcs    oserr
        ldd     WORK
        cmpd    #MAGIC
        lbne    badfile
        ldd     WORK+2
        cmpd    #MAGIC2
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
        ifdef   BASIC
        lda     WORK+22         and blocks for the parts of brunlib
st4a    lsra
        adcb    #0
        tsta
        bne     st4a
        endc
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
        ifdef   BASIC
        cmpa    WORK+10
        else
        cmpa    <PAGES
        endc
        bne     st5
        puls    a
        SYS     I$Close
* as many windows as there are pages and room
        ifdef   BASIC
        lbsr    libs            (and T2: the most windows)
        endc
        clr     <NWIN
        clr     <VICT
        ldx     #WINS
st6     lda     <NWIN
        ifdef   BASIC
        cmpa    <T2
        else
        cmpa    <PAGES
        endc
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


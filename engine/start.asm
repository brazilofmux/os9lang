* shared by prun, brun and crun: starting: the program read, its code in blocks, the windows
* ---------------------------------------------------------------- starting
        ifdef   CC
start   tfr     x,d             our variables: all 0 (what is in memory before is anything)
        ldx     #NVEC
st0     clr     ,-x
        cmpx    #0
        bne     st0
        sty     <STOP
        std     <T2
        ifndef  M6809
        ldb     #1
        fdb     $104F           clrd. On a 6809 it is clra
        tstb
        lbne    badcpu
        endc
        else
start   sty     <STOP
        stx     <T2
        clr     <HAVE
        clr     <NWIN           (quit looks at it, also before there are windows)
        endc
        ifdef   BASIC
        lbsr    startup
        else
        ifndef  CC
        clr     <TMPNO
        clr     <CATCH
        clr     <SIGNO
        clr     <CHILD
        ldb     #26
        stb     <RERR
        else
        leax    lend,pcr
        stx     <LEND
        leax    lerr,pcr
        stx     <LERR
        leax    lret,pcr
        stx     <LRET
        ifdef   M6809
        ldd     #$6E9F          jmp []
        std     <J
        lda     #TAB/256
        sta     <J+2
        endc
        lda     #$7E            five jmp's
        sta     <NVEC
        sta     <NVEC+3
        sta     <NVEC+6
        sta     <NVEC+9
        sta     <NVEC+12
        leax    n_esc,pcr
        stx     <NVEC+1
        leax    n_call,pcr
        stx     <NVEC+4
        leax    n_ret,pcr
        stx     <NVEC+7
        leax    n_retf,pcr
        stx     <NVEC+10
        leax    n_ovf,pcr
        stx     <NVEC+13
        endc
        endc
        ifndef  CC
        clrd
        endc
        ifndef  BASIC
        ifndef  CC
        std     <OUTF
        std     <OPENL
        endc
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
        ifdef   BASIC
        ldx     #PARMS          a program in memory?
        lda     ,x+
        cmpa    #'*
        bne     st2f
        ldy     #4
st2g    lda     ,x+             the number of its block
        lsla
        lsla
        lsla
        lsla
        ldb     #4
st2h    lsla
        rolw
        decb
        bne     st2h
        leay    -1,y
        bne     st2g
        stw     <CODE
        inc     <INMEM
        lbsr    mapcb
        ldx     #WORK
        ldw     #HLEN
        tfm     u+,x+
        leau    C.BLKS-HLEN,u
        ldx     #BLKS
        ldw     #128
        tfm     u+,x+
        lbsr    clrcb
        pshs    a
        bra     st2i
st2f    equ     *
        endc
        lbsr    openpc
        lbcs    oserr
        pshs    a
        ldx     #WORK
        ldy     #HLEN
        SYS     I$Read
        lbcs    oserr
st2i    ldd     WORK
        cmpd    #MAGIC
        lbne    badfile
        ldd     WORK+2
        ifdef   CC
        cmpa    #MAGIC2/256
        lbne    badfile
        cmpb    #FVER           the versions before are run, too
        lbhi    badnew
        else
        cmpd    #MAGIC2
        lbne    badfile
        endc
        ldd     WORK+8          the end of static storage
        std     <HTOP
        ifdef   CC
        inca
        std     <HLIM
        deca
        else
        addd    #256
        std     <HLIM
        clrd
        std     <FREEL
        ldd     WORK+8
        endc
*                               room for the heap and the stack: STKBIG if
        addd    #STKBIG         that is not beyond MEMBIG, and at least what
        bcs     st2a            the file says that it needs
        ifdef   BASIC
        cmpa    WORK+21         (it says what is not too big, too: see bdefs.asm)
        blo     st2c
st2a    lda     WORK+21
        clrb
        else
        cmpd    #MEMBIG
        bls     st2c
st2a    ldd     #MEMBIG
        endc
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
        ifdef   BASIC
        tst     <INMEM
        beq     st3a
        pshs    x
        lbsr    mapcb
        puls    x
        leau    C.DATA,u
        tfr     y,w
        tfm     u+,x+
        lbsr    clrcb
        bra     st4
st3a    equ     *
        endc
        SYS     I$Read
        lbcs    oserr
st4     ldd     WORK+4          and the storage after it, cleared
        addd    WORK+6
        tfr     d,x
        ldd     WORK+8
        subd    WORK+4
        subd    WORK+6
        ifdef   M6809
        lsra
        rorb
        tfr     d,y             (C stays)
        bcc     st4c
        clr     ,x+
st4c    cmpy    #0
        beq     st4e
        ldd     #0
st4d    std     ,x++
        leay    -1,y
        bne     st4d
st4e    equ     *
        else
        tfr     d,w
        clr     ,-s
        tfm     s,x+
        leas    1,s
        endc
* the code
        ifdef   BASIC
        tst     <INMEM
        bne     st5a            it is there
        endc
        ldb     WORK+10
        ifdef   BASIC
        lda     WORK+22         and blocks for the parts of brunlib
st4a    lsra
        adcb    #0
        tsta
        bne     st4a
        ifdef   M6809           (see libs)
        lda     WORK+22
        incb
        bita    #2
        beq     st4f
        incb
st4f    bita    #$20
        beq     st4g
        incb
st4g    equ     *
        endc
        endc
        ifdef   CC
        ifdef   M6809
        andb    #$7F            crunlib's pages have their place; they are read when they are needed
        stb     <LIBP
        addb    #LPAGES
        else
        tstb                    does it need crunlib? Then one more
        bpl     st4b
        andb    #$7F
        incb
st4b    equ     *
        endc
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
        ifdef   CC
        ldd     ,u              (the last one's first word: crunlib's version)
        std     <T0
        endc
        ldb     #1
        SYS     F$ClrBlk
        puls    a
        inca
        ifdef   BASIC
        cmpa    WORK+10
        else
        ifdef   M6809
        cmpa    <LIBP
        else
        cmpa    <PAGES
        endc
        endc
        ifdef   CC
        ifdef   M6809
        bne     st5
        bra     st5d
        else
        beq     st5c
        ldb     WORK+10
        andb    #$7F
        pshs    b
        cmpa    ,s+
        bne     st5
        sta     <LIBP           crunlib is the last page
        puls    a
        SYS     I$Close
        bsr     openlib
        lbcs    badlib
        pshs    a
        lda     <LIBP
        bra     st5
        endc
openlib leax    libname,pcr
        lda     #5              in the execution directory
        SYS     I$Open
        rts
libname fcc     /crunlib/
        fcb     13
        ifndef  M6809
st5c    tst     WORK+10
        bpl     st5d
        ldx     <T0             is it of this version?
        cmpx    #LIBVER
        lbne    badlib
        endc
st5d    equ     *
        else
        bne     st5
        endc
        puls    a
        SYS     I$Close
        ifdef   BASIC
        bra     st5b
* the control block at U; and away with it, it was at the window's place
mapcb   ldx     <CODE
        ldb     #1
        SYS     F$MapBlk
        lbcs    oserr
        rts
clrcb   leau    -1,u            (U is somewhere in it, but not at its start)
        tfr     u,d
        anda    #$E0
        clrb
        tfr     d,u
        incb
        SYS     F$ClrBlk
        rts
st5a    leas    1,s
        leax    sig,pcr
        ldu     #0
        SYS     F$Icpt
st5b    equ     *
        endc
* as many windows as there are pages and room
        ifdef   BASIC
        lbsr    libs            (and T2: the most windows)
        endc
        bsr     windows
        ifdef   FASTMAP
        lbsr    fastmap
        endc
        bra     st9
windows equ     *
        ifndef  CC
        clr     <NWIN
        endc
        clr     <VICT
        ldx     #WINS
        ifdef   CC
        ifdef   M6809
        ldy     #PMAP+64+LPAGES
        ldb     #64+LPAGES
        else
        ldy     #PMAP+65
        ldb     #65
        endc
st6a    clr     ,-y
        decb
        bne     st6a
        stb     <WBASE+1
        endc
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
        ifdef   CC
        tfr     u,w
        ste     ,y+             (PMAP)
        endc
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
        ifdef   CC
st8     ldd     ,x++
        addd    <T0
        std     ,u++
        cmpu    #TAB+2*OPS
        bne     st8
        rts
        else
        ldb     #OPS
        pshs    b
st8     ldd     ,x++
        addd    <T0
        std     ,u++
        dec     ,s
        bne     st8
        puls    b,pc
        endc
* the program
st9     equ     *
        ifndef  CC
        lda     #$FF
        sta     <PAGE
        endc
        lda     WORK+11
        ifdef   FASTMAP
        lbsr    setpage
        else
        bsr     setpage
        endc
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
        ifdef   BASIC
        tst     <INMEM
        beq     mb1
        ldx     #BLKS
        abx
        abx
        ldx     ,x
        bne     mb2
        ldx     BLKS            (no such page: never the system's block 0)
        bra     mb2
mb1     equ     *
        endc
        addd    <CODE
        tfr     d,x
mb2     equ     *
        ldb     #1
        SYS     F$MapBlk
        rts

        ifdef   FASTMAP
* May setpage change the blocks itself? Only if all is where NitrOS-9 Level 2 has it: our process descriptor, seen
* through the first window, must have our number and the blocks that the MMU has. If not, FOFF stays 0
MMU     equ     $FFA8           a process's registers
D.SysDAT equ    $4C             in block 0: where the system's blocks are listed
D.Proc  equ     $50             and the descriptor of the process that runs
P$DATImg equ    $40             in that: 8 words, the blocks
fastmap clrd
        std     <FOFF
        SYS     F$ID            (which does not fail)
        sta     <T2
        ldx     WINS+1
        tfr     x,d
        bsr     sh5
        sta     <T2+1           which of the 8 it is
        ldu     #MMU
        leau    a,u
        orcc    #$50
        clr     ,u
        ldy     D.Proc,x
        ldd     D.SysDAT,x
        cmpa    #$20
        bhs     fm9
        leax    d,x
        tfr     y,d
        bsr     sh5
        lsla
        ldd     a,x             its block
        tsta
        bne     fm9
        stb     <FBLK
        stb     ,u
        tfr     y,d
        anda    #$1F
        cmpd    #$1F00
        bhi     fm9
        ldx     WINS+1
        leax    d,x
        addd    #P$DATImg
        tfr     d,w
        lda     ,x              P$ID
        cmpa    <T2
        bne     fm9
        ifdef   SLOWMAP
        bra     fm9             (to test the other way)
        endc
        leax    P$DATImg,x
        ldy     #MMU
        clrb
fm1     cmpb    <T2+1
        bne     fm2
        ldd     ,x              the window itself
        cmpd    <CODE
        bne     fm9
        ldb     <T2+1
        bra     fm3
fm2     lda     1,x
        eora    b,y
        anda    #$3F            (not all of a register's bits can be read)
        bne     fm9
fm3     leax    2,x
        incb
        cmpb    #8
        bne     fm1
        stw     <FOFF
fm9     lda     <CODE+1
        sta     ,u
        andcc   #$AF
sp0     rts
sh5     lsra
        lsra
        lsra
        lsra
        lsra
        rts
        endc

* make page A the current one; X, Y, U and B stay
setpage equ     *
        ifdef   CC
        else
        cmpa    <PAGE
        ifdef   FASTMAP
        beq     sp0             (sp9 is too far away)
        else
        beq     sp9
        endc
        endc
        ifdef   CC
        pshs    b,x
        ldx     #PMAP
        ldb     a,x
        beq     sp0a
sp3     std     <PGW            the page (PAGE, too), and where it is
        sta     <PAGE4
        stb     <WBASE
        puls    b,x,pc
sp0a    pshs    y,u
        else
        pshs    b,x,y,u
        ldx     #WINS
        ldb     <NWIN
sp1     cmpa    ,x
        beq     sp3
        leax    3,x
        decb
        bne     sp1
        endc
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
        ifdef   FASTMAP
        ldw     <FOFF
        beq     sp4
* what F$ClrBlk and F$MapBlk do, in a hundredth of the time: the block goes into the process descriptor, which is in the
* window for a moment, and into the MMU's register
        tfr     u,d
        lsra
        lsra
        lsra
        lsra
        lsra
        ldx     #MMU
        leax    a,x
        lsla
        leay    a,u
        addr    w,y
        ldb     ,s
        clra
        addd    <CODE
        ldf     <FBLK
        orcc    #$50
        stf     ,x
        std     ,y
        stb     ,x
        andcc   #$AF
        bra     sp5
sp4     equ     *
        endc
        ldb     #1
        SYS     F$ClrBlk
        lda     ,s
        ifdef   FASTMAP
        lbsr    mapblk
        else
        bsr     mapblk
        endc
        lbcs    oserr
sp5     puls    a,x
        ifdef   CC
        ldy     #PMAP
        ldb     ,x              what was there is away
        clr     b,y
        sta     ,x
        stu     1,x
        ldb     1,x
        stb     a,y
        lde     #TAB/256        in case the system kept only D
        puls    y,u
        bra     sp3
        else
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
        endc
sp9     rts


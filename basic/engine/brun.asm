* brun: runs the P-code of BASIC programs under NitrOS-9 Level 2 on a 6309
*   brun file [parameters]
* The machine is Pascal's (pascal/docs/pcode.md), and most of it is shared: see
* engine/. TRUE is -1 here. Between statements nothing is on the stack but the
* return places of GOSUBs, 5 bytes each: page, place, and what D held.
* In a frame -2 has what S is with none of those, -4 what it is now, -6 TSP; ON ERROR
* needs the last two
BASIC   equ     1
        include defs.asm
        include bdefs.asm
MAGIC   equ     $6263           bcP3: the file's first bytes
MAGIC2  equ     $5033
ZONE    equ     14              a print zone

        mod     eom,name,$11,$81,start,MEMORY
name    fcs     /brun/
        fcb     1

        include start.asm
        include code.asm
        include frame.asm
        include arith.asm

* ------------------------------------------------- BASIC's own instructions
* the operand is 2 bytes: a branch in this page. (The assembler puts a far
* there if the line is in another one)
o_gosub pshs    d
        ldd     <RBASE
        decd                    the place after the operand
        addr    y,d
        pshs    d
        ldb     <PAGE
        pshs    b
        tfr     s,d
        cmpd    <HLIM
        blo     gsfull
        sts     -4,u
        ldd     ,y
        leay    d,y
        NEXT
gsfull  ldb     #E.STACK
        lbra    operr
* nothing is on the stack but GOSUBs' places, so if it is empty there was none. What S
* is then is at -2 in every frame
o_retsub cmps   -2,u
        beq     norets
        puls    a,x
        cmpa    <PAGE
        beq     rs1
        lbsr    setpage
rs1     ldy     <WBASE
        addr    x,y
        puls    d
        sts     -4,u
        NEXTE
norets  ldb     #3
        lbra    operr
o_rdrop cmps    -2,u            RETURN to a line: the place is dropped
        beq     norets
        leas    3,s
        puls    d
        sts     -4,u
        NEXT
* NEXT for a step of 1: the variable, its limit, the loop's start
o_nxti  ldx     ,y++
        ldw     ,x
        incw
        lbvs    ovf
        stw     ,x
        cmpw    [,y++]
        bgt     nxi1
        ldw     ,y
        leay    w,y
        NEXTE
nxi1    leay    2,y
        NEXTE
* the same for variables in the frame
o_nxtl  ldf     ,y+
        leax    f,u
        ldw     ,x
        incw
        lbvs    ovf
        stw     ,x
        tfr     d,x
        ldb     ,y+
        clra
        tstb
        bpl     nxl1
        deca
nxl1    cmpw    d,u
        tfr     x,d
        bgt     nxi1
        ldw     ,y
        leay    w,y
        NEXTE
* variable, limit, step: is the variable past the limit?
o_past  tsta
        bmi     past1
        ldd     2,s
        cmpd    ,s++
        bgt     past2
past0   leas    2,s
        clrd
        NEXT
past1   ldd     2,s
        cmpd    ,s++
        bge     past0
past2   leas    2,s
        ldd     #TRUE
        NEXT

* ---------------------------------------------------- the run-time routines
* All their arguments are on the stack, the last one on top; one with a
* result leaves by rtres with it in D, the others by rtend
o_rt    pshs    d
        ldb     ,y+
        clra
        sty     <IPSAV
        lslb
        rola
        leax    rttab,pcr
        ldd     d,x
        jmp     d,x
drop4   leas    2,s
drop2   leas    2,s
rtend   ldy     <IPSAV
        puls    d
        NEXTE
rtres   ldy     <IPSAV
        NEXTE

* first of all, before anything can fail: D, X and W are free
startup ldx     #OCNT
sup1    clr     ,x+
        cmpx    #ENDDP
        blo     sup1
        rts
* enter: a procedure's frame, all 0
r_enter leax    2,s
        tfr     u,d
        subr    x,d
        tfr     d,w
        clr     ,-s
        tfm     s,x+
        leas    1,s
        leax    2,s
        stx     -2,u
        stx     -4,u
        ldx     <TSP
        stx     -6,u
        bra     rtend
* init(how much stack); the terminal's kind and width
r_init  leax    -6,u
        stx     -2,u
        stx     -4,u
        stu     MAINU
        ldx     #OUTBUF
        stx     <OUTA
        inc     <OUTP
        clrd
        std     <SEED+1
        lda     #5
        sta     <SEED
        ldx     #WORK
        lda     #1
        clrb                    SS.Opt
        SYS     I$GetStt
        bcs     in9
        tst     WORK            0: a terminal
        bne     in8
        inc     <TTY
        lda     #1
        ldb     #$26            SS.ScSiz: X columns
        SYS     I$GetStt
        bcs     in8
        cmpx    #1
        bhi     in9
in8     ldx     #80
in9     stx     <WID
        ldd     #TEMPS
        std     <TSP
        std     -6,u
        ldd     <HTOP
        std     <SBOT
        std     <SPTR
        ldd     <STOP           what is between that and the stack is for strings
        subd    ,s              and, from the top, arrays
        std     <ARRB
        std     <ATOP
        cmpd    <SBOT
        lblo    nospace
        addd    #256            an expression and an interrupt have room under S
        std     <HLIM
        lbra    drop2
r_done  tst     <INMEM
        beq     dn1
        tst     DIRF            (a statement without a line leaves files open)
        bne     dn2
        lbsr    closeall
dn2     clr     <ERRNO
pend    ldd     #RLINE+2
        bra     inlib
dn1     bsr     goodbye
        clrb
        lbra    quit
* STOP. In a file it is END
r_stop  tst     <INMEM
        beq     dn1
        tst     PARNT
        beq     r_done
        puls    d
        ldy     <IPSAV
        lde     #STOPPED
        bra     brk3
* after Break all instructions come here. It stops only where no string waits, as that may
* be a literal, in a window
brk     pshs    d
        ldd     <TSP
        cmpd    -6,u
        beq     brk2
        leax    optab,pcr
        clra
        tfr     f,b
        ldd     d,x
        leax    d,x
        puls    d
        jmp     ,x
brk2    leay    -1,y
        lde     #BRKAT
        ldd     SLPT
        beq     brk4
        lde     #BREAK          it was SLEEP, before this
        clrd
        std     SLPT
brk4    puls    d
brk3    ste     <ERRNO
        pshs    d
        ldd     #RLINE+4
inlib   ldx     <LIBB
        ldd     d,x
        jmp     d,x
* a line that was begun is ended, on a terminal
goodbye clra
        bsr     echo
        tst     <TTY
        beq     gb9
        ldd     <POS
        beq     gb9
        lbsr    newline
gb9     rts
* the keyboard's echo off (A = 1) or on (0)
echo    cmpa    <EKO
        beq     gb9
        sta     <EKO
        pshs    x
        ldx     #WORK
        clrd                    SS.Opt
        SYS     I$GetStt
        bcs     ek9
        lda     <EKO
        eora    #1
        sta     4,x             PD.EKO
        clrd
        SYS     I$SetStt
ek9     puls    x,pc
* the shared part calls this at the end, and before a run-time error's message
closeall clrb                   the files first
        bsr     fileh
        tstb
        beq     ca1
        clr     <LIBF           one could not be written
        clrd
        std     <TRAPV
        lbra    rterr
ca1     ldx     <SCR
        beq     ca2
        jsr     6,x
ca2     bsr     goodbye
* what waits goes out. X, Y, U and D stay
flush   pshs    d,x,y
        ldy     <OCNT
        beq     fl9
        clrd
        std     <OCNT
        ldx     <OUTA
        tst     <TTY
        beq     fl1
        tfr     y,d             a terminal needs WritLn for a line's end
        decd
        ldb     d,x
        cmpb    #13
        bne     fl1
        lda     <OUTP
        SYS     I$WritLn
        bra     fl2
fl1     ldb     #1
        lda     <OUTP
        bmi     fl3
        SYS     I$Write
fl2     bcc     fl9
        cmpb    #3              (a signal: that is for sig)
        bls     fl9
        lda     <OUTP
        deca
        lbeq    oserr
        stb     <ERRNO
        ldb     #3              what BASIC says for that
        bsr     fileh
        lbra    rterr
fl3     bsr     fileh
fl9     puls    d,x,y,pc
* what files.asm does for the engine: B = 0 closes all files (B: an error, or 0), 1 puts
* what waits, Y characters, in a record, 2 makes standard output the output again, 3
* gives BASIC's number for ERRNO
fileh   lda     <LIBF
        beq     fh9
        pshs    u
        deca
        lde     <PAGE
        pshsw
        cmpr    e,a
        beq     fh1
        ince                    if extra.asm prints, FPGE is the program's already
        cmpe    <LIBX
        beq     fh2
        dece
        ste     <FPGE
fh2     lbsr    setpage
fh1     ldx     <WBASE
        ldw     lfixe-lfixt+(lfixe-lfixt)/2,x
        jsr     w,x
        pulsw
        tfr     e,a
        lbsr    setpage
        puls    u
fh9     rts
* character A to the output; all registers stay
putc    pshs    d,x
        ldx     <OUTA
        ldd     <OCNT
        leax    d,x
        lda     ,s
        sta     ,x
        ldd     <OCNT
        incd
        std     <OCNT
        tsta                    256 are waiting
        bne     pc1
        lda     ,s
        cmpa    #13
        bne     pc2
        tst     <TTY
        beq     pc2
pc1     lbsr    flush
pc2     puls    d,x,pc
newline pshs    d
        clrd
        std     <POS
        lda     #13
        bsr     putc
        tst     <OUTP
        bpl     nl9
        lda     #10             a line in a record ends as in QBasic
        bsr     putc
nl9     puls    d,pc
* A, not a control character, at the column
putcol  pshs    d
        ldd     <WID
        beq     co1
        cmpd    <POS
        bhi     co1
        bsr     newline
co1     lda     ,s
        bsr     putc
        ldd     <POS
        incd
        ldw     <WID
        bne     co2
        clra                    in a file a column is a byte
co2     equ     *
        std     <POS
        puls    d,pc
* an item of D characters is not split if it can begin a line
fit     ldw     <WID
        beq     ft9
        ldw     <POS
        beq     ft9
        addr    d,w
        cmpw    <WID
        bls     ft9
        bsr     newline
ft9     rts
* WLEN characters from X
putstr  ldd     <WLEN
        beq     ps9
        bsr     fit
        ldw     <WLEN
ps1     lda     ,x+
        pshsw
        cmpa    #32             other control characters take no room
        blo     ps2
        bsr     putcol
        bra     ps3
ps2     ldb     <OUTP
        decb
        beq     ps2d
        cmpa    #10             to a file as it is
        beq     ps2e
        cmpa    #13
        bne     ps2c
ps2e    clrw
        stw     <POS
        bra     ps2c
ps2d    cmpa    #13
        beq     ps2a
        tsta                    CHR$(0) shows as a blank
        beq     ps2z
        cmpa    #10
        beq     ps2a
        cmpa    #9
        bne     ps2c
ps2b    lda     #32             to the next stop of 8
        bsr     putcol
        lda     <POS+1
        anda    #7
        bne     ps2b
        bra     ps3
ps2z    lda     #32
        bsr     putcol
        bra     ps3
ps2c    equ     *
        lbsr    putc
        bra     ps3
ps2a    lbsr    newline
ps3     pulsw
        decw
        bne     ps1
ps9     rts
* pri(n): an integer, a blank or the sign before, a blank after
r_pri   puls    d
        bsr     fmti
        bsr     putstr
        lbra    rtend
* D as text: WLEN characters at X
fmti    sta     <NEG
        bpl     pi1
        negd
pi1     lbsr     digits
        lda     #32
        tst     <NEG
        bpl     pi2
        lda     #'-
pi2     sta     ,-x
        lda     #32
        sta     NUMEND
        tfr     x,w
        ldd     #NUMEND+1
        subr    w,d
        std     <WLEN
        rts
r_prnl  lbsr     newline
        lbra    rtend
* a comma: on to the next zone, or the next line if that is not whole
r_prz   ldx     #0
pz1     leax    ZONE,x
        cmpx    <POS
        bls     pz1
        ldd     <WID
        beq     pz2
        subr    x,d             what is left from there
        blo     pz3
        cmpd    #ZONE
        blo     pz3
pz2     lda     #32
        lbsr     putc
        ldd     <POS
        incd
        std     <POS
        cmpr    x,d
        bne     pz2
        lbra    rtend
pz3     lbsr     newline
        lbra    rtend
* the end of a PRINT that ends no line: a terminal shows it now
r_pre   tst     <TTY
        beq     pe1
        lbsr    flush
pe1     lbra    rtend
* ON's number must be 0 to 255
r_onck  puls    d
        tsta
        lbeq    rtres
        ldb     #5
        lbra    rterr

        include single.asm
        include fops.asm
        include strings.asm

* The parts of brunlib, native code of which the header says what the program uses: they
* are 8K blocks, after the program's own. The first, with a table of all routines, and the
* second, LONG's and DOUBLE's, have windows; files.asm and extra.asm use the program's.
* T2: the windows that the rest can use. T0: what is wanted, the part; T1: its page
libs    lda     WORK+23
        inca
        sta     <DPAGE          where DATA is
        ldd     WORK+24
        std     <DOFF
        lda     WORK+10
        sta     <T1
        sta     <T2
        sta     LPG
        ldb     WORK+22
        stb     <T0
        lbeq    li9
libs2   clr     <T0+1
        tst     <INMEM
        beq     li0
        lda     #LIBPG          (basic adds pages before them)
        sta     LPG
        pshs    a
        bra     li1
li0     leax    libname,pcr
        lda     #5              in the execution directory
        SYS     I$Open
        lbcs    oserr
        pshs    a
li1     lsr     <T0
        bcc     li6
        tst     <INMEM
        beq     li1a
        lda     <T0+1           in memory: each has its page
        adda    #LIBPG
        sta     <T1
        lbsr    mapblk
        lbcs    badmem
        bra     li1b
li1a    lda     <T0+1
        ldb     #PGSIZE/256
        mul
        tfr     b,a
        clrb
        tfr     d,u
        ldx     #0
        lda     ,s
        SYS     I$Seek
        lda     <T1
        lbsr    mapblk
        lbcs    badmem
        leax    ,u
        ldy     #PGSIZE
        lda     ,s
        SYS     I$Read
        lbcs    oserr
li1b    inc     <T1
        ldb     <T0+1
        bne     li2
        stu     <LIBB
        ldd     ,u
        cmpd    #LIBVER
        lbne    badfile
        ldd     2,u
        bsr     link
        ldd     4,u
        bra     li4
li2     decb
        bne     li3
        stu     <LIBC
        bra     li4a
li3g    stu     <GRAFW
        bra     li4a
li3     cmpb    #3
        beq     li3g
        ldx     #LIBF-1
        abx
        lda     <T1             (its page + 1)
        sta     ,x
        inc     <T2
        clrd
        bsr     link
        ldb     #1
        SYS     F$ClrBlk
        bra     li6
li4a    clrd
li4     bsr     link
li6     inc     <T0+1
        tst     <T0
        lbne    li1
        puls    a
        tst     <INMEM
        bne     li9
        SYS     I$Close
li9     rts
libname fcc     /brunlib/
        fcb     13
* the part at U + D learns where the engine is
link    leax    d,u
        leax    1,x
        leay    lfixt,pcr
        sty     <IPSAV
        lda     #(lfixe-lfixt)/2
lk1     ldw     ,y++
        addw    <IPSAV
        stw     ,x
        leax    3,x
        deca
        bne     lk1
        rts
fback   lda     <FPGE
        lbra    setpage
* a routine of files.asm ends, with a result in D or without one
ftres   pshs    d
ftend   bsr     fback
        lbra    rtend
ftasg   bsr     fback
        lbra    r_sasg
lfixt   equ     *               as in links.asm
        fdb     rterr-lfixt
        fdb     rtend-lfixt
        fdb     rtres-lfixt
        fdb     sload-lfixt
        fdb     sstore-lfixt
        fdb     sadd-lfixt
        fdb     ssub-lfixt
        fdb     smul-lfixt
        fdb     sdiv-lfixt
        fdb     snorm-lfixt
        fdb     sshiftj-lfixt
        fdb     i2fs-lfixt
        fdb     f2int-lfixt
        fdb     snew-lfixt
        fdb     sgc-lfixt
        fdb     sfree-lfixt
        fdb     spop-lfixt
        fdb     sresult-lfixt
        fdb     r_sasg-lfixt
        fdb     setpage-lfixt
        fdb     oserr-lfixt
        fdb     flush-lfixt
        fdb     putc-lfixt
        fdb     newline-lfixt
        fdb     putstr-lfixt
        fdb     fmti-lfixt
        fdb     fmtf-lfixt
        fdb     echo-lfixt
        fdb     sround-lfixt
        fdb     fileh-lfixt
        fdb     ftend-lfixt
        fdb     ftres-lfixt
        fdb     ftasg-lfixt
        fdb     mapcb-lfixt
        fdb     clrcb-lfixt
        fdb     libs2-lfixt
        fdb     windows-lfixt
        fdb     ca2-lfixt
lfixe   equ     *
* one of its routines
o_rtl   pshs    d
        ldb     ,y+             its number
        sty     <IPSAV
        clra
        lslb
        rola
        ldx     <LIBB
        ldd     d,x
        bmi     rtl2
        jmp     d,x
rtl2    bita    #$40
        bne     rtl3
        anda    #$7F            in dbls.asm
        ldx     <LIBC
        jmp     d,x
rtl3    lde     <LIBF           in files.asm
        bita    #$20
        beq     rtl4
        lde     <LIBX           in extra.asm
rtl4    anda    #$1F
        tfr     d,x
        lda     <PAGE
        sta     <FPGE
        tfr     e,a
        deca
        lbsr    setpage
        ldd     <WBASE
        jmp     d,x

        include inexec.asm
        include digits.asm
        include tables.inc
        emod
eom     equ     *
        end

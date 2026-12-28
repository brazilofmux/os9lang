* brun: runs the P-code of BASIC programs under NitrOS-9 Level 2 on a 6309
*   brun file [parameters]
* The machine is Pascal's (pascal/docs/pcode.md), and most of it is shared: see
* engine/. TRUE is -1 here. Between statements nothing is on the stack but the
* return places of GOSUBs, 5 bytes each: page, place, and what D held.
* In a frame -2 has what S is with none of those, -4 what it is now, -6 TSP; ON ERROR
* needs the last two
BASIC   equ     1
        ifdef   M6809
NODIV   equ     1
        endc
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
        ifdef   M6809
o_nxti  ldx     ,y++
        std     <T9
        ldd     ,x
        addd    #1
        lbvs    ovf
        std     ,x
        cmpd    [,y++]
        bra     nxl2
o_nxtl  std     <T9
        ldb     ,y+
        leax    b,u
        ldd     ,x
        addd    #1
        lbvs    ovf
        std     ,x
        std     <T8
        ldb     ,y+
        ldd     b,u
        cmpd    <T8
        bge     nxl3
        bra     nxi1
nxl2    bgt     nxi1
nxl3    ldd     ,y
        leay    d,y
        ldd     <T9
        NEXT
nxi1    leay    2,y
        ldd     <T9
        NEXT
        else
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
        endc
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
        ifdef   M6809
        ldd     #0
        std     ERRV
        std     ERLV
        ldd     #$6E9F          jmp []
        std     <J
        lda     #TAB/256
        sta     <J+2
        endc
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
        ifdef   M6809
r_init  ldb     #AUXI           (these are in funcs.asm's page)
        bra     auxrt
r_prz   ldb     #AUXZ
* to such a routine; it ends with ftend
auxrt   lda     <PAGE
        sta     <FPGE
auxj    clra
        pshs    d
        lda     LIBA
        deca
        lbsr    setpage
        puls    d
        ldx     <WBASE
        ldd     d,x
        jmp     d,x             9: out XYU
        else
        include init.asm
        endc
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
        ifdef   M6809
        ldb     <J+3            the instruction, as NEXT left it
        else
        tfr     f,b
        endc
        ldd     d,x
        leax    d,x
        puls    d
        jmp     ,x              9: out ABYU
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
        jmp     d,x             9: out ABXYU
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
        ifdef   M6809
fileh   lda     <LIBF
        beq     fh9
        pshs    u
        pshs    b
        deca
        ldb     <PAGE
        pshs    b
        cmpa    ,s
        beq     fh1
        cmpb    LPG             if a part of brunlib prints, FPGE is the program's already
        bhs     fh2
        stb     <FPGE
fh2     lbsr    setpage
fh1     ldx     <WBASE
        ldd     lfixe-lfixt+(lfixe-lfixt)/2,x
        leax    d,x
        ldb     1,s
        jsr     ,x
        puls    a
        lbsr    setpage
        leas    1,s
        puls    u
fh9     rts
        else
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
        endc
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
        ifdef   M6809
        tst     <WID
        bne     co2
        tst     <WID+1
        bne     co2
        else
        ldw     <WID
        bne     co2
        endc
        clra                    in a file a column is a byte
co2     equ     *
        std     <POS
        puls    d,pc
* an item of D characters is not split if it can begin a line
        ifdef   M6809
fit     addd    <POS
        cmpd    <WID
        bls     ft9
        ldd     <WID
        beq     ft9
        ldd     <POS
        beq     ft9
        else
fit     ldw     <WID
        beq     ft9
        ldw     <POS
        beq     ft9
        addr    d,w
        cmpw    <WID
        bls     ft9
        endc
        bsr     newline
ft9     rts
* WLEN characters from X
putstr  ldd     <WLEN
        beq     ps9
        bsr     fit
        ifdef   M6809
        ldd     <WLEN
        pshs    d
ps1     lda     ,x+
        else
        ldw     <WLEN
ps1     lda     ,x+
        pshsw
        endc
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
        ifdef   M6809
ps2e    clr     <POS
        clr     <POS+1
        else
ps2e    clrw
        stw     <POS
        endc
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
        ifdef   M6809
ps3     ldd     ,s
        subd    #1
        std     ,s
        bne     ps1
        leas    2,s
        else
ps3     pulsw
        decw
        bne     ps1
        endc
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
        ifndef  M6809
        include prz.asm
        endc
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
        ifdef   M6809           three more: 7, always, 8 with 1, and 9 with 5
libs2   lda     #0
        bitb    #2
        beq     li7
        inca
li7     bitb    #$20
        beq     li8
        adda    #2
li8     orb     #$80
        std     LMASK
        clr     <T0+1
        else
        stb     <T0
        lbeq    li9
libs2   clr     <T0+1
        endc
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
        ifdef   M6809
li1     lsr     LMASK
        ror     LMASK+1
        else
li1     lsr     <T0
        endc
        ifdef   M6809
        lbcc    li6
        else
        bcc     li6
        endc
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
        ifdef   M6809
        std     <W9
        tfr     a,b
        clra
        tfr     d,x
        lda     <W9+1
        clrb
        tfr     d,u
        else
        tfr     b,a
        clrb
        tfr     d,u
        ldx     #0
        endc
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
        ifdef   M6809
        cmpb    #6
        blo     li3a
        ldx     #LIBA-6
li3a    equ     *
        endc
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
        ifdef   M6809
        ldd     LMASK
        else
        tst     <T0
        endc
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
        ifdef   M6809
        lda     #(lfixe-lfixt)/2
        sta     <W9
lk1     ldd     ,y++
        addd    <IPSAV
        std     ,x
        leax    3,x
        dec     <W9
        bne     lk1
        else
        lda     #(lfixe-lfixt)/2
lk1     ldw     ,y++
        addw    <IPSAV
        stw     ,x
        leax    3,x
        deca
        bne     lk1
        endc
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
        ifdef   M6809           (the table says $2000, too, for funcs.asm, and $4000 for DOUBLE's functions)
o_rtl   pshs    d
        ldb     ,y+             its number
        sty     <IPSAV
        clra
        lslb
        rola
        ldx     <LIBB
        ldd     d,x
        bmi     rtl2
        bita    #$60
        bne     rtl5
        jmp     d,x             9: out ABXYU
rtl2    bita    #$40
        bne     rtl3
        anda    #$7F            in dbls.asm
        ldx     <LIBC
        jmp     d,x             9: out ABXYU
rtl3    stb     <W9+1
        ldb     <LIBF           in files.asm
        bita    #$20
        beq     rtl4
        ldb     <LIBX           in extra.asm
        bra     rtl4
rtl5    stb     <W9+1
        ldb     LIBA
        bita    #$40
        beq     rtl4
        ldb     LIBD
rtl4    anda    #$1F
        sta     <W9
        ldx     <W9
        lda     <PAGE
        sta     <FPGE
        tfr     b,a
        deca
        lbsr    setpage
        ldd     <WBASE
        jmp     d,x             9: out ABXYU
* what is in that page, too. Their arguments are on the stack, and U stays
fmtf    bsr     aux1
        fcb     AUXF
sdiv    bsr     aux1
        fcb     AUXS
aux1    puls    x
        ldb     ,x
        puls    x
        stx     AUXR
        clra
        std     AUXO
        lda     <PAGE
        sta     AUXP
        cmpa    LPG
        bhs     aux2
        sta     <FPGE           (for an error there)
aux2    lda     LIBA
        deca
        lbsr    setpage
        ldx     <WBASE
        ldd     AUXO
        ldd     d,x
        jsr     d,x             9: wants nzvc
        pshs    cc
        lda     AUXP
        lbsr    setpage
        puls    cc
        jmp     [AUXR]
        else
o_rtl   pshs    d
        ldb     ,y+             its number
        sty     <IPSAV
        clra
        lslb
        rola
        ldx     <LIBB
        ldd     d,x
        bmi     rtl2
        jmp     d,x             9: out ABXYU
rtl2    bita    #$40
        bne     rtl3
        anda    #$7F            in dbls.asm
        ldx     <LIBC
        jmp     d,x             9: out ABXYU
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
        jmp     d,x             9: out ABXYU
        endc

        include inexec.asm
        include digits.asm
        include tables.inc
        emod
eom     equ     *
        end

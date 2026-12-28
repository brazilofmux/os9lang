* Files, for programs that use them: native code in a page of the program's, like
* strs.asm; but this page is there only while one of its routines runs. They end with
* ftend or ftres. Y is a file's block, U stays the frame: an error may come at any time.
* QBasic's rules (probed, by way of another BASIC); names and the ends of lines are OS-9's
BASIC   equ     1
        include defs.asm
        include bdefs.asm
SS.Size equ     2
SS.Pos  equ     5
I$MakDir equ    $85
I$ChgDir equ    $86
* a file's block
F.NEXT  equ     0
F.NUM   equ     2
F.PATH  equ     3
F.MODE  equ     4
M.IN    equ     1
M.OUT   equ     2
M.APP   equ     3
M.BIN   equ     4
M.RND   equ     5
F.ACC   equ     5               1: may be read, 2: written
F.DEV   equ     6               0: on a disk, 1: standard output, 2: another device
*                               4: none (NUL)
F.PAST  equ     7               the last GET found less than it wanted
F.OCNT  equ     8               what the buffer has; a RANDOM file's record: all of it
F.POS   equ     10              PRINT's column, WIDTH's
F.WID   equ     12
F.IX    equ     14              the next character of the buffer
F.AT    equ     16              BINARY: the place, from 0; RANDOM: the record, from 1
F.LEN   equ     20              a record's length
F.FLD   equ     22              FIELD's variables, see field
F.ID    equ     24              which file it is, see same
F.BUF   equ     30
        pragma  autobranchlength
        org     0
        include links.asm
        include files.inc

* this part's own
FILES   fdb     0               the open ones
CUR     fdb     0               the one PRINT # goes to
SAVED   rmb     7               standard output's: OCNT, POS, WID, TTY
WRT     fcb     0
OFL     fcb     0
OLEN    fdb     0
ONUM    fdb     0
ISS     fcb     0
FOFF    fdb     0
CNTR    fdb     0               FIELD's file
SLOT    fdb     0
PA      fcb     0               paths of folders
PB      fcb     0
ISDIR   fcb     0
DAT     fdb     0
IDA     rmb     5
QV      rmb     4
OPT     rmb     32
NAM2    rmb     130

r_hook  tstb
        lbeq    closall
        decb
        lbeq    recput
        decb
        lbeq    desel
        decb
        bne     swapped
        ldb     <ERRNO
* OS-9's error B as BASIC's
map     leax    maptab,pcr
mp1     lda     ,x++
        beq     mp2
        cmpr    b,a
        bne     mp1
mp2     ldb     -1,x
        rts
maptab  fcb     211,62,214,75,215,64,216,53,218,58,200,67,201,52,203,54,248,61,217,61
        fcb     242,70,253,70,250,70,240,68,221,68,246,71,207,7,208,5,0,57
oerr    bsr     map
err     lbra    rterr
bad52   ldb     #52
        bra     err
bad5    ldb     #5
        bra     err
bad54   ldb     #54
        bra     err

* file D: Y; or NE
look    tsta
        bne     lk9
        tstb
        beq     lk8
look0   ldy     FILES,pcr
lk1     beq     lk8
        cmpb    F.NUM,y
        beq     lk9
        ldy     F.NEXT,y
        bra     lk1
lk8     lda     #1
        tsta
lk9     rts
* the same, which must be there
find    bsr     look
        bne     bad52
        cmpy    CUR,pcr         what it has now is the output's
        bne     fi9
        ldb     F.MODE,y
        cmpb    #M.RND
        beq     fi9
        ldx     <OCNT
        stx     F.OCNT,y
fi9     rts

* ------------------------------------------------------------ PRINT #
* fout(n): the output goes there up to fend; foutw: WRITE's, which knows no WIDTH; lpout:
* LPRINT's
r_lpout clrb
        lbsr    look0
        beq     lo2
        leax    prname,pcr
        ldd     #3
        pshs    d
        pshs    x
        tfr     s,x
        ldd     #128
        std     OLEN,pcr
        lda     #M.OUT
        sta     OFL,pcr
        clrd
        std     ONUM,pcr
        lda     #$FF
        sta     WRT,pcr
        lbsr    opens
        leas    4,s
        ldd     #80
        std     F.WID,y
lo2     clr     WRT,pcr
        bra     fo1
prname  fcc     /PRN/
r_foutw lda     #1
        bra     fo0
r_fout  clra
fo0     sta     WRT,pcr
        puls    d
        bsr     find
fo1     lda     F.MODE,y
        cmpa    #M.IN
        beq     bad54
        cmpa    #M.BIN
        beq     bad54
        ldb     F.DEV,y
        cmpb    #1
        beq     fo9
        cmpb    #4
        beq     fo1a
        cmpa    #M.RND
        bne     fo2
fo1a    lbsr    flush
fo2     ldq     <OCNT
        stq     SAVED,pcr
        ldd     <WID
        std     SAVED+4,pcr
        lda     <TTY
        sta     SAVED+6,pcr
        sty     CUR,pcr
        clr     <TTY
        lda     F.DEV,y
        cmpa    #2
        bne     fo3
        inc     <TTY            a device gets its lines as they end
fo3     ldd     F.POS,y
        std     <POS
        ldd     F.WID,y
        tst     WRT,pcr
        beq     fo4
        clrd
fo4     std     <WID
        clrd
        std     <OCNT
        bsr     inmem
        bne     fo5
        lda     #$80
        sta     <OUTP
        bra     fo9
fo5     ldd     F.OCNT,y
        std     <OCNT
        leax    F.BUF,y
        stx     <OUTA
        lda     F.PATH,y
        sta     <OUTP
fo9     lbra    ftend
* does its output go to memory? EQ: to a record, or, as it is for NUL, nowhere
inmem   lda     F.DEV,y
        cmpa    #4
        beq     im9
        lda     F.MODE,y
        cmpa    #M.RND
im9     rts
r_fend  bsr     desel
        bra     fo9
* the end of WRITE: a record is filled with blanks
r_fwend ldy     CUR,pcr
        beq     fw8
        lda     F.MODE,y
        cmpa    #M.RND
        bne     fw8
        lbsr    flush
fw1     ldd     F.IX,y
        addd    #2
        cmpd    F.LEN,y
        bhs     fw8
        lda     #32
        bsr     recc
        bra     fw1
fw8     lbsr    newline
        bra     r_fend
desel   ldy     CUR,pcr
        beq     de9
        bsr     inmem
        beq     de1
        tst     <TTY
        beq     de2
de1     lbsr    flush
de2     bsr     inmem
        beq     de3
        ldd     <OCNT
        std     F.OCNT,y
de3     ldd     <POS
        std     F.POS,y
        ldq     SAVED,pcr
        stq     <OCNT
        ldd     SAVED+4,pcr
        std     <WID
        lda     SAVED+6,pcr
        sta     <TTY
        ldx     #OUTBUF
        stx     <OUTA
        lda     #1
        sta     <OUTP
        clrd
        std     CUR,pcr
de9     rts
* Y characters of OUTBUF go to the record
recput  tfr     y,w
        ldy     CUR,pcr
        lda     F.DEV,y
        cmpa    #4
        beq     rp9
        ldx     #OUTBUF
rp1     lda     ,x+
        bsr     recc
        decw
        bne     rp1
rp9     rts
recc    pshs    a,x
        ldd     F.IX,y
        cmpd    F.LEN,y
        bhs     bad50
        leax    d,y
        incd
        std     F.IX,y
        lda     ,s
        sta     F.BUF,x
        puls    a,x,pc
bad50   ldb     #50
        bra     err

* ------------------------------------------------------------ OPEN and CLOSE
* open(name, n, length, mode + 16 * access); opn2(mode, n, name, length)
r_open  puls    d
        stb     OFL,pcr
        puls    d
        std     OLEN,pcr
        puls    d
        std     ONUM,pcr
        ldx     ,s
        lbsr    opens
        ldx     ,s
        lbsr    spop
        leas    2,s
        lbra    ftend
r_opn2  puls    d
        std     OLEN,pcr
        ldd     4,s
        stb     OFL,pcr
        ldd     2,s
        std     ONUM,pcr
        ldx     ,s
        lbsr    opens
        ldx     ,s
        lbsr    spop
        leas    6,s
        lbra    ftend
* fmode(s): the mode by its first letter
r_fmode ldx     ,s
        ldd     2,x
        beq     bad54
        lda     [,x]
        anda    #$DF
        leax    letters,pcr
        ldb     #1
fm1     cmpa    ,x+
        beq     fm2
        incb
        cmpb    #5
        bls     fm1
        bra     bad54
fm2     clra
        pshs    d
        ldx     2,s
        lbsr    spop
        puls    d
        leas    2,s
        lbra    ftres
letters fcc     /IOABR/
* the file of string X, by OFL, OLEN and ONUM: Y
opens   ldd     ONUM,pcr
        tsta
        bne     bad52
        tstb
        bne     op1
        inc     WRT,pcr         only LPRINT has 0
        bne     bad52
        pshs    x
        clra
        lbsr    look0
        bra     op1a
op1     pshs    x
        lbsr    look
op1a    puls    x
        pshs    cc
        ldd     OLEN,pcr
        ble     bad5
        puls    cc
        beq     bad55
        lbsr    rawname
        ldd     ,x
        cmpa    #13
        beq     bad52
        lbsr    device          A: what F.DEV will be
        pshs    a
        bne     op2
        lbsr    check
op2     lda     OFL,pcr
        anda    #15
        ldx     #256
        cmpa    #M.RND
        bne     op3
        ldx     OLEN,pcr
op3     cmpa    #M.BIN
        bne     op4
        ldx     #0
op4     leax    F.BUF,x
        tfr     x,d
        tstd
        bmi     bad7
        lbsr    aget
        tfr     x,y
        puls    a
        sta     F.DEV,y
        ldd     ONUM,pcr
        stb     F.NUM,y
        lda     OFL,pcr
        tfr     a,b
        anda    #15
        sta     F.MODE,y
        lsrb
        lsrb
        lsrb
        lsrb
        bne     op5
        ldb     #3
op5     stb     F.ACC,y
        cmpa    #M.RND
        bne     op6
        ldd     OLEN,pcr
        std     F.LEN,y
        std     F.OCNT,y
        lda     #1
        sta     F.AT+3,y
op6     lda     F.DEV,y
        cmpa    #1
        bne     op7
        sta     F.PATH,y        standard output
        bra     oplink
op7     cmpa    #4              NUL
        bne     op7a
        lda     #2
        sta     F.PATH,y
        bra     oplink
op7a    cmpa    #3              the keyboard
        bne     op8
        lda     #2
        sta     F.DEV,y
        bra     oplink
op8     lda     F.MODE,y
        cmpa    #M.IN
        beq     opin
        cmpa    #M.OUT
        beq     opout
* the others are for reading and writing, and made if they are not there
        lda     #3
        bsr     opfile
        bcc     op9
        cmpb    #214
        bne     opmake
        lda     F.MODE,y        a file only to be read
        cmpa    #M.APP
        beq     opfail2
opin    lda     #1
        bsr     opfile
        bcc     oplink
opfail2 bra     opfail
op9     lda     F.MODE,y
        cmpa    #M.APP
        bne     oplink
        lbsr    inuse
        beq     opbusy
        lbsr    atend
        bra     oplink
opout   lda     F.ACC,y
        cmpa    #1
        bne     opo1
        ldb     #214
        bra     opfail
opo1    lda     #2
        bsr     opfile
        bcs     opmake
        lda     F.DEV,y
        bne     oplink
        lbsr    inuse
        beq     opbusy
        pshs    u               what it had goes
        ldx     #0
        ldu     #0
        lda     F.PATH,y
        ldb     #SS.Size
        SYS     I$SetStt
        puls    u
        bcc     oplink
        bra     opfail3
opmake  cmpb    #216
        bne     opfail
        ldx     #WORK
        lda     #3
        ldb     #$0B            the owner's to read and write, others' to read
        SYS     I$Create
        bcs     opfail
        lbsr    opened
oplink  ldx     FILES,pcr
        stx     F.NEXT,y
        sty     FILES,pcr
        rts
* no: OS-9's error B
opbusy  ldb     #55
        bra     opfail4
opfail3 bsr     map
        bra     opfail4
opfail  lbsr    why
        bra     opfail5
opfail4 pshs    b
        lda     F.PATH,y
        SYS     I$Close
        puls    b
opfail5 pshs    b
        tfr     y,x
        lbsr    agive
        puls    b
        bra     err
bad55   ldb     #55
        bra     err
bad7    ldb     #7
        bra     err
bad64   ldb     #64
        bra     err
* the file of WORK, for A: carry and B, or it is in F.PATH
opfile  ldx     #WORK
        SYS     I$Open
        bcs     of9
opened  sta     F.PATH,y
        lbsr    ident
        lda     OPT,pcr
        cmpa    #1              only disks have files
        beq     of1
        lda     #2
        sta     F.DEV,y
of1     leax    OPT+$14,pcr
        ldd     ,x
        std     F.ID,y
        lda     2,x
        sta     F.ID+2,y
        ldd     10,x
        std     F.ID+3,y
        andcc   #$FE
of9     rts
* what makes it this file: where it is on its disk, OPT+$14, and the disk's table, OPT+$1E
ident   pshs    a,x,y
        leax    OPT,pcr
        clrb                    SS.Opt
        SYS     I$GetStt
        puls    a,x,y,pc
* is the file last looked at open already? EQ
inuse   ldx     FILES,pcr
iu1     beq     iu8
        tst     F.DEV,x
        bne     iu2
        ldd     F.ID,x
        cmpd    OPT+$14,pcr
        bne     iu2
        lda     F.ID+2,x
        cmpa    OPT+$16,pcr
        bne     iu2
        ldd     F.ID+3,x
        cmpd    OPT+$1E,pcr
        beq     iu9
iu2     ldx     F.NEXT,x
        bra     iu1
iu8     lda     #1
iu9     rts
* to the end for APPEND, or to a Control-Z in the last 128 bytes
atend   pshs    u
        lda     F.PATH,y
        ldb     #SS.Size
        SYS     I$GetStt
        bcs     ae9
        tfr     x,d
        tfr     u,w
        stq     QV,pcr
        subw    #128
        sbcd    #0
        bcc     ae1
        clrd
        clrw
ae1     tfr     d,x
        tfr     w,u
        pshs    x,u
        lda     F.PATH,y
        SYS     I$Seek
        bcs     ae8
        leax    F.BUF,y
        pshs    y
        ldy     #128
        SYS     I$Read
        tfr     y,w
        puls    y
        bcs     ae5             nothing there
        leax    F.BUF,y
ae2     lda     ,x+
        cmpa    #26
        beq     ae4
        decw
        bne     ae2
ae5     leas    4,s
        ldq     QV,pcr
        bra     ae6
ae4     leax    -F.BUF-1,x
        pshs    y
        tfr     x,d
        subd    ,s++
        tfr     d,w
        clrd
        addw    2,s
        adcd    ,s
        leas    4,s
ae6     tfr     d,x
        tfr     w,u
        lda     F.PATH,y
        SYS     I$Seek
        puls    u,pc
ae8     leas    4,s
ae9     puls    u,pc
* the characters of string X, less blanks at the end, in WORK, and behind them 13
rawname pshs    y
        ldy     #WORK
        bsr     raw1
        puls    y,pc
raw1    ldw     2,x
        ldx     ,x
rn1     tstw
        beq     rn2
        pshs    x
        addr    w,x
        lda     -1,x
        puls    x
        cmpa    #32
        bne     rn2
        decw
        bra     rn1
rn2     cmpw    #120
        bhi     bad64
        tfm     x+,y+
        lda     #13
        sta     ,y
        ldx     #WORK
        rts
* is WORK a device by one of BASIC's names? A: 0 no, 1 standard output, 3 the keyboard, 4
* none, 2 the printer, whose name for OS-9 WORK is then
device  pshs    y
        leay    devs,pcr
dv1     lda     ,y+             the kind
        beq     dv9
        ldx     #WORK
dv2     ldb     ,x+
        cmpb    #'a
        blo     dv3
        cmpb    #'z
        bhi     dv3
        subb    #32
dv3     cmpb    ,y+
        bne     dv4
        cmpb    #13
        bne     dv2
        tfr     a,b             it is
        cmpa    #7
        beq     bad68
        lda     OFL,pcr
        anda    #15
        cmpb    #3
        bne     dv5
        cmpa    #M.IN
        bne     bad54
        bra     dv8
dv5     cmpb    #4              NUL is for all
        beq     dv6
        cmpa    #M.OUT
        bne     bad54
dv6     cmpb    #1
        beq     dv8
        cmpb    #4
        beq     dv8
        ldd     #$2F70          /p
        std     WORK
        lda     #13
        sta     WORK+2
        ldb     #2
dv8     tfr     b,a
dv9     tsta
        puls    y,pc
dv4     leay    -1,y            on to the next name
dv4a    ldb     ,y+
        cmpb    #13
        bne     dv4a
        bra     dv1
bad68   ldb     #68
        bra     err
devs    fcb     1
        fcc     /SCRN:/
        fcb     13,1
        fcc     /CONS:/
        fcb     13,1
        fcc     /CON/
        fcb     13,3
        fcc     /KYBD:/
        fcb     13,5
        fcc     /LPT1:/
        fcb     13,5
        fcc     /LPT1/
        fcb     13,5
        fcc     /PRN/
        fcb     13,4
        fcc     /NUL/
        fcb     13,7
        fcc     /LPT2:/
        fcb     13,7
        fcc     /LPT3:/
        fcb     13,7
        fcc     /COM1:/
        fcb     13,7
        fcc     /COM2:/
        fcb     13,0
* are the characters of WORK those of a file's name? \ becomes /; checkp: * and ? may be
* there, and carry says that one is
check   ldx     #WORK
ck0     bsr     checkp
        bcs     bad64
        rts
checkp  pshs    x
        clr     ,-s
cp1     lda     ,x+
        cmpa    #13
        beq     cp9
        cmpa    #'\
        bne     cp2
        lda     #'/
        sta     -1,x
cp2     cmpa    #'*
        beq     cp5
        cmpa    #'?
        beq     cp5
        cmpa    #'-
        blo     cp4
        cmpa    #'9             - . / 0 to 9
        bls     cp1
        cmpa    #'@
        blo     bad64
        cmpa    #'Z
        bls     cp1
        cmpa    #'_
        beq     cp1
        cmpa    #'a
        blo     bad64
        cmpa    #'z
        bls     cp1
        cmpa    #'~
        beq     cp1
        bra     bad64
cp4     cmpa    #'$
        beq     cp1
        bra     bad64
cp5     inc     ,s
        bra     cp1
cp9     tst     ,s+
        beq     cp9a
        orcc    #1
        puls    x,pc
cp9a    andcc   #$FE
        puls    x,pc
* OS-9's error B in opening or making the file of WORK, as BASIC's: if it is not there
* the folder may be what is not
why     cmpb    #216
        bne     map
        pshs    y
        bsr     folder
        beq     wh8
        lda     #13
        ldb     ,y
        sta     ,y
        pshs    b,y
        ldx     #WORK
        lda     #$81
        SYS     I$Open
        bcs     wh7
        SYS     I$Close
        puls    b,y
        stb     ,y
wh8     ldb     #53
        puls    y,pc
wh7     puls    b,y
        stb     ,y
        ldb     #76
        puls    y,pc
* the last / of WORK that is not its first character: Y; EQ: none
folder  ldx     #WORK
        ldy     #0
        lda     ,x+
fl1     lda     ,x+
        cmpa    #13
        beq     fl2
        cmpa    #'/
        bne     fl1
        leay    -1,x
        bra     fl1
fl2     cmpy    #0
        rts

* close(n): one that is not open is no error; closa: all
r_close puls    d
        lbsr    look
        bne     cl0
        bsr     closef
        tstb
        bne     err
cl0     lbra    ftend
r_closa bsr     closall
        tstb
        bne     err
        bra     cl0
closall lbsr    desel
        clr     ,-s
ca1     ldy     FILES,pcr
        beq     ca9
        bsr     closef
        tstb
        beq     ca1
        stb     ,s
        bra     ca1
ca9     puls    b,pc
* file Y: B is 0 or BASIC's error
closef  clr     ,-s
        lda     F.MODE,y
        cmpa    #M.OUT
        blo     cf2
        cmpa    #M.APP
        bhi     cf2
        bsr     sync
        bcc     cf2
        lbsr    map
        stb     ,s
cf2     lda     F.PATH,y
        cmpa    #2
        bls     cf3
        SYS     I$Close
        bcc     cf3
        lbsr    map
        stb     ,s
cf3     cmpy    CNTR,pcr
        bne     cf3a
        clrd
        std     CNTR,pcr
cf3a    leax    FILES,pcr       out of the list
cf4     cmpy    ,x
        beq     cf5
        ldx     ,x
        bra     cf4
cf5     ldd     F.NEXT,y
        std     ,x
        ldx     F.FLD,y         FIELD's variables are empty from here on
cf6     beq     cf9
        pshs    x
        lda     #16
        leax    2,x
cf7     pshs    a
        ldw     ,x++
        beq     cf8
        bsr     infile
        bcs     cf8
        clrd
        ifdef   M6809
        pshs    x
        ldx     <W9
        std     ,x
        std     2,x
        puls    x
        else
        std     ,w
        std     2,w
        endc
cf8     puls    a
        deca
        bne     cf7
        puls    x
        ldd     ,x
        pshs    d
        pshs    y
        lbsr    agive
        puls    y
        puls    x
        cmpx    #0
        bra     cf6
cf9     tfr     y,x
        lbsr    agive
        puls    b,pc
* are the characters of descriptor W in the record of Y? If not, carry
infile  pshs    x
        ldd     ,w
        subr    y,d
        subd    #F.BUF
        bcs     if9
        cmpd    F.LEN,y
        bhi     if8
        andcc   #$FE
        puls    x,pc
if8     orcc    #1
if9     puls    x,pc
* what a file for output has waiting is written: carry and OS-9's error
sync    ldd     F.OCNT,y
        beq     sy8
        pshs    y
        leax    F.BUF,y
        lda     F.PATH,y
        ldy     F.OCNT,y
        SYS     I$Write
        puls    y
        ldd     #0              (the carry stays)
        std     F.OCNT,y
        rts
sy8     andcc   #$FE
        rts

* ------------------------------------------------------------ INPUT #
* the next character of Y, or carry
gc      ldw     F.IX,y
        cmpw    F.OCNT,y
        bhs     gc2
gc1     leax    F.BUF,y
        ifdef   M6809
        ldd     <W9
        lda     d,x             (B is lost)
        else
        lda     w,x
        endc
        incw
        stw     F.IX,y
        cmpa    #26
        beq     gc5
gc3     andcc   #$FE
        rts
gc5     ldb     F.MODE,y        Control-Z ends a text
        cmpb    #M.IN
        bne     gc3
        decw
        stw     F.IX,y
gc9     orcc    #1
        rts
gc2     lbsr    inmem
        beq     gc9
        lda     F.PATH,y
        bne     gc4
        lbsr    flush
        lda     F.PATH,y
gc4     clrw
        stw     F.IX,y
        stw     F.OCNT,y
        leax    F.BUF,y
        tst     F.DEV,y
        pshs    y
        bne     gc6
        ldy     #256
        SYS     I$Read
        bra     gc7
gc6     ldy     #256            a device: a line
        SYS     I$ReadLn
gc7     bcs     gc8
        tfr     y,d
        puls    y
        std     F.OCNT,y
        beq     gc9
        clrw
        bra     gc1
gc8     puls    y
        cmpb    #211
        beq     gc9
        lbra    oerr
unget   ldd     F.IX,y
        decd
        std     F.IX,y
        rts
* the same without CHR$(0)s
gcn     bsr     gc
        bcs     gn9
        tsta
        beq     gcn
gn9     rts
* the end of a RANDOM file's record, or of a file
past    ldb     #62
        lda     F.MODE,y
        cmpa    #M.RND
        bne     pa1
        tst     F.PAST,y
        bne     pa1
        ldb     #50
pa1     bra     err
* the file of number D, for reading text
rdr     lbsr    find
        lda     F.MODE,y
        ldb     #62             (QBasic's word for it)
        cmpa    #M.OUT
        beq     pa1
        cmpa    #M.APP
        beq     pa1
        cmpa    #M.BIN
        beq     bad54
        cmpa    #M.RND
        rts
* A string of unknown length grows at the end of the string space; T1 is behind it. sput
* appends A, send makes a string of it: D
sbeg    ldd     <ARRB
        subd    <SPTR
        cmpd    #1024
        bhs     sb1
        lbsr    sgc
sb1     ldd     <SPTR
        addd    #4
        std     <T1
        cmpd    <ARRB
        bhi     bad14
        rts
sput    ldx     <T1
        cmpx    <ARRB
        bhs     sb2
sb3     sta     ,x+
        stx     <T1
        rts
sb2     pshs    a               no more room: is there any to be had?
        bsr     sgot
        lbsr    snew
        lbsr    sgc
        ldx     <TSP
        leax    -4,x
        stx     <TSP
        ldd     ,x
        addd    2,x
        cmpd    <ARRB
        bhs     bad14
        std     <T1
        ldd     ,x
        subd    #4
        std     <SPTR
        ldx     <T1
        puls    a
        bra     sb3
bad14   ldb     #14
        bra     err
sgot    ldd     <T1             its length so far
        subd    <SPTR
        subd    #4
        rts
send    bsr     sgot
        lbsr    snew            it is where the characters are
        ldd     <TDES
        rts

* ffld(n, string?): the next field as a string
r_ffld  puls    d
        stb     ISS,pcr
        puls    d
        bsr     rdr
        bsr     sbeg
ff1     bsr     gcn
        bcs     past
        cmpa    #32
        beq     ff1
        tst     ISS,pcr
        beq     ff3
        cmpa    #'"
        bne     ff3
ff2     bsr     gcn             in quotes: up to the next one, over lines too
        bcs     ff2e
        cmpa    #'"
        beq     ff2q
        bsr     sput
        bra     ff2
ff2e    lda     F.MODE,y
        cmpa    #M.RND
        beq     past
        bra     ff9
ff2q    bsr     gcn
        bsr     ffend
        bra     ff9
ff3     cmpa    #',
        beq     ff6
        cmpa    #10
        beq     ff6
        cmpa    #13
        beq     ff6
        cmpa    #32
        bne     ff4
        tst     ISS,pcr         a blank ends a number
        beq     ff6
ff4     bsr     sput
        bsr     gcn
        bcc     ff3
        lda     F.MODE,y
        cmpa    #M.RND
        beq     past
        bra     ff7
ff6     andcc   #$FE
        bsr     ffend
ff7     tst     ISS,pcr
        beq     ff9
ff8     bsr     sgot            without the blanks at the end
        beq     ff9
        ldx     <T1
        lda     ,-x
        cmpa    #32
        bne     ff9
        stx     <T1
        bra     ff8
ff9     bsr     send
        lbra    ftres
* behind a field: blanks, and a comma or the line's end
ffend   bcs     fe9
        cmpa    #32
        bne     fe1
        bsr     gcn
        bra     ffend
fe1     cmpa    #',
        beq     fe9
        cmpa    #10
        beq     fe9
        cmpa    #13
        bne     unget
fe2     lbsr    gc
        bcs     fe9
        cmpa    #10
        bne     unget
fe9     rts
* fline(n): the rest of the line
r_fline puls    d
        bsr     rdr
        bsr     sbeg
        bsr     gcn
        bcs     past
fn1     cmpa    #10
        beq     ff9
        cmpa    #13
        beq     fn2
        lbsr    sput
        bsr     gcn
        bcc     fn1
        bra     ff2e
fn2     bsr     fe2
        bra     ff9
* finch(how many, n): INPUT$
r_finch puls    d
        lbsr    find
        lda     F.MODE,y
        cmpa    #M.BIN
        beq     fc5
        ldd     ,s
        lbmi    bad5
        beq     fc3
        ldb     F.NUM,y
        clra
        lbsr    rdr
fc3     lbsr    sbeg
fc1     ldd     ,s
        beq     fc2
        decd
        std     ,s
        lbsr    gc
        bcs     past
        lbsr    sput
        bra     fc1
fc2     leas    2,s
        bra     ff9
fc5     ldd     ,s
        lbmi    bad5
        lbsr    snew
        ldd     <SLEN
        lbsr    getat
        ldx     <TDES
        std     2,x
        leas    2,s
        tfr     x,d
        lbra    ftres

* ------------------------------------------------------------ GET and PUT
* the place where Y is to be read or written
goat    lda     F.DEV,y
        cmpa    #4
        beq     go9
        pshs    x,u
        ldq     F.AT,y
        ldb     F.MODE,y
        cmpb    #M.RND
        beq     go1
        ldd     F.AT,y
        bra     go2
go1     ldq     F.AT,y          (record - 1) * length
        subw    #1
        sbcd    #0
        bsr     times
go2     tfr     d,x
        tfr     w,u
        tstd
        bmi     bad63
        lda     F.PATH,y
        SYS     I$Seek
        bcs     oerr
        puls    x,u,pc
go9     rts
bad63   ldb     #63
        bra     err
* Q times the record's length
times   pshsw
        pshs    d
        ldd     F.LEN,y
        muld    2,s
        stq     QV,pcr
        tim     #$80;2,s        the low half counted as less than 0
        beq     tm1
        ldd     QV,pcr
        addd    F.LEN,y
        std     QV,pcr
tm1     ldd     ,s
        muld    F.LEN,y
        tstd
        bne     bad63
        tstw
        bmi     bad63
        tfr     w,d
        addd    QV,pcr
        bvs     bad63
        std     QV,pcr
        leas    4,s
        ldq     QV,pcr
        rts
* D bytes to X: D is how many there were; the others are 0
getat   pshs    d,x
        lda     F.ACC,y
        bita    #1
        beq     bad75
        clr     F.PAST,y
        clrd
        pshs    d               what came
        bsr     goat
        lda     F.DEV,y
        cmpa    #4
        beq     ga2
        ldd     2,s
        beq     ga2
        pshs    y
        lda     F.PATH,y
        ldy     4,s
        SYS     I$Read
        tfr     y,w
        puls    y
        bcc     ga1
        cmpb    #211
        bne     oerr
        clrw
ga1     stw     ,s
ga2     ldd     2,s
        subd    ,s
        beq     ga4
        inc     F.PAST,y
        tfr     d,w
        ldd     ,s
        ldx     4,s
        leax    d,x
        clr     ,-s
        tfm     s,x+
        leas    1,s
ga4     ldd     ,s
        leas    6,s
* it has moved by D bytes, or to the next record
moved   pshs    d
        tfr     d,w
        lda     F.MODE,y
        cmpa    #M.RND
        bne     mv1
        clrd
        std     F.IX,y
        ldw     #1
mv1     clrd
        addw    F.AT+2,y
        adcd    F.AT,y
        stq     F.AT,y
        puls    d,pc
bad75   ldb     #75
        bra     err
* D bytes from X; put1 the same without going anywhere
putat   pshs    d
        lda     F.ACC,y
        bita    #2
        beq     bad75
        clr     F.PAST,y
        bsr     goat
        puls    d
        bsr     put1
        bra     moved
put1    cmpd    #0
        beq     p19
        pshs    d,y
        lda     F.DEV,y
        cmpa    #4
        beq     p18
        lda     F.PATH,y
        ldy     ,s
        SYS     I$Write
        bcs     oerr
p18     puls    d,y
p19     rts
* The place on the stack behind the return address, of kind B: 0 none, 1 an INTEGER, 2 a
* LONG, 3 a SINGLE. It is Q, and is dropped; carry if there is none
placed  tstb
        bne     pl0
        orcc    #1
        rts
pl0     decb
        bne     pl1
        puls    x
        puls    d
        tfr     d,w
        sexw
pl8     andcc   #$FE
        jmp     ,x
pl1     decb
        bne     pl2
        puls    x
        puls    d
        pulsw
        bra     pl8
pl2     puls    x
        puls    d
        std     <T0
        beq     pl9
        lbmi    bad63
        subd    #$2000+158      as many places too far to the left
        lbge    ovf6
        negd
        cmpd    #32
        bhi     pl9
        stb     <T0
        clr     <T0+1
        puls    d
        pulsw
        andcc   #$FE
pl3     bcc     pl4             what was cut off before the last bit
        inc     <T0+1
pl4     lsrd
        rorw
        dec     <T0
        bne     pl3a
        bcc     pl8             the last one says: up, or to even
        tst     <T0+1
        bne     pl5
        ifdef   M6809
        pshs    a
        lda     <W9+1
        bita    #1
        puls    a
        else
        pshsw
        tim     #1;1,s
        pulsw
        endc
        beq     pl8
pl5     addw    #1
        adcd    #0
        bra     pl8
pl3a    bra     pl3
pl9     leas    4,s
        clrd
        clrw
        bra     pl8
ovf6    ldb     #6
        bra     err
* Y goes to place Q, from 1
setat   tstd
        bmi     bad63
        bne     se1
        tstw
        beq     bad63
se1     clr     F.PAST,y
        stq     QV,pcr
        lda     F.MODE,y
        cmpa    #M.RND
        beq     se2
        ldq     QV,pcr
        subw    #1
        sbcd    #0
        bra     se3
se2     ldq     QV,pcr
se3     stq     F.AT,y
        rts
* fgp(n, place, address, length, how): how is 1 for PUT, 2 * the place's kind, 8 for a
* string variable, 16 for none: the record itself
r_fgp   puls    d
        stb     OFL,pcr
        puls    d
        std     OLEN,pcr
        puls    d
        std     ONUM,pcr        the address
        ldb     OFL,pcr
        lsrb
        andb    #3
        bsr     placed
        pshsw                   (the carry stays)
        pshs    d
        ldd     4,s
        pshs    cc
        lbsr    find
        lda     F.MODE,y
        cmpa    #M.BIN
        lblo    bad54
        puls    cc
        puls    d
        pulsw
        leas    2,s
        bcs     gp1
        bsr     setat
gp1     lda     OFL,pcr
        bita    #16
        beq     gp2
        ldb     #40
        lda     F.MODE,y
        cmpa    #M.RND
        bne     err
        leax    F.BUF,y
        ldd     F.LEN,y
        bra     gp4
gp2     bita    #8
        bne     gp5
        ldd     OLEN,pcr
        bsr     onerec
        ldx     ONUM,pcr
gp4     tim     #1;OFL,pcr
        bne     gp4a
        bsr     getat
        lbra    ftend
gp4a    bsr     putat
        lbra    ftend
* may D bytes be a record?
onerec  pshs    d
        lda     F.MODE,y
        cmpa    #M.RND
        bne     or9
        ldb     #56
        ldx     F.FLD,y
        bne     err
        ldd     ,s
        cmpd    F.LEN,y
        bhi     bad59
or9     puls    d,pc
bad59   ldb     #59
        bra     err
* a string that has its own length
gp5     lda     F.MODE,y
        cmpa    #M.RND
        beq     gp7
        ldx     ONUM,pcr
        ldd     2,x
        ldx     ,x
        tim     #1;OFL,pcr
        bne     gp4a
        ldx     ONUM,pcr
        ldd     2,x
        lbsr    snew
        ldd     <SLEN
        bsr     getat
gp6     ldd     ONUM,pcr
        pshs    d
        ldd     <TDES
        pshs    d
        lbra    ftasg
gp7     tim     #1;OFL,pcr
        bne     gp8
        ldd     #2              its length comes before it
        bsr     onerec
        leax    QV,pcr
        bsr     getat
        ldd     F.LEN,y
        subd    #2
        cmpd    QV,pcr
        blo     bad59
        ldd     QV,pcr
        lbsr    snew
        ldd     <SLEN
        beq     gp6
        pshs    y
        lda     F.PATH,y
        ldy     <SLEN
        SYS     I$Read
        tfr     y,d
        puls    y
        bcc     gp7a
        clrd
gp7a    cmpd    <SLEN
        beq     gp6
        inc     F.PAST,y
        bra     gp6
gp8     ldx     ONUM,pcr
        ldd     2,x
        addd    #2
        bsr     onerec
        lda     F.ACC,y
        bita    #2
        beq     bad75
        bsr     goat
        ldx     ONUM,pcr
        ldd     2,x
        std     QV,pcr
        leax    QV,pcr
        ldd     #2
        bsr     put1
        ldx     ONUM,pcr
        ldd     2,x
        ldx     ,x
        bsr     put1
        clr     F.PAST,y
        bsr     moved
        lbra    ftend

* field0(n), then fielda(width, variable) for each
r_field0 puls   d
        lbsr    look
        bne     bad54
        lda     F.MODE,y
        cmpa    #M.RND
        bne     bad54
        sty     CNTR,pcr
        clrd
        std     FOFF,pcr
        lbra    ftend
r_fielda ldy    CNTR,pcr
        beq     bad54
        ldd     2,s
        lbmi    bad5
        addd    FOFF,pcr
        cmpd    F.LEN,y
        bhi     bad50
        clrd
        std     SLOT,pcr
        leax    F.FLD,y         a place in the list: its own, or a free one
fa1     ldx     ,x
        beq     fa4
        pshs    x
        leax    2,x
        lda     #16
        sta     WRT,pcr
fa2     ldw     ,x
        beq     fa3
        cmpw    2,s
        beq     fa6
        lbsr    infile
        bcc     fa5
fa3     stx     SLOT,pcr
fa5     leax    2,x
        dec     WRT,pcr
        bne     fa2
        puls    x
        bra     fa1
fa6     stx     SLOT,pcr
        puls    x
fa4     ldx     SLOT,pcr
        bne     fa8
        pshs    y               another block of 16
        ldd     #34
        lbsr    aget
        puls    y
        ldd     F.FLD,y
        std     ,x
        stx     F.FLD,y
        leax    2,x
fa8     ldd     ,s
        std     ,x
        ldx     ,s
        lbsr    sfree
        ldd     FOFF,pcr
        leax    F.BUF,y
        leax    d,x
        tfr     x,d
        ldx     ,s
        std     ,x
        ldd     2,s
        std     2,x
        addd    FOFF,pcr
        std     FOFF,pcr
        leas    4,s
        lbra    ftend

* ------------------------------------------------------------ where a file is
* where Y, a text, is to go on, from 0: Q
tpos    lda     F.DEV,y
        bne     tp0
        pshs    u
        lda     F.PATH,y
        ldb     #SS.Pos
        SYS     I$GetStt
        tfr     x,d
        tfr     u,w
        puls    u
        stq     QV,pcr
        lda     F.MODE,y
        cmpa    #M.IN
        beq     tp1
        ldd     QV,pcr
        addw    F.OCNT,y
        adcd    #0
        rts
tp1     ldd     QV,pcr
        subw    F.OCNT,y
        sbcd    #0
        addw    F.IX,y
        adcd    #0
        rts
tp0     clrd
        clrw
        rts
* standard output and the keyboard have none of this
isdisk  lda     F.DEV,y
        cmpa    #1
        beq     bad5
        lda     F.PATH,y
        beq     bad5
        rts
r_eof   puls    d
        lbsr    find
        lda     F.MODE,y
        cmpa    #M.BIN
        blo     eo1
        ldb     F.PAST,y
        beq     eo8
eo7     ldd     #TRUE
        lbra    ftres
eo8     clrd
        lbra    ftres
eo1     cmpa    #M.IN
        bne     bad54
        bsr     isdisk
        lbsr    gc
        bcs     eo7
        lbsr    unget
        bra     eo8
* the last record or byte got or put; or a text's blocks of 128
r_loc   puls    d
        lbsr    find
        bsr     isdisk
        lda     F.MODE,y
        cmpa    #M.BIN
        beq     lc8
        blo     lc1
        ldq     F.AT,y
        subw    #1
        sbcd    #0
long    pshsw
        lbra    ftres
lc8     ldq     F.AT,y
        bra     long
lc1     bsr     tpos
        stq     QV,pcr
        lda     F.MODE,y
        cmpa    #M.IN
        bne     lc3
        ldd     QV,pcr
        bne     lc2
        tstw
        bne     lc2
        ldw     #1
        bra     long
lc2     addw    #127
        adcd    #0
        bra     lc4
lc3     ldd     QV,pcr
lc4     ldx     #7
lc5     lsrd
        rorw
        leax    -1,x
        bne     lc5
        bra     long
r_lof   puls    d
        lbsr    find
        bsr     isdisk
        lda     F.DEV,y
        bne     lf9
        pshs    u
        lda     F.PATH,y
        ldb     #SS.Size
        SYS     I$GetStt
        tfr     u,w
        puls    u
        lbcs    oerr
        pshsw
        pshs    x
        lda     F.MODE,y        and what waits is in it too
        cmpa    #M.OUT
        beq     lf1
        cmpa    #M.APP
        bne     lf2
lf1     lbsr    tpos
        stq     QV,pcr
        subw    2,s
        sbcd    ,s
        bcs     lf2
        leas    4,s
        ldq     QV,pcr
        bra     long
lf2     puls    d
        pulsw
        bra     long
lf9     clrd
        clrw
        bra     long
* seek(n): where the next GET or PUT, or character, will be
r_seek  puls    d
        lbsr    find
        lda     F.MODE,y
        cmpa    #M.RND
        beq     lc8
        cmpa    #M.BIN
        bne     sk1
        ldq     F.AT,y
        bra     sk2
sk1     lda     F.DEV,y
        bne     lf9
        lbsr    tpos
sk2     addw    #1
        adcd    #0
        bra     long
* fseek(n, place, its kind): SEEK
r_fseek puls    d
        lbsr    placed
        stq     QV,pcr
        puls    d
        pshsw
        lbsr    find
        lda     F.MODE,y
        cmpa    #M.BIN
        blo     sk5
        pulsw
        ldd     QV,pcr
        lbsr    setat
        lbra    ftend
sk5     pulsw
        ldd     QV,pcr
        bmi     bad63
        bne     sk6
        tstw
        beq     bad63
sk6     subw    #1
        sbcd    #0
        stq     QV,pcr
        lda     F.DEV,y
        bne     sk9
        lda     F.MODE,y
        cmpa    #M.IN
        bne     sk7
        clrd
        std     F.IX,y
        std     F.OCNT,y
        bra     sk8
sk7     lbsr    sync
        bcs     oerr
sk8     pshs    u
        ldx     QV,pcr
        ldu     QV+2,pcr
        lda     F.PATH,y
        SYS     I$Seek
        puls    u
        bcs     oerr
sk9     lbra    ftend
* two variables, at T1 and T2, change places: they do in FIELD's lists too
swapped ldy     FILES,pcr
sw1     beq     sw9
        ldx     F.FLD,y
sw2     beq     sw8
        ldu     ,x++
        lda     #16
sw3     ldw     ,x
        cmpw    <T1
        bne     sw4
        ldw     <T2
        bra     sw5
sw4     cmpw    <T2
        bne     sw6
        ldw     <T1
sw5     stw     ,x
sw6     leax    2,x
        deca
        bne     sw3
        tfr     u,x
        cmpx    #0
        bra     sw2
sw8     ldy     F.NEXT,y
        bra     sw1
sw9     rts
* FREEFILE
r_free  clrd
fr1     addd    #1
        pshs    d
        lbsr    look
        puls    d
        beq     fr1
        lbra    ftres
* fattr(n, 1: how it was opened, 2: OS-9's path)
r_fattr puls    x
        puls    d
        pshs    x
        lbsr    find
        puls    d
        cmpd    #2
        beq     fa21
        cmpd    #1
        bne     bad5
        ldb     F.MODE,y
        leax    mnums-1,pcr
        ldb     b,x
        bra     fa22
fa21    ldb     F.PATH,y
fa22    clra
        lbra    ftres
mnums   fcb     1,2,8,32,4
* fwid(n, columns): WIDTH
r_fwid  puls    x
        puls    d
        pshs    x
        lbsr    find
        puls    d
        tsta
        bne     bad5
        tstb
        beq     bad5
        std     F.WID,y
        lbra    ftend
* fchk(n): it must be open: LOCK, UNLOCK
r_fchk  puls    d
        lbsr    find
        lbra    ftend

* ------------------------------------------------------------ names and folders
* the string on top in WORK: X
oneraw  ldx     2,s
        lbsr    rawname
        ldx     2,s
        lbsr    spop
        puls    x
        leas    2,s
        pshs    x
        ldx     #WORK
        rts
* what file is X? OPT says, or carry and OS-9's error
which   lda     #1
        SYS     I$Open
        bcs     wi9
        lbsr    ident
        SYS     I$Close
        andcc   #$FE
wi9     rts
* is X a folder? EQ
isfold  pshs    b,x
        lda     #$81
        SYS     I$Open
        bcs     isf8
        SYS     I$Close
        clra
isf8    lda     #0
        rola
        tsta
        puls    b,x,pc
* the file of WORK is deleted: B is 0, BASIC's error, or $FF if it is a folder
del     ldx     #WORK
        bsr     which
        bcs     dl1
        lbsr    inuse
        beq     dl55
        ldx     #WORK
        SYS     I$Delete
        bcs     dl2
        clrb
        rts
dl55    ldb     #55
        rts
dl1     cmpb    #214
        bne     dl2
        ldx     #WORK
        bsr     isfold
        bne     dl2
        ldb     #$FF
        rts
dl2     lbra    why
r_kill  bsr     oneraw
        lbsr    checkp
        bcs     ki1
        bsr     del
        cmpb    #$FF
        bne     ki0
        ldb     #53
ki0     tstb
        bne     err
        lbra    ftend
ki1     lbsr    split
        clr     ISDIR,pcr       here: one was found
ki2     lbsr    entry
        bcs     ki8
        lbsr    match
        bne     ki2
        ldx     DAT,pcr         its name goes behind the folder's
        cmpx    #WORK
        beq     ki3
        lda     #'/
        sta     ,x+
ki3     leay    OPT,pcr
ki4     lda     ,y+
        sta     ,x+
        cmpa    #13
        bne     ki4
        bsr     del
        cmpb    #$FF
        beq     ki2
        tstb
        bne     ki9
        inc     ISDIR,pcr
        bra     ki2
ki8     ldb     #53
        tst     ISDIR,pcr
        beq     ki9
        clrb
ki9     lda     PA,pcr
        pshs    b
        SYS     I$Close
        puls    b
        bra     ki0
* WORK is a folder and a pattern: the pattern goes to NAM2, the folder is open at PA. DAT
* is where the folder's name ends
split   lbsr    folder
        bne     sl1
        ldx     #WORK
        stx     DAT,pcr
        bra     sl2
sl1     sty     DAT,pcr
        leax    1,y
sl2     leay    NAM2,pcr
sl3     lda     ,x+
        sta     ,y+
        cmpa    #13
        bne     sl3
        ldx     DAT,pcr
        lda     #13
        sta     ,x
sl4     ldx     #WORK
        cmpx    DAT,pcr
        bne     sl5
        leax    here,pcr
sl5     lda     #$81
        SYS     I$Open
        bcs     sl9
        sta     PA,pcr
        rts
sl9     ldb     #76
        bra     err
here    fcc     /./
        fcb     13
* the next name in PA: in OPT, and 13 behind it; carry: no more
entry   lda     PA,pcr
        leax    OPT,pcr
        ldy     #32
        SYS     I$Read
        bcs     en9
        ldb     OPT,pcr
        beq     entry
        cmpb    #$AE            .
        beq     entry
        cmpb    #'.
        bne     en1
        ldb     OPT+1,pcr
        cmpb    #$AE            ..
        beq     entry
en1     lda     ,x+
        bpl     en1
        anda    #$7F
        sta     -1,x
        lda     #13
        sta     ,x
        andcc   #$FE
en9     rts
* does the name in OPT match the pattern in NAM2? EQ. As in DOS NAME.* is also NAME
match   leax    NAM2,pcr
        bsr     mt0
        beq     mt9
        leax    OPT,pcr
mta     lda     ,x+
        cmpa    #'.
        beq     mt8
        cmpa    #13
        bne     mta
        leax    NAM2,pcr
mtb     lda     ,x+
        cmpa    #13
        bne     mtb
        lda     -2,x
        cmpa    #'*
        bne     mt8
        lda     -3,x
        cmpa    #'.
        bne     mt8
        leax    -3,x
        pshs    a,x
        lda     #13
        sta     ,x
        leax    NAM2,pcr
        bsr     mt0
        tfr     cc,b
        puls    a,x
        sta     ,x
        tfr     b,cc
mt9     rts
mt8     lda     #1
        tsta
        rts
* X against Y = OPT; SLOT and FOFF: the last * and what it has taken
mt0     leay    OPT,pcr
        clrd
        std     SLOT,pcr
mt1     lda     ,y
        cmpa    #13
        beq     mt5
        ldb     ,x
        cmpb    #'*
        bne     mt2
        leax    1,x
        stx     SLOT,pcr
        sty     MTY,pcr
        bra     mt1
mt2     cmpb    #'?
        beq     mt3
        bsr     same
        bne     mt4
mt3     leax    1,x
        leay    1,y
        bra     mt1
mt4     ldx     SLOT,pcr        the * takes one more
        beq     mt8
        ldy     MTY,pcr
        leay    1,y
        sty     MTY,pcr
        bra     mt1
mt5     lda     ,x+
        cmpa    #'*
        beq     mt5
        cmpa    #13
        rts
MTY     fdb     0
* are A and B the same letter? EQ
same    cmpr    a,b
        beq     sm9
        pshs    b
        eora    ,s+
        cmpa    #32
        bne     sm9
        orb     #32
        cmpb    #'a
        blo     sm8
        cmpb    #'z
        bhi     sm8
        clrb
sm9     rts
sm8     lda     #1
        tsta
        rts

* fname(a, b): NAME. OS-9 has no call for it: the entry in the folder is changed; if it
* goes to another folder, it is made there and then taken away here
r_fname ldx     ,s
        leay    NAM2,pcr
        lbsr    raw1
        ldx     ,s
        lbsr    spop
        leas    2,s
        lbsr    oneraw
        lbsr    ck0
        leax    NAM2,pcr
        lbsr    ck0
        clr     ISDIR,pcr
        ldx     #WORK
        lbsr    which
        bcs     nm1
        lbsr    inuse
        beq     bad55
        bra     nm2
nm1     cmpb    #214
        bne     nmwhy
        ldx     #WORK
        lbsr    isfold
        bne     nmwhy
        inc     ISDIR,pcr
nm2     leax    NAM2,pcr
        lbsr    which
        bcc     bad58
        cmpb    #214
        beq     bad58
        cmpb    #216
        bne     oerr
        leax    NAM2,pcr
        lbsr    parts
        sty     SLOT,pcr        the new name
        lda     #$83
        SYS     I$Open
        bcs     nm76
        sta     PB,pcr
        lbsr    ident
        leax    OPT+$14,pcr
        ldq     ,x
        std     IDA,pcr
        ste     IDA+2,pcr
        ldd     10,x
        std     IDA+3,pcr
        ldx     #WORK
        lbsr    parts
        sty     DAT,pcr
        lda     #$83
        SYS     I$Open
        bcs     nmerr
        sta     PA,pcr
        lbsr    ident
        ldd     OPT+$1E,pcr
        cmpd    IDA+3,pcr
        beq     nm3
        ldb     #74
        bra     nmbad
nm3     clrd
        std     FOFF,pcr
nm4     lbsr    entry           ours
        ldb     #53
        bcs     nmbad
        ldx     DAT,pcr
        leay    OPT,pcr
nm5     lda     ,y+
        ldb     ,x+
        lbsr    same
        bne     nm4
        lda     -1,y
        cmpa    #13
        bne     nm5
        lda     PA,pcr          and where it is
        bsr     back
        leax    OPT,pcr         its new name
        clrb
        lda     #29
nm6     clr     ,x+
        deca
        bne     nm6
        leax    OPT,pcr
        ldy     SLOT,pcr
nm7     lda     ,y+
        cmpa    #13
        beq     nm8
        sta     ,x+
        incb
        cmpb    #29
        bls     nm7
        ldb     #64
        bra     nmbad
nm8     tstb
        beq     nmbad
        lda     ,-x
        ora     #$80
        sta     ,x
        lbsr    samefo
        bne     nm10
        lda     PA,pcr
        bsr     put32
        bra     nm19
nm10    ldb     #75             a folder would need another .. in it
        tst     ISDIR,pcr
        bne     nmbad
        leax    OPT,pcr         the new one: in an entry no longer used, or at the end
        leay    NAM2,pcr
        ldw     #32
        tfm     x+,y+
nm11    lda     PB,pcr
        leax    OPT,pcr
        ldy     #32
        SYS     I$Read
        bcs     nm12
        tst     OPT,pcr
        bne     nm11
        lda     PB,pcr
        bsr     back
nm12    leax    NAM2,pcr
        lda     PB,pcr
        ldy     #32
        SYS     I$Write
        bcs     nmerr
        clr     OPT,pcr         the old one
        leax    OPT,pcr
        lda     PA,pcr
        ldy     #1
        SYS     I$Write
        bcs     nmerr
nm19    clrb
nmbad   pshs    b
        lda     PA,pcr
        beq     nm20
        SYS     I$Close
nm20    lda     PB,pcr
        SYS     I$Close
        clr     PA,pcr
        puls    b
        tstb
        bne     err
        lbra    ftend
nm76    cmpb    #216
        bne     oerr
        ldb     #76
        bra     err
nmerr   lbsr    map
        bra     nmbad
nmwhy   lbsr    why
        bra     err
bad58   ldb     #58
        bra     err
put32   leax    OPT,pcr
        ldy     #32
        SYS     I$Write
        bcs     nmerr1
        rts
nmerr1  leas    2,s
        bra     nmerr
* path A back by one entry
back    pshs    a,u
        ldb     #SS.Pos
        SYS     I$GetStt
        leau    -32,u
        lda     ,s
        SYS     I$Seek
        puls    a,u,pc
* are PA and PB the same folder? EQ
samefo  leax    OPT+0,pcr
        pshs    y
        lda     PA,pcr
        leas    -32,s           (OPT has the entry)
        tfr     s,x
        clrb
        SYS     I$GetStt
        ldd     $14,x
        cmpd    IDA,pcr
        bne     sf9
        lda     $16,x
        cmpa    IDA+2,pcr
sf9     tfr     cc,b
        leas    32,s
        tfr     b,cc
        puls    y,pc
* the name at X in two: X the folder's, Y the last part
parts   pshs    x
        ldy     #0
        lda     ,x+
        cmpa    #13
        beq     pt2
pt1     lda     ,x+
        cmpa    #13
        beq     pt2
        cmpa    #'/
        bne     pt1
        leay    -1,x
        bra     pt1
pt2     cmpy    #0
        beq     pt3
        lda     #13
        sta     ,y+
        puls    x,pc
pt3     puls    y
        leax    here,pcr
        rts

r_mkdir lbsr    oneraw
        lbsr    ck0
        ldx     #WORK
        ldb     #$BF
        SYS     I$MakDir
        bcc     md9
        cmpb    #218
        beq     bad75
        lbsr    why
        cmpb    #53
        bne     err
        bra     bad75
md9     lbra    ftend
r_rmdir lbsr    oneraw
        lbsr    ck0
        ldx     #WORK
        lda     #$81
        SYS     I$Open
        bcs     bad76
        sta     PA,pcr
        lbsr    entry
        bcc     rd75            there is something in it
        lda     PA,pcr
        ldx     #$000B          no folder any more
        ldb     #$1C            SS.Attr
        SYS     I$SetStt
        bcs     rd75
        lda     PA,pcr
        SYS     I$Close
        ldx     #WORK
        SYS     I$Delete
        bcs     oerr
        lbra    ftend
rd75    lda     PA,pcr
        SYS     I$Close
        bra     bad75
bad76   ldb     #76
        bra     err
r_chdir lbsr    oneraw
        lbsr    ck0
        ldx     #WORK
        lda     #1
        SYS     I$ChgDir
        bcs     bad76
        lbra    ftend
* files(s): the names there, in columns
r_files lbsr    oneraw
        lbsr    checkp
        bcs     fs2
        ldx     #WORK
        lda     ,x
        cmpa    #13
        beq     fs1
        lbsr    isfold
        bne     fs2
        ldx     #WORK           all of it
fs0     lda     ,x+
        cmpa    #13
        bne     fs0
        lda     #'/
        sta     -1,x
fs1     lda     #'*
        sta     ,x+
        lda     #13
        sta     ,x
fs2     lbsr    split
        clr     ISDIR,pcr
fs3     lbsr    entry
        bcs     fs8
        lbsr    match
        bne     fs3
        ldd     <POS
        beq     fs5
        cmpd    #56             not in this line any more
        bhi     fs4
        leax    blanks,pcr      on to the next column of 20
        ldb     <POS+1
fs3a    subb    #20
        bhi     fs3a
        negb
        beq     fs3b
        clra
        std     <WLEN
        lbsr    putstr
fs3b    ldd     <POS
        bra     fs5
fs4     lbsr    newline
fs5     leax    OPT,pcr
        ldw     #-1
fs6     incw
        lda     ,x+
        cmpa    #13
        bne     fs6
        incw                    and a blank
        lda     #32
        sta     -1,x
        stw     <WLEN
        leax    OPT,pcr
        lbsr    putstr
        inc     ISDIR,pcr
        bne     fs3
        inc     ISDIR,pcr
        bra     fs3
fs8     lda     PA,pcr
        SYS     I$Close
        tst     ISDIR,pcr
        beq     fs9
        lbsr    newline
        lbra    ftend
fs9     ldb     #53
        bra     err
blanks  fcc     /                    /

        include arrmem.asm
        end

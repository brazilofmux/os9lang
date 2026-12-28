* shared by prun, brunlib (strs.asm) and crunlib (crunerr.asm): the line of run-time error ERRNO at IPSAV, found in the
* P-code file, and its message; the program ends
        ifdef   CC
EHDR    equ     OUTBUF          (empty by now; WORK has more than the header)
EBUF    equ     OUTBUF+32
        sts     <LSP
        else
EHDR    equ     WORK
EBUF    equ     WORK
        endc
        ldb     <ERRNO
        pshs    b
        ldd     #0
        std     <LFOUND
        ifdef   CC
        std     <LFILE
        endc
        ldd     <IPSAV
        ifdef   AUX
        else                    (there it is done already)
        subd    <WBASE
        endc
        std     <T0
        ldx     #PARMS
        lbsr    inexec
        SYS     I$Open
        lbcs     re9
        pshs    a
        ldx     #EHDR           the header again
        ldy     #22
        SYS     I$Read
        lda     ,s
        ldx     EHDR+14
        ldu     EHDR+16
        SYS     I$Seek
        ldd     #5
        muld    EHDR+18
        addw    EHDR+16
        adcd    EHDR+14
        std     <T1
        stw     <T2
        ifdef   CC
re0     lda     ,s
        ldx     EHDR+14
        ldu     EHDR+16
        SYS     I$Seek
        endc
        ldu     EHDR+18         the entries left
re1     cmpu    #0
        beq     re8
        lda     ,s
        ldx     #EBUF
        ldy     #120            24 of them
        SYS     I$Read
        bcs     re8
        ldb     #24
re2     lda     ,x
        ifdef   AUX
        cmpa    <FPGE
        else
        cmpa    <PAGE
        endc
        ifdef   CC
        blo     re2a            (a file's number counts for the pages after it, too)
        else
        blo     re4
        endc
        bhi     re8
        pshs    d
        ldd     1,x
        cmpd    <T0
        puls    d
        bhs     re8
        pshs    d
        ldd     3,x
        ifdef   CC
        bpl     re3
        bita    #$40
        bne     re3v
        std     <LFILE          $8000 + a file's number: from here on
        bra     re3a
re3     equ     *
        endc
        std     <LFOUND
        ifdef   CC
        bra     re3a
re3v    oim     #$80,<LFOUND    VALUE: from here to the next line rng is of values
        bra     re3a
re2a    pshs    d
        ldd     3,x
        bpl     re3a
        bita    #$40
        bne     re3a
        std     <LFILE
        endc
re3a    puls    d
re4     leax    5,x
        leau    -1,u
        cmpu    #0
        beq     re8
        decb
        bne     re2
        bra     re1
re8     equ     *
        ifdef   CC
        ldb     #E.IDX
        lda     <LFOUND
        bpl     re8i
        anda    #$7F
        sta     <LFOUND
        ldb     #E.VAL
re8i    lda     1,s
        cmpa    #E.RNG
        bne     re8v
        stb     1,s
re8v    equ     *
        ldd     <LFOUND         the library has no lines: then who called it
        bne     re8c
        ldu     <EFR
        cmpu    <STOP
        bhs     re8c
        ldd     2,u
        suba    1,u
        std     <T0
        lda     ,u
        sta     <PAGE
        ldx     4,u
        stx     <EFR
        cmpr    u,x             (the frames go up)
        lbhi    re0
re8c    equ     *
        ldb     <PICT
        beq     re8b
        leax    m_sel,pcr       (an error's text is not to be hidden; and once something is written
        lbsr    errmsg          there, NitrOS-9 would not show that window again when we end)
re8b    equ     *
        endc
        leax    m_err,pcr
        bsr    errmsg
        ifdef   CC
        ldb     <LFILE+1        its name, if there is one: after the messages
        beq     re8a
        ldx     <LFOUND         (the library has no lines)
        beq     re8a
        addb    #MAXERR
        bsr     getmsg
        bsr     errmsg
re8a    leax    m_line,pcr
        bsr     errmsg
        endc
        ldd     <LFOUND
        lbsr    digits
        clr     NUMEND
        bsr    errmsg
        leax    m_colon,pcr
        bsr    errmsg
        ifdef   CC
        ldb     1,s
        subb    #MAXOWN         Pascal's are here, not in each program
        bhs     own
        ldb     1,s
        bsr     getmsg
        lda     ,x              "error"? A program of before December 27, 2026 does not have these two
        cmpa    #'e
        bne     said
        ldb     1,s
        cmpb    #E.IDX
        blo     said
        cmpb    #E.VAL
        bhi     said
        ldb     #E.RNG
        bsr     getmsg
        else
        ldx     <T1             the messages, a line each, after the lines
        ldu     <T2
        lda     ,s
        SYS     I$Seek
        ifdef   BASIC
        lda     1,s
        cmpa    #MAXERR
        bls     re10
        clr     1,s             one without a text
        endc
re10    lda     ,s
        ldx     #EBUF
        ldy     #100
        SYS     I$ReadLn
        dec     1,s
        bpl     re10
        endc
        ifdef   CC
said    equ     *
        endc
        lda     #2
        SYS     I$WritLn
re9     ldb     #2
        ifdef   CC
        lds     <LSP
        rts
        else
        lbra    oserr
        endc
        ifdef   CC
own     leax    m_own,pcr
ow1     decb
        bmi     ow3
ow2     lda     ,x+
        cmpa    #13
        bne     ow2
        bra     ow1
ow3     ldy     #100
        bra     said
* the messages, a line each, are after the lines; then the files' names. Number B: at X = EBUF
getmsg  pshs    b
        ldx     <T1
        ldu     <T2
        lda     3,s             the path
        SYS     I$Seek
gm1     lda     3,s
        ldx     #EBUF
        ldy     #100
        SYS     I$ReadLn
        dec     ,s
        bpl     gm1
        puls    b,pc
        endc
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
        ifdef   BASIC
m_err   fcc     "Error in line "
        else
        ifdef   CC
m_err   fcc     "crun: "
        fcb     0
m_sel   fcb     $1B,$21,0
m_line  fcc     "line "
        else
m_err   fcc     "p7: run-time error at line "
        endc
        endc
        fcb     0
m_colon fcc     ": "
        fcb     0

* shared by prun and brunlib (strs.asm): the line of run-time error ERRNO at IPSAV, found in the
* P-code file, and its message; the program ends
        ldb     <ERRNO
        pshs    b
        ldd     #0
        std     <LFOUND
        ldd     <IPSAV
        subd    <WBASE
        std     <T0
        ldx     #PARMS
        lbsr    inexec
        SYS     I$Open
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
        ifdef   BASIC
        lda     1,s
        cmpa    #MAXERR
        bls     re10
        clr     1,s             one without a text
        endc
re10    lda     ,s
        ldx     #WORK
        ldy     #100
        SYS     I$ReadLn
        dec     1,s
        bpl     re10
        lda     #2
        SYS     I$WritLn
re9     ldb     #2
        lbra    oserr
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
m_err   fcc     "crun: line "
        else
m_err   fcc     "p7: run-time error at line "
        endc
        endc
        fcb     0
m_colon fcc     ": "
        fcb     0

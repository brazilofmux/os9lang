* A Forth for the 6309 and the 6809 under NitrOS-9 Level 2: the kernel image.
*
* The image runs at a fixed address in the process's data area (which starts
* at 0 in Level 2); boot.asm is the OS-9 module that copies it there.
*
* Direct threaded: a thread is a list of code addresses.
*   D  top of the data stack      S  the rest of the data stack
*   Y  instruction pointer        U  return stack
*   X, W and the temporaries below are free inside a word
        setdp   0
IMAGE   equ     $0100

* For a 6809 (M6809 defined): these are macros, the rest has an ifdef
        ifdef M6809
clrd    macro
        clra
        clrb
        endm
comd    macro
        coma
        comb
        endm
negd    macro
        nega
        negb
        sbca    #0
        endm
asld    macro
        aslb
        rola
        endm
asrd    macro
        asra
        rorb
        endm
lsrd    macro
        lsra
        rorb
        endm
tstd    macro
        cmpd    #0
        endm
andd    macro                   only with ,s++
        anda    ,s+
        andb    ,s+
        endm
ord     macro                   only with ,s++
        ora     ,s+
        orb     ,s+
        endm
eord    macro                   only with ,s++
        eora    ,s+
        eorb    ,s+
        endm
        endc
NEXT    macro
        jmp     [,y++]
        endm
SYS     macro
        swi2
        fcb     \1
        endm
* HDR count(+flags); the name follows. Names are stored in upper case.
IMM     equ     $80
HID     equ     $40
LINK    set     0
HDR     macro
        fdb     LINK
LINK    set     *-2
        fcb     \1
        endm

T0      equ     $00             temporaries
T1      equ     $02
T2      equ     $04
vS0     equ     $06             bottoms of the stacks
vR0     equ     $08
vDP     equ     $0A             HERE
vLATST  equ     $0C             newest header
vSTATE  equ     $0E
vBASE   equ     $10
vTOIN   equ     $12
vSRC    equ     $14             the input source: address, length, id, level
vSLEN   equ     $16
vSID    equ     $18
vLEVEL  equ     $1A
vHND    equ     $1C             newest exception frame
vHLD    equ     $1E
vTOP    equ     $20             end of the dictionary space
vLASTX  equ     $22             xt of the newest definition
vLBUF   equ     $24             line buffers
vLEAVE  equ     $26
vMSG    equ     $28             ABORT"'s message: length, address (4 bytes)
vOVF    equ     $36             newest overlay call's frame
vATX    equ     $2C             a word for BYE to run first, or 0
SYSGO   equ     $30             swi2, the call's number, rts
vRLIM   equ     $34             the return stack is nearly full here
NBUF    equ     $40             a counted, upper case name
        ifdef M6809
M0      equ     $38             more temporaries
M1      equ     $3A
M2      equ     $3C
W9      equ     $3E             what W is for the 6309, mostly
        endc

* A window is 8K of the address space that overlays take turns in:
*   the block that running code needs there (0 none), the block that is there,
*   and the address
WINS    equ     $60
WINCNT  equ     4
vBLK    equ     $78             the block that is the source, or 0
UVARS   equ     $7A             for Forth code: three cells, 0 at the start
ZEROED  equ     $80

LBUFSZ  equ     130
LEVELS  equ     4
RSIZE   equ     512             return stack

        org     IMAGE
        lbra    COLD
iEND    fdb     IMGEND          HERE and LATEST to start with
iLATST  fdb     LASTHD
iMAIN   fdb     0               a saved program's word, or 0
iINIT   fdb     0               what to run before it, or 0
iOVLS   fdb     0               the overlays, linked
iFRESH  fdb     0               what makes vSRC point to block vBLK again

* ---- inner interpreter ----
DOCOL   pshu    y               jsr DOCOL: the thread's address is on S
        puls    y
        NEXT
DOVAR   ldx     ,s
        std     ,s
        tfr     x,d
        NEXT
DOCON   ldx     ,s
        std     ,s
        ldd     ,x
        NEXT
DODOES  pshu    y               jsr DODOES in the DOES> part, jsr'ed by the word
        puls    y
        ldx     ,s
        std     ,s
        tfr     x,d
        NEXT
DODEFR  puls    x
        jmp     [,x]

        HDR     4
        fcc     "EXIT"
EXIT    pulu    y
        NEXT
        HDR     3
        fcc     "LIT"
LIT     pshs    d
        ldd     ,y++
        NEXT
        HDR     7
        fcc     "EXECUTE"
EXECUT  tfr     d,x
        puls    d
        jmp     ,x
        HDR     6
        fcc     "BRANCH"
BRAN    ldy     ,y              see SIGNAL
        NEXT
        HDR     7
        fcc     "0BRANCH"
ZBRAN   tstd
        puls    d
        beq     BRAN
        leay    2,y
        NEXT
        HDR     4
        fcc     "(DO)"
XDO     ldx     ,s++
        pshu    x
        pshu    d
        puls    d
        NEXT
        HDR     5
        fcc     "(?DO)"
XQDO    cmpd    ,s
        beq     qdo1
        leay    2,y
        bra     XDO
qdo1    leas    2,s
        puls    d
        ldy     ,y
        NEXT
        HDR     6
        fcc     "(LOOP)"
XLOOP   ldx     ,u
        leax    1,x
        cmpx    2,u
        beq     loop1
        stx     ,u
BRK2    ldy     ,y
        NEXT
loop1   leau    4,u
        leay    2,y
        NEXT
        HDR     7
        fcc     "(+LOOP)"
XPLOOP  std     T0
        ldd     ,u
        subd    2,u
        eora     #$80
        addd    T0
        bvs     ploop1
        ldd     ,u
        addd    T0
        std     ,u
        puls    d
BRK3    ldy     ,y
        NEXT
ploop1  puls    d
        bra     loop1
        HDR     1
        fcc     "I"
IX      pshs    d
        ldd     ,u
        NEXT
        HDR     1
        fcc     "J"
JX      pshs    d
        ldd     4,u
        NEXT
        HDR     6
        fcc     "UNLOOP"
UNLOOP  leau    4,u
        NEXT
        HDR     7
        fcc     "(DOES>)"
XDOES   ldx     vLASTX
        sty     1,x
        pulu    y
        NEXT
        HDR     4
        fcc     '(S")'
XSQUO   pshs    d
        ldb     ,y+
        clra
        pshs    y
        leay    d,y
        NEXT

* ---- stack ----
        HDR     3
        fcc     "DUP"
DUPE    pshs    d
        NEXT
        HDR     4
        fcc     "?DUP"
QDUP    tstd
        beq     qdup1
        pshs    d
qdup1   NEXT
        HDR     4
        fcc     "DROP"
DROP    puls    d
        NEXT
        HDR     4
        fcc     "SWAP"
SWAP    ldx     ,s
        std     ,s
        tfr     x,d
        NEXT
        HDR     4
        fcc     "OVER"
OVER    pshs    d
        ldd     2,s
        NEXT
        HDR     3
        fcc     "ROT"
ROT     ldx     ,s
        ifdef M6809
        std     T0
        ldd     2,s
        stx     2,s
        ldx     T0
        stx     ,s
        else
        ldw     2,s
        stx     2,s
        std     ,s
        tfr     w,d
        endc
        NEXT
        HDR     3
        fcc     "NIP"
NIP     leas    2,s
        NEXT
        HDR     4
        fcc     "TUCK"
TUCK    ldx     ,s
        std     ,s
        pshs    x
        NEXT
        HDR     4
        fcc     "PICK"
PICK    asld
        ldd     d,s
        NEXT
        HDR     4
        fcc     "2DUP"
DDUP    ldx     ,s
        pshs    d
        pshs    x
        NEXT
        HDR     5
        fcc     "2DROP"
DDROP   leas    2,s
        puls    d
        NEXT
        HDR     5
        fcc     "2SWAP"
DSWAP   ldx     ,s
        ifdef M6809
        std     T0
        ldd     4,s
        stx     4,s
        std     ,s
        ldd     2,s
        ldx     T0
        stx     2,s
        else
        ldw     4,s
        stx     4,s
        stw     ,s
        ldx     2,s
        std     2,s
        tfr     x,d
        endc
        NEXT
        HDR     5
        fcc     "2OVER"
DOVER   pshs    d
        ldx     6,s
        ldd     4,s
        pshs    x
        NEXT
        HDR     5
        fcc     "DEPTH"
DEPTH   tfr     s,x
        pshs    d
        ifdef M6809
        stx     T0
        ldd     vS0
        subd    T0
        else
        ldd     vS0
        subr    x,d
        endc
        asrd
        NEXT
        HDR     3
        fcc     "SP!"
SPSTO   lds     vS0
        NEXT
        HDR     2
        fcc     ">R"
TOR     pshu    d
        puls    d
        NEXT
        HDR     2
        fcc     "R>"
RFROM   pshs    d
        pulu    d
        NEXT
        HDR     2
        fcc     "R@"
RAT     pshs    d
        ldd     ,u
        NEXT
        HDR     3
        fcc     "2>R"
DTOR    ldx     ,s++
        pshu    x
        pshu    d
        puls    d
        NEXT
        HDR     3
        fcc     "2R>"
DRFROM  pshs    d
        pulu    d
        pulu    x
        pshs    x
        NEXT
        HDR     3
        fcc     "2R@"
DRAT    pshs    d
        ldd     2,u
        pshs    d
        ldd     ,u
        NEXT

* ---- arithmetic and logic ----
        HDR     1
        fcc     "+"
PLUS    addd    ,s++
        NEXT
        HDR     1
        fcc     "-"
MINUS   subd    ,s++
        negd
        NEXT
        HDR     1
        fcc     "*"
        ifdef M6809
STAR    std     T0
        lda     1,s
        mul
        std     T1
        lda     ,s
        ldb     T0+1
        mul
        addb    T1
        stb     T1
        lda     1,s
        ldb     T0
        mul
        addb    T1
        stb     T1
        ldd     T1
        leas    2,s
        NEXT
        HDR     3
        fcc     "UM*"
UMSTAR  ldx     ,s
        jsr     umul
        stx     ,s
        NEXT
        HDR     2
        fcc     "M*"
MSTAR   ldx     ,s
        jsr     umul
        tst     M0
        bpl     mst1
        subd    ,s
mst1    tst     ,s
        bpl     mst2
        subd    M0
mst2    stx     ,s
        NEXT
* D * X, unsigned: D the high half, X the low one
umul    pshs    x
        std     M0
        lda     1,s
        mul
        std     M1
        lda     ,s
        ldb     M0
        mul
        std     M2
        lda     ,s
        ldb     M0+1
        mul
        addb    M1
        adca    #0
        stb     M1
        tfr     a,b
        clra
        addd    M2
        std     M2
        lda     1,s
        ldb     M0
        mul
        addb    M1
        adca    #0
        stb     M1
        tfr     a,b
        clra
        addd    M2
        ldx     M1
        leas    2,s
        rts
* D:W9 / T0, unsigned: quotient in W9, remainder in D
UDIV    ldx     #16
udiv1   asl     W9+1
        rol     W9
        rolb
        rola
        bcs     udiv2
        cmpd    T0
        blo     udiv3
udiv2   subd    T0
        inc     W9+1
udiv3   leax    -1,x
        bne     udiv1
        rts
* D / T0, signed, towards 0: quotient in X, remainder in D
sdiv    std     W9
        eora    T0
        sta     M0              the quotient's sign
        lda     W9
        sta     M1              the remainder's
        bpl     sd1
        negd
        std     W9
sd1     ldd     T0
        bpl     sd2
        negd
        std     T0
sd2     tsta
        bne     sd5
        lda     W9              a divisor below 256: a byte at a time
        cmpa    T0+1
        blo     sd3
        tfr     a,b
        clra
        jsr     div8
        stb     W9
        bra     sd4
sd3     clr     W9
sd4     ldb     W9+1
        jsr     div8
        stb     W9+1
        tfr     a,b
        clra
        bra     sd8
sd5     ldb     W9+1            above: the quotient is below 256
        lda     W9
        stb     W9
        clr     W9+1
        tfr     a,b
        clra
        ldx     #8
        bsr     udiv1
sd8     tst     M1
        bpl     sd9
        negd
sd9     ldx     W9
        tst     M0
        bpl     sd10
        std     T0
        ldd     #0
        subd    W9
        tfr     d,x
        ldd     T0
sd10    rts
* D / the byte T0+1, A below that: quotient in B, remainder in A
DV      macro
        aslb
        rola
        bcs     *+6
        cmpa    T0+1
        blo     *+5
        suba    T0+1
        incb
        endm
div8    DV
        DV
        DV
        DV
        DV
        DV
        DV
        DV
        rts
        HDR     6
        fcc     "UM/MOD"
UMMOD   std     T0
        beq     DIVZ
        ldx     2,s
        stx     W9
        ldd     ,s++
        jsr     UDIV
        std     ,s
        ldd     W9
        else
STAR    muld    ,s++
        tfr     w,d
        NEXT
        HDR     3
        fcc     "UM*"
UMSTAR  std     T0              MULD is signed: put the high half right
        muld    ,s
        tst     ,s
        bpl     ums1
        addd    T0
ums1    tst     T0
        bpl     ums2
        addd    ,s
ums2    stw     ,s
        NEXT
        HDR     2
        fcc     "M*"
MSTAR   muld    ,s
        stw     ,s
        NEXT
* D:W / T0, unsigned: quotient in W, remainder in D
UDIV    ldx     #16
        andcc   #$FE
udiv1   rolw
        rold
        bcs     udiv2
        cmpd    T0
        blo     udiv3
udiv2   subd    T0
        orcc    #1
        bra     udiv4
udiv3   andcc   #$FE
udiv4   leax    -1,x
        bne     udiv1
        rolw
        rts
        HDR     6
        fcc     "UM/MOD"
UMMOD   std     T0
        beq     DIVZ
        ldq     ,s
        leas    2,s
        jsr     UDIV
        std     ,s
        tfr     w,d
        endc
        NEXT
DIVZ    ldd     #-10
        lbra    THROW
        HDR     4
        fcc     "/MOD"
SLMOD   std     T0
        beq     DIVZ
        ifdef M6809
        ldd     ,s
        jsr     sdiv
        std     ,s
        tfr     x,d
        NEXT
        HDR     1
        fcc     "/"
SLASH   std     T0
        beq     DIVZ
        puls    d
        jsr     sdiv
        tfr     x,d
        NEXT
        HDR     3
        fcc     "MOD"
MOD     std     T0
        beq     DIVZ
        puls    d
        jsr     sdiv
        else
        ldw     ,s
        sexw
        divq    T0
        std     ,s
        tfr     w,d
        NEXT
        HDR     1
        fcc     "/"
SLASH   std     T0
        beq     DIVZ
        ldw     ,s++
        sexw
        divq    T0
        tfr     w,d
        NEXT
        HDR     3
        fcc     "MOD"
MOD     std     T0
        beq     DIVZ
        ldw     ,s++
        sexw
        divq    T0
        endc
        NEXT
        HDR     2
        fcc     "1+"
ONEP    addd    #1
        NEXT
        HDR     2
        fcc     "1-"
ONEM    subd    #1
        NEXT
        HDR     2
        fcc     "2*"
TWOST   asld
        NEXT
        HDR     2
        fcc     "2/"
TWOSL   asrd
        NEXT
        HDR     6
        fcc     "NEGATE"
NEGATE  negd
        NEXT
        HDR     3
        fcc     "ABS"
ABSV    tsta
        bpl     abs1
        negd
abs1    NEXT
        HDR     7
        fcc     "DNEGATE"
DNEG    comd
        com     ,s
        com     1,s
        ldx     ,s
        leax    1,x
        stx     ,s
        bne     dneg1
        addd    #1
dneg1   NEXT
        HDR     2
        fcc     "D+"
        ifdef M6809
DPLUS   std     T0
        ldd     ,s
        addd    4,s
        std     4,s
        ldd     T0
        adcb    3,s
        adca    2,s
        else
DPLUS   ldx     ,s              low half of the top number
        ldw     4,s
        addr    x,w
        stw     4,s
        adcd    2,s
        endc
        leas    4,s
        NEXT
        HDR     6
        fcc     "INVERT"
INVERT  comd
        NEXT
        HDR     3
        fcc     "AND"
ANDX    andd    ,s++
        NEXT
        HDR     2
        fcc     "OR"
ORX     ord     ,s++
        NEXT
        HDR     3
        fcc     "XOR"
XORX    eord    ,s++
        NEXT
        HDR     6
        fcc     "LSHIFT"
LSHIFT  tfr     d,x
        puls    d
        cmpx    #0
        beq     lsh2
lsh1    asld
        leax    -1,x
        bne     lsh1
lsh2    NEXT
        HDR     6
        fcc     "RSHIFT"
RSHIFT  tfr     d,x
        puls    d
        cmpx    #0
        beq     rsh2
rsh1    lsrd
        leax    -1,x
        bne     rsh1
rsh2    NEXT

* ---- comparison ----
        HDR     1
        fcc     "="
EQUAL   cmpd    ,s++
        beq     TRUEX
FALSEX  clrd
        NEXT
TRUEX   ldd     #-1
        NEXT
        HDR     2
        fcc     "<>"
NOTEQ   cmpd    ,s++
        bne     TRUEX
        bra     FALSEX
        HDR     1
        fcc     "<"
LESS    cmpd    ,s++
        bgt     TRUEX
        bra     FALSEX
        HDR     1
        fcc     ">"
GREAT   cmpd    ,s++
        blt     TRUEX
        bra     FALSEX
        HDR     2
        fcc     "U<"
ULESS   cmpd    ,s++
        bhi     TRUEX
        bra     FALSEX
        HDR     2
        fcc     "U>"
UGREAT  cmpd    ,s++
        blo     TRUEX
        bra     FALSEX
        HDR     2
        fcc     "0="
ZEQ     tstd
        beq     TRUEX
        bra     FALSEX
        HDR     2
        fcc     "0<"
ZLESS   tsta
        bmi     TRUEX
        bra     FALSEX

* ---- memory ----
        HDR     1
        fcc     "@"
AT      tfr     d,x
        ldd     ,x
        NEXT
        HDR     1
        fcc     "!"
STORE   tfr     d,x
        puls    d
        std     ,x
        puls    d
        NEXT
        HDR     2
        fcc     "C@"
CAT     tfr     d,x
        ldb     ,x
        clra
        NEXT
        HDR     2
        fcc     "C!"
CSTOR   tfr     d,x
        puls    d
        stb     ,x
        puls    d
        NEXT
        HDR     2
        fcc     "+!"
PSTOR   tfr     d,x
        puls    d
        addd    ,x
        std     ,x
        puls    d
        NEXT
        HDR     2
        fcc     "2@"
DAT     tfr     d,x
        ldd     2,x
        pshs    d
        ldd     ,x
        NEXT
        HDR     2
        fcc     "2!"
DSTOR   tfr     d,x
        puls    d
        std     ,x
        puls    d
        std     2,x
        puls    d
        NEXT
        HDR     5
        fcc     "CMOVE"
        ifdef M6809
CMOVE   ldx     2,s
        pshu    y
        ldy     ,s
        std     W9
        leax    1,x
        cmpx    ,s
        beq     cmby            each byte is copied on
        leax    -1,x
cmov1   stu     T2              up, by words
        ldd     W9
        lsra
        rorb
        bcc     cmu1
        tfr     d,u
        lda     ,x+
        sta     ,y+
        cmpu    #0
        bra     cmu2
cmu1    tfr     d,u
        cmpu    #0
cmu2    beq     cmov2
cmu3    ldd     ,x++
        std     ,y++
        leau    -1,u
        cmpu    #0
        bne     cmu3
cmov2   ldu     T2
        pulu    y
        leas    4,s
        puls    d
        NEXT
cmby    leax    -1,x
        stu     T2
        ldu     W9
        beq     cmov2
cmb1    lda     ,x+
        sta     ,y+
        leau    -1,u
        cmpu    #0
        bne     cmb1
        bra     cmov2
        HDR     4
        fcc     "MOVE"
MOVE    std     W9
        ldx     2,s
        pshu    y
        ldy     ,s
        cmpx    ,s
        bhs     cmov1
cmov3   leax    d,x             from the top down
        leay    d,y
        stu     T2
        lsra
        rorb
        tfr     d,u
        bcc     cmd1
        lda     ,-x
        sta     ,-y
cmd1    cmpu    #0
        beq     cmov2
cmd2    ldd     ,--x
        std     ,--y
        leau    -1,u
        cmpu    #0
        bne     cmd2
        bra     cmov2
        HDR     6
        fcc     "CMOVE>"
CMOVUP  std     W9
        ldx     2,s
        pshu    y
        ldy     ,s
        leay    1,y
        cmpy    2,s
        beq     cmdb
        leay    -1,y
        bra     cmov3
cmdb    leay    -1,y
        leax    d,x
        leay    d,y
        stu     T2
        ldu     W9
        lbeq    cmov2
cmdb1   lda     ,-x
        sta     ,-y
        leau    -1,u
        cmpu    #0
        bne     cmdb1
        lbra    cmov2
        HDR     4
        fcc     "FILL"
FILL    stb     T0
        stb     T0+1
        ldx     2,s
        pshu    y
        stu     T2
        ldd     ,s
        lsra
        rorb
        tfr     d,u
        bcc     fil1
        lda     T0
        sta     ,x+
fil1    cmpu    #0
        lbeq    cmov2
        ldd     T0
fil2    std     ,x++
        leau    -1,u
        cmpu    #0
        bne     fil2
        lbra    cmov2
        else
CMOVE   tfr     d,w
        ldx     2,s
        pshu    y
        ldy     ,s
cmov1   tfm     x+,y+
cmov2   pulu    y
        leas    4,s
        puls    d
        NEXT
        HDR     4
        fcc     "MOVE"
MOVE    tfr     d,w
        ldx     2,s
        pshu    y
        ldy     ,s
        cmpx    ,s
        bhs     cmov1
cmov3   addr    w,x             from the top down
        leax    -1,x
        addr    w,y
        leay    -1,y
        tfm     x-,y-
        bra     cmov2
        HDR     6
        fcc     "CMOVE>"
CMOVUP  tfr     d,w
        ldx     2,s
        pshu    y
        ldy     ,s
        bra     cmov3
        HDR     4
        fcc     "FILL"
FILL    stb     T0
        ldw     ,s
        ldx     2,s
        pshu    y
        ldy     #T0
        tfm     y,x+
        bra     cmov2

        endc
* ---- system variables and constants ----
CON     macro
        jsr     DOCON
        fdb     \1
        endm
        HDR     5
        fcc     "STATE"
STATE   CON     vSTATE
        HDR     4
        fcc     "BASE"
BASE    CON     vBASE
        HDR     3
        fcc     ">IN"
TOIN    CON     vTOIN
        HDR     2
        fcc     "DP"
DPV     CON     vDP
        HDR     6
        fcc     "LATEST"
LATEST  CON     vLATST
        HDR     6
        fcc     "LASTXT"
LASTXT  CON     vLASTX
        HDR     6
        fcc     "LEAVES"
LEAVES  CON     vLEAVE
        HDR     3
        fcc     "HLD"
HLD     CON     vHLD
        HDR     2
        fcc     "S0"
S0V     CON     vS0
        HDR     3
        fcc     "TOP"
TOPV    CON     vTOP
        HDR     2
        fcc     "BL"
BL      CON     $20
        HDR     5
        fcc     "DOCOL"
XCOL    CON     DOCOL
        HDR     5
        fcc     "DOVAR"
XVAR    CON     DOVAR
        HDR     5
        fcc     "DOCON"
XCON    CON     DOCON
        HDR     6
        fcc     "DODOES"
XDODO   CON     DODOES
        HDR     7
        fcc     "DODEFER"
XDEFR   CON     DODEFR
        HDR     7
        fcc     "'SOURCE"
VSRC    CON     vSRC
        HDR     7
        fcc     "#SOURCE"
VSLEN   CON     vSLEN
        HDR     10
        fcc     "'SOURCE-ID"
VSID    CON     vSID
        HDR     3
        fcc     "BLK"
BLK     CON     vBLK
        HDR     5
        fcc     "UVARS"
XUVARS  CON     UVARS
        HDR     5
        fcc     "LEVEL"
VLEVEL  CON     vLEVEL
VLBUF   CON     vLBUF
        HDR     4
        fcc     "HERE"
HERE    pshs    d
        ldd     vDP
        NEXT
        HDR     6
        fcc     "SOURCE"
SOURCE  pshs    d
        ldd     vSRC
        pshs    d
        ldd     vSLEN
        NEXT
        HDR     9
        fcc     "SOURCE-ID"
SRCID   pshs    d
        ldd     vSID
        NEXT

* ---- dictionary ----
        HDR     1
        fcc     ","
COMMA   ldx     vDP
        leax    2,x
        cmpx    vTOP
        bhi     nospace
        std     -2,x
        stx     vDP
        puls    d
        NEXT
        HDR     2
        fcc     "C,"
CCOMMA  ldx     vDP
        leax    1,x
        cmpx    vTOP
        bhi     nospace
        stb     -1,x
        stx     vDP
        puls    d
        NEXT
        HDR     5
        fcc     "ALLOT"
ALLOT   addd    vDP
        cmpd    vTOP
        bls     allot1
nospace ldd     #-8             no room: nothing has changed
        lbra    THROW
allot1  std     vDP
        puls    d
        NEXT
FOLD    cmpa    #'a
        blo     fold1
        cmpa    #'z
        bhi     fold1
        suba    #32
fold1   rts
* ( c-addr u -- nt | 0 )
        HDR     9
        fcc     "FIND-NAME"
FNAME   puls    x
        tstd
        beq     fnam9
        cmpd    #31
        bhi     fnam8
        pshu    y
        ldy     #NBUF
        stb     ,y+
fnam1   lda     ,x+
        jsr     FOLD
        sta     ,y+
        decb
        bne     fnam1
        ldx     vLATST
fnam2   beq     fnam7
        lda     2,x
        anda    #$5F            a hidden name never matches
        cmpa    NBUF
        bne     fnam4
        lda     3,x
        cmpa    NBUF+1
        bne     fnam4
        stx     T2
        leax    4,x
        ldy     #NBUF+2
        ldb     NBUF
fnam3   decb
        beq     fnam5
        lda     ,x+
        cmpa    ,y+
        beq     fnam3
        ldx     T2
fnam4   ldx     ,x
        bra     fnam2
fnam5   ldd     T2
        pulu    y
        NEXT
fnam7   pulu    y
fnam8   clrd
fnam9   NEXT
* ( nt -- xt )
        HDR     8
        fcc     "NAME>INT"
NTOX    tfr     d,x
        ldb     2,x
        andb    #$1F
        addb    #3
        abx
        tfr     x,d
        NEXT
* ( nt -- flag )
        HDR     4
        fcc     "IMM?"
IMMQ    tfr     d,x
        ldb     2,x
        clra
        andb    #IMM
        NEXT
* ( c-addr u -- ) a new header at HERE
        HDR     6
        fcc     "HEADER"
HEADER  tstd
        bne     hdr1
        ldd     #-16
        lbra    THROW
hdr1    cmpd    #31
        bls     hdr2
        ldd     #-19
        lbra    THROW
        ifdef M6809
hdr2    std     W9
        else
hdr2    tfr     d,w
        endc
        ldd     vDP
        addd    #64
        cmpd    vTOP
        bls     hdr2a
        ldd     #-8             the dictionary is full
        lbra    THROW
hdr2a
        ldx     vDP
        pshu    y
        ldy     vLATST
        sty     ,x
        stx     vLATST
        ldy     ,s++
        ifdef M6809
        lda     W9+1
        sta     2,x
        leax    3,x
hdr3    lda     ,y+
        jsr     FOLD
        sta     ,x+
        dec     W9+1
        else
        stf     2,x
        leax    3,x
hdr3    lda     ,y+
        jsr     FOLD
        sta     ,x+
        decf
        endc
        bne     hdr3
        stx     vDP
        stx     vLASTX
        pulu    y
        puls    d
        NEXT
HIDE    ldx     vLATST
        ifdef M6809
        pshs    a
        lda     2,x
        ora     #HID
        sta     2,x
        puls    a
        NEXT
REVEAL  ldx     vLATST
        pshs    a
        lda     2,x
        anda    #$BF
        sta     2,x
        puls    a
        NEXT
        HDR     9
        fcc     "IMMEDIATE"
IMMED   ldx     vLATST
        pshs    a
        lda     2,x
        ora     #IMM
        sta     2,x
        puls    a
        else
        oim     #HID;2,x
        NEXT
REVEAL  ldx     vLATST
        aim     #$BF;2,x
        NEXT
        HDR     9
        fcc     "IMMEDIATE"
IMMED   ldx     vLATST
        oim     #IMM;2,x
        endc
        NEXT

* ---- parsing ----
* X at >IN, T0 the end of the source
PSETUP  ldd     vSRC
        addd    vSLEN
        std     T0
        ldd     vSRC
        addd    vTOIN
        tfr     d,x
        rts
        HDR     10
        fcc     "PARSE-NAME"
PNAME   pshs    d
        jsr     PSETUP
pnam1   cmpx    T0
        bhs     pnam2
        ldb     ,x+
        cmpb    #$20
        bls     pnam1
        leax    -1,x
pnam2   pshs    x
pnam3   cmpx    T0
        bhs     pars2
        ldb     ,x+
        cmpb    #$20
        bhi     pnam3
pars1   tfr     x,d             the delimiter is used up
        subd    vSRC
        std     vTOIN
        leax    -1,x
        bra     pars3
pars2   tfr     x,d
        subd    vSRC
        std     vTOIN
pars3   tfr     x,d
        subd    ,s
        NEXT
        HDR     5
        fcc     "PARSE"
PARSE   stb     T1
        jsr     PSETUP
        pshs    x
pars4   cmpx    T0
        bhs     pars2
        ldb     ,x+
        cmpb    T1
        bne     pars4
        bra     pars1
* ( char -- char ) step over any of these
        HDR     4
        fcc     "SKIP"
SKIPCH  std     T1
        jsr     PSETUP
skip1   cmpx    T0
        bhs     skip2
        ldb     ,x+
        cmpb    T1+1
        beq     skip1
        leax    -1,x
skip2   tfr     x,d
        subd    vSRC
        std     vTOIN
        ldd     T1
        NEXT

* The buffer of a block that is being loaded may have moved
        HDR     5
        fcc     "FRESH"
FRESH   ldx     vBLK
        bne     fresh1
        NEXT
fresh1  ldx     iFRESH
        jmp     ,x

* ---- numbers ----
        HDR     7
        fcc     ">NUMBER"
TONUM   std     T0
tonu1   ldd     T0
        beq     tonu9
        ldx     ,s
        ldb     ,x
        subb    #'0
        blo     tonu8
        cmpb    #9
        bls     tonu2
        subb    #7
        cmpb    #10
        blo     tonu8
        cmpb    #36
        blo     tonu2
        subb    #32
        cmpb    #10
        blo     tonu8
tonu2   cmpb    vBASE+1
        bhs     tonu8
        stb     T1
        ldd     4,s
        ifdef M6809
        ldx     vBASE
        jsr     umul
        stx     4,s
        std     T2
        ldd     2,s
        ldx     vBASE
        jsr     umul
        tfr     x,d
        else
        muld    vBASE
        tst     4,s
        bpl     tonu3
        addd    vBASE
tonu3   stw     4,s
        std     T2
        ldd     2,s
        muld    vBASE
        tfr     w,d
        endc
        addd    T2
        std     2,s
        ldd     4,s
        addb    T1
        adca    #0
        std     4,s
        ldd     2,s
        adcb    #0
        adca    #0
        std     2,s
        ldx     ,s
        leax    1,x
        stx     ,s
        ldd     T0
        subd    #1
        std     T0
        bra     tonu1
tonu8   ldd     T0
tonu9   NEXT
        HDR     1
        fcc     "#"
SHARP   ldx     vBASE
        stx     T0
        ifdef M6809
        std     W9
        clra
        ldb     W9
        jsr     div8
        stb     T1
        ldb     W9+1
        jsr     div8
        stb     T1+1
        ldb     ,s
        jsr     div8
        stb     ,s
        ldb     1,s
        jsr     div8
        stb     1,s
        tfr     a,b
        else
        tfr     d,w
        clrd
        jsr     UDIV
        stw     T1
        ldw     ,s
        jsr     UDIV
        stw     ,s
        endc
        cmpb    #10
        blo     shrp1
        addb    #7
shrp1   addb    #'0
        ldx     vHLD
        stb     ,-x
        stx     vHLD
        ldd     T1
        NEXT
        HDR     4
        fcc     "HOLD"
HOLD    ldx     vHLD
        stb     ,-x
        stx     vHLD
        puls    d
        NEXT

* ---- OS-9 ----
        HDR     4
        fcc     "TYPE"
TYPE    pshu    y
        tfr     d,y
        ldx     ,s++
        cmpy    #0
        beq     type1
        lda     #1
        SYS     $8A             I$Write
type1   pulu    y
        puls    d
        NEXT
        HDR     4
        fcc     "EMIT"
EMIT    stb     T0
        pshu    y
        ldx     #T0
emit1   ldy     #1
        lda     #1
        SYS     $8A
        bra     type1
        HDR     2
        fcc     "CR"
CR      pshs    d
        lda     #$0D
        sta     T0
        pshu    y
        ldx     #T0
        ldy     #1
        lda     #1
        SYS     $8C             I$WritLn adds the line feed
        bra     type1
        HDR     3
        fcc     "KEY"
KEY     pshs    d
        pshu    y
        ldx     #T0
        ldy     #1
        clra
        SYS     $89             I$Read
        pulu    y
        lbcs    BYE
        ldb     T0
        clra
        NEXT
* ( c-addr u path -- u' ior ) one line, without its CR
        HDR     9
        fcc     "READ-CRLN"
RDLN    stb     T0
        puls    d
        pshu    y
        tfr     d,y
        ldx     ,s
        lda     T0
        SYS     $8B             I$ReadLn
        bcs     sysbad
        ifdef M6809
        tfr     y,d
        leax    d,x
        lda     ,-x
        cmpa    #$0D
        bne     rdln1
        leay    -1,y
rdln1   sty     ,s
        else
        tfr     y,w
        addr    y,x
        lda     ,-x
        cmpa    #$0D
        bne     rdln1
        decw
rdln1   stw     ,s
        endc
        pulu    y
        clrd
        NEXT
sysbad  clra
        ldx     #0
        stx     ,s
        pulu    y
        NEXT
* ( c-addr mode -- path ior ) the name must end in a CR
        HDR     6
        fcc     "(OPEN)"
XOPEN   tfr     b,a
        ldx     ,s
        pshu    y
        SYS     $84             I$Open
        bcs     sysbad
        tfr     a,b
        clra
        std     ,s
        pulu    y
        clrd
        NEXT
        HDR     7
        fcc     "(CLOSE)"
XCLOSE  tfr     b,a
        SYS     $8F             I$Close
        puls    d
        NEXT
* ( registers call -- ior ) any OS-9 call: D, X, Y and U are loaded from the
* four cells at registers and put back there afterwards
        HDR     7
        fcc     "SYSCALL"
        ifdef M6809
SYSCAL  stb     SYSGO+2
        ldd     #$103F
        std     SYSGO
        else
SYSCAL  tfr     d,w
        ldd     #$103F
        std     SYSGO
        stf     SYSGO+2
        endc
        lda     #$39
        sta     SYSGO+3
        pshu    y
        stu     T2
        ldx     ,s
        ldd     ,x
        ldy     4,x
        ldu     6,x
        ldx     2,x
        jsr     SYSGO
        pshs    cc,d,x,y,u
        ldx     9,s
        ldd     1,s
        std     ,x
        ldd     3,s
        std     2,x
        ldd     5,s
        std     4,x
        ldd     7,s
        std     6,x
        ldb     2,s             the error, if carry says that there is one
        lda     ,s
        leas    11,s
        ldu     T2
        pulu    y
        lsra
        bcs     sysc1
        clrb
sysc1   clra
        NEXT
* ( c-addr mode:attributes -- path ior ) as (OPEN)
        HDR     8
        fcc     "(CREATE)"
XCREAT  ldx     ,s
        pshu    y
        SYS     $83             I$Create
        lbcs    sysbad
        tfr     a,b
        clra
        std     ,s
        pulu    y
        clrd
        NEXT
* ( c-addr u path -- ior )
        HDR     7
        fcc     "(WRITE)"
XWRITE  stb     T0
        puls    d
        pshu    y
        tfr     d,y
        puls    x
        lda     T0
        SYS     $8A             I$Write
        bcs     xwri1
        clrb
xwri1   clra
        pulu    y
        NEXT
* ( c-addr u accumulator -- ) add to a module's CRC
        HDR     5
        fcc     "(CRC)"
        ifdef M6809
XCRC    ldx     ,s
        stx     W9
        ldx     2,s
        leas    4,s
        pshu    y
        stu     T2
        ldy     W9
        else
XCRC    ldw     ,s
        ldx     2,s
        leas    4,s
        pshu    y
        stu     T2
        tfr     w,y
        endc
        tfr     d,u
        SYS     $17             F$CRC
        ldu     T2
        pulu    y
        puls    d
        NEXT
        HDR     5
        fcc     "IMAGE"
XIMAGE  CON     IMAGE
        HDR     4
        fcc     "STUB"
STUB    pshs    d               ( -- c-addr u )
        ldd     #stubgo
        pshs    d
        ldd     #stubend-stubgo
        NEXT
        include stub.asm
        HDR     10
        fcc     "KERNEL-END"
KEND    CON     IMGEND
        HDR     13
        fcc     "KERNEL-LATEST"
KLAST   CON     LASTHD
        HDR     3
        fcc     "BYE"
BYE     jsr     DOCOL
        fdb     ATBYE,AT,LIT,0,ATBYE,STORE,QDUP,ZBRAN,bye1,EXECUT
bye1    fdb     DOBYE
DOBYE   clrb
        SYS     $06             F$Exit

* ---- overlays ----
* A word in an overlay is called through a stub in the resident dictionary:
* jsr DOOVL, block, window, xt. The block stays in its window after the call,
* so that only a call for another block costs system calls. If the code to go
* back to needs the old block, that is mapped again on the return.
* A frame, from U up: the older frame, window, block needed before, IP
DOOVL   puls    x
        ifdef M6809
        std     T0
        ldd     ,x
        cmpd    [2,x]
        bne     ovl1
        ldd     T0
        jmp     [4,x]           from inside the same overlay
ovl1    std     W9
        ldd     T0
        cmpu    vRLIM
        else
        ldw     ,x
        cmpw    [2,x]
        bne     ovl1
        jmp     [4,x]           from inside the same overlay
ovl1    cmpu    vRLIM
        endc
        blo     ovl3
        pshu    y
        pshs    d
        ldy     2,x
        ldd     ,y
        pshu    d
        pshu    y
        ldd     vOVF
        pshu    d
        stu     vOVF
        ifdef M6809
        ldd     W9
        std     ,y
        cmpd    2,y
        else
        stw     ,y
        cmpw    2,y
        endc
        beq     ovl2
        pshs    x
        jsr     OVMAP
        puls    x
ovl2    puls    d
        ldy     #OVTHR
        jmp     [4,x]
ovl3    ldd     #-5
        lbra    THROW
OVTHR   fdb     OVRET
OVRET   pulu    x
        stx     vOVF
        pulu    x
        pshs    d
        pulu    d
        pulu    y
        std     ,x
        beq     ovr1
        cmpd    2,x
        beq     ovr1
        pshs    y
        tfr     x,y
        ifdef M6809
        std     W9
        else
        tfr     d,w
        endc
        jsr     OVMAP
        puls    y
ovr1    puls    d
        NEXT
* Put block W in window Y. OS-9 maps a block at the highest free address: all
* windows above this one are taken, so that is the one just cleared.
OVMAP   stu     T2
        ifdef M6809

        else
        pshsw
        endc
        ldd     2,y
        beq     ovm1
        ldu     4,y
        ldb     #1
        SYS     $50             F$ClrBlk
        bcs     ovmbad
        ifdef M6809
ovm1    ldx     W9
        stx     2,y
        else
ovm1    pulsw
        stw     2,y
        tfr     w,x
        endc
        ldb     #1
        SYS     $4F             F$MapBlk
        bcs     ovmbad
        ldd     4,y
        bne     ovm2
        stu     4,y
ovm2    cmpu    4,y
        beq     ovm3
        ldb     #$CF
ovmbad  SYS     $06             the code to go on with is not there: end
ovm3    ldu     T2
        rts
* ( block window -- ) the block is needed there from now on; 0 for none
        HDR     8
        fcc     "(WINDOW)"
XWIN    pshu    y
        tfr     d,y
        puls    d
        std     ,y
        beq     xwin1
        cmpd    2,y
        beq     xwin1
        ifdef M6809
        std     W9
        else
        tfr     d,w
        endc
        jsr     OVMAP
xwin1   pulu    y
        puls    d
        NEXT
        HDR     7
        fcc     "WINDOWS"
WINDS   CON     WINS
        HDR     8
        fcc     "OVERLAYS"
OVLSV   CON     iOVLS
        HDR     5
        fcc     "DOOVL"
XOVL    CON     DOOVL
        HDR     5
        fcc     "ATBYE"
ATBYE   CON     vATX
* After a THROW: each window needs what it did at the CATCH (whose value of
* vOVF is in X)
OVFIX   pshs    d,y
        ifdef M6809
        stx     W9
ovf1    ldx     vOVF
        cmpx    W9
        else
        tfr     x,w
ovf1    ldx     vOVF
        cmpr    w,x
        endc
        beq     ovf2
        ldy     2,x
        ldd     4,x
        std     ,y
        ldx     ,x
        stx     vOVF
        bra     ovf1
ovf2    ldy     #WINS
ovf3    ldd     ,y
        beq     ovf4
        cmpd    2,y
        beq     ovf4
        ifdef M6809
        std     W9
        else
        tfr     d,w
        endc
        jsr     OVMAP
ovf4    leay    6,y
        cmpy    #WINS+6*WINCNT
        blo     ovf3
        puls    d,y
        NEXT

* ---- the Break key and other signals ----
* A signal turns the branch back of every kind of loop into a jump, so that
* the next turn throws -28; until then nothing has to look for signals. The
* instruction there has the three bytes of the jump.
SIGNAL  cmpb    #1              S$Wake is nothing
        beq     sig1
        lda     #$7E            jmp
        ldx     #SIGNLD
        sta     BRAN
        stx     BRAN+1
        sta     BRK2
        stx     BRK2+1
        sta     BRK3
        stx     BRK3+1
sig1    rti
SIGNLD  pshs    d
        lda     #$10            ldy ,y again
        ldx     #$AEA4
        sta     BRAN
        stx     BRAN+1
        sta     BRK2
        stx     BRK2+1
        sta     BRK3
        stx     BRK3+1
        ldd     #-28
        lbra    THROW

* ---- exceptions ----
* A frame, from U up: S, the older frame, IP, >IN, the source, the top item
* under the xt (it lives in D, and calls use its place on the stack), vOVF, vBLK
        HDR     5
        fcc     "CATCH"
CATCH   ldx     vBLK
        pshu    x
        ldx     vOVF
        pshu    x
        ldx     ,s
        pshu    x
        ldx     vLEVEL
        pshu    x
        ldx     vSID
        pshu    x
        ldx     vSLEN
        pshu    x
        ldx     vSRC
        pshu    x
        ldx     vTOIN
        pshu    x
        pshu    y
        ldx     vHND
        pshu    x
        tfr     s,x
        pshu    x
        stu     vHND
        tfr     d,x
        puls    d
        ldy     #CTHRD
        jmp     ,x
CTHRD   fdb     CDONE
CDONE   ldx     2,u
        stx     vHND
        ldy     4,u
        leau    22,u
        pshs    d
        clrd
        NEXT
        HDR     5
        fcc     "THROW"
THROW   tstd
        bne     thro1
        puls    d
        NEXT
thro1   ldx     vHND
        beq     thro9
        tfr     s,x
        ldu     vHND
        lds     ,u
        cmpx    ,u
        bls     thro2           something is still in that place
        ifdef M6809
        ldx     16,u
        stx     ,s
        else
        ldw     16,u
        stw     ,s
        endc
thro2
        ldx     2,u
        stx     vHND
        ldy     4,u
        ldx     6,u
        stx     vTOIN
        ldx     8,u
        stx     vSRC
        ldx     10,u
        stx     vSLEN
        ldx     12,u
        stx     vSID
        ldx     14,u
        stx     vLEVEL
        ldx     20,u
        stx     vBLK
        ldx     18,u
        leau    22,u
        jmp     OVFIX
thro9   lds     vS0             nothing catches it
        ldu     vR0
        ldy     #QERR
        NEXT

* ---- high level ----
        HDR     2
        fcc     "<#"
LSHARP  jsr     DOCOL
        fdb     PAD,HLD,STORE,EXIT
        HDR     3
        fcc     "PAD"
PAD     jsr     DOCOL
        fdb     HERE,LIT,110,PLUS,EXIT
        HDR     2
        fcc     "#S"
SHARPS  jsr     DOCOL
shps1   fdb     SHARP,DDUP,ORX,ZEQ,ZBRAN,shps1,EXIT
        HDR     2
        fcc     "#>"
SHARPG  jsr     DOCOL
        fdb     DDROP,HLD,AT,PAD,OVER,MINUS,EXIT
        HDR     4
        fcc     "SIGN"
SIGN    jsr     DOCOL
        fdb     ZLESS,ZBRAN,sign1,LIT,'-,HOLD
sign1   fdb     EXIT
        HDR     5
        fcc     "SPACE"
SPACE   jsr     DOCOL
        fdb     BL,EMIT,EXIT
        HDR     1
        fcc     "."
DOT     jsr     DOCOL
        fdb     DUPE,ABSV,LIT,0,LSHARP,SHARPS,ROT,SIGN,SHARPG,TYPE,SPACE,EXIT
        HDR     2
        fcc     "U."
UDOT    jsr     DOCOL
        fdb     LIT,0,LSHARP,SHARPS,SHARPG,TYPE,SPACE,EXIT
        HDR     5
        fcc     "COUNT"
COUNT   jsr     DOCOL
        fdb     DUPE,ONEP,SWAP,CAT,EXIT
        HDR     1+IMM
        fcc     "["
LBRAK   jsr     DOCOL
        fdb     LIT,0,STATE,STORE,EXIT
        HDR     1
        fcc     "]"
RBRAK   jsr     DOCOL
        fdb     LIT,-1,STATE,STORE,EXIT
* ( c-addr u -- xt ) or throw -13
QFIND   jsr     DOCOL
        fdb     DDUP,FNAME,QDUP,ZBRAN,qfnd1,NIP,NIP,EXIT
qfnd1   fdb     UNDEF
UNDEF   jsr     DOCOL           say what it was
        fdb     TYPE,SPACE,LIT,-13,THROW
        HDR     1
        fcc     "'"
TICK    jsr     DOCOL
        fdb     PNAME,QFIND,NTOX,EXIT
        HDR     6
        fcc     "CREATE"
CREATE  jsr     DOCOL
        fdb     PNAME,HEADER,LIT,$BD,CCOMMA,XVAR,COMMA,EXIT
        HDR     1
        fcc     ":"
COLON   jsr     DOCOL
        fdb     PNAME,HEADER,HIDE,LIT,$BD,CCOMMA,XCOL,COMMA,RBRAK,EXIT
        HDR     7
        fcc     ":NONAME"
NONAME  jsr     DOCOL
        fdb     HERE,DUPE,LASTXT,STORE,LIT,$BD,CCOMMA,XCOL,COMMA,RBRAK,EXIT
        HDR     1+IMM
        fcc     ";"
SEMI    jsr     DOCOL
        fdb     LIT,EXIT,COMMA,REVEAL,LBRAK,EXIT
        HDR     7+IMM
        fcc     "LITERAL"
LITER   jsr     DOCOL
        fdb     LIT,LIT,COMMA,COMMA,EXIT
        HDR     8+IMM
        fcc     "POSTPONE"
POSTP   jsr     DOCOL
        fdb     PNAME,QFIND,DUPE,NTOX,SWAP,IMMQ,ZBRAN,post1,COMMA,EXIT
post1   fdb     LITER,LIT,COMMA,COMMA,EXIT
        HDR     1+IMM
        fcc     "\"
BSLASH  jsr     DOCOL
        fdb     VSLEN,AT,TOIN,STORE,EXIT
        HDR     1+IMM
        fcc     "("
PAREN   jsr     DOCOL
        fdb     LIT,'),PARSE,DDROP,EXIT

* ( c-addr u -- n 1 | d 2 | 0 ) with $ # % prefixes, - and a final point
        HDR     7
        fcc     "NUMBER?"
NUMQ    jsr     DOCOL
        fdb     DUPE,LIT,3,EQUAL,ZBRAN,num0     'c'
        fdb     OVER,CAT,LIT,$27,EQUAL,ZBRAN,num0
        fdb     OVER,LIT,2,PLUS,CAT,LIT,$27,EQUAL,ZBRAN,num0
        fdb     DROP,ONEP,CAT,LIT,1,EXIT
num0    fdb     BASE,AT,TOR
        fdb     OVER,CAT,LIT,'$,EQUAL,ZBRAN,num1,LIT,16,BRAN,num3
num1    fdb     OVER,CAT,LIT,'#,EQUAL,ZBRAN,num2,LIT,10,BRAN,num3
num2    fdb     OVER,CAT,LIT,'%,EQUAL,ZBRAN,num4,LIT,2
num3    fdb     BASE,STORE,ONEM,SWAP,ONEP,SWAP
num4    fdb     DUPE,ZBRAN,numbad
        fdb     OVER,CAT,LIT,'-,EQUAL,DUPE,TOR,ZBRAN,num5
        fdb     ONEM,SWAP,ONEP,SWAP,DUPE,ZBRAN,numbd2
num5    fdb     OVER,CAT,LIT,'.,EQUAL,ZBRAN,num5a,BRAN,numbd2
num5a   fdb     DTOR,LIT,0,LIT,0,DRFROM,TONUM
        fdb     DUPE,ZEQ,ZBRAN,num7
        fdb     DDROP,DROP,RFROM,ZBRAN,num6,NEGATE
num6    fdb     LIT,1,BRAN,num9
num7    fdb     ONEM,ZBRAN,num7a,BRAN,numbd4
num7a   fdb     CAT,LIT,'.,EQUAL,ZBRAN,numbd3
        fdb     RFROM,ZBRAN,num8,DNEG
num8    fdb     LIT,2
num9    fdb     RFROM,BASE,STORE,EXIT
numbd4  fdb     DROP
numbd3  fdb     LIT,0           so that three cells go
        fdb     DROP
numbd2  fdb     RFROM,DROP
numbad  fdb     DDROP,LIT,0,RFROM,BASE,STORE,EXIT

        HDR     9
        fcc     "INTERPRET"
INTERP  jsr     DOCOL
int1    fdb     FRESH,PNAME,DUPE,ZBRAN,int9
        fdb     DDUP,FNAME,QDUP,ZBRAN,int4
        fdb     NIP,NIP,DUPE,NTOX,SWAP,IMMQ,STATE,AT,ZEQ,ORX,ZBRAN,int3
        fdb     EXECUT,DEPTH,ZLESS,ZBRAN,int1,LIT,-4,THROW
int3    fdb     COMMA,BRAN,int1
int4    fdb     DDUP,TOR,TOR,NUMQ,QDUP,ZBRAN,int7
        fdb     RFROM,RFROM,DDROP
        fdb     STATE,AT,ZBRAN,int6
        fdb     ONEM,ZBRAN,int5,SWAP,LITER
int5    fdb     LITER,BRAN,int1
int6    fdb     DROP,BRAN,int1
int7    fdb     RFROM,RFROM,UNDEF
int9    fdb     DDROP,EXIT

        HDR     6
        fcc     "REFILL"
REFILL  jsr     DOCOL
        fdb     VSID,AT,ZLESS,ZBRAN,ref1,LIT,0,EXIT
ref1    fdb     VLEVEL,AT,LIT,LBUFSZ,STAR,VLBUF,AT,PLUS
        fdb     DUPE,LIT,128,VSID,AT,RDLN,ZBRAN,ref2
        fdb     DDROP,LIT,0,EXIT
ref2    fdb     VSLEN,STORE,VSRC,STORE,LIT,0,TOIN,STORE,LIT,-1,EXIT

* The source is kept by CATCH's frame only when something throws
        HDR     8
        fcc     "EVALUATE"
EVAL    jsr     DOCOL
        fdb     SAVSRC,VSLEN,STORE,VSRC,STORE,LIT,-1,VSID,STORE
        fdb     LIT,0,BLK,STORE
        fdb     LIT,0,TOIN,STORE,INTERP,RSTSRC,EXIT
        HDR     8
        fcc     "SOURCE>R"
SAVSRC  ldx     vBLK
        pshu    x
        ldx     vLEVEL
        pshu    x
        ldx     vSID
        pshu    x
        ldx     vSLEN
        pshu    x
        ldx     vSRC
        pshu    x
        ldx     vTOIN
        pshu    x
        NEXT
        HDR     8
        fcc     "R>SOURCE"
RSTSRC  pulu    x
        stx     vTOIN
        pulu    x
        stx     vSRC
        pulu    x
        stx     vSLEN
        pulu    x
        stx     vSID
        pulu    x
        stx     vLEVEL
        pulu    x
        stx     vBLK
        NEXT
        HDR     8
        fcc     "INCLUDED"
INCLUD  jsr     DOCOL
        fdb     VLEVEL,AT,LIT,LEVELS-1,EQUAL,ZBRAN,inc0,LIT,-9,THROW
inc0    fdb     DUPE,TOR,PAD,SWAP,MOVE,LIT,13,PAD,RFROM,PLUS,CSTOR
        fdb     PAD,LIT,1,XOPEN,ZBRAN,inc1,DROP,LIT,-38,THROW
inc1    fdb     SAVSRC,LIT,0,BLK,STORE,DUPE,VSID,STORE,TOR,LIT,1,VLEVEL,PSTOR
        fdb     LIT,INCLP,CATCH,RFROM,XCLOSE,RSTSRC,THROW,EXIT
INCLP   jsr     DOCOL
incl1   fdb     REFILL,ZBRAN,incl2,INTERP,BRAN,incl1
incl2   fdb     EXIT
        HDR     7
        fcc     "INCLUDE"
INCLU   jsr     DOCOL
        fdb     PNAME,INCLUD,EXIT
        HDR     4
        fcc     "AMSG"
AMSG    CON     vMSG
        HDR     5
        fcc     "ABORT"
ABORT   pshs    d
        ldd     #-1
        lbra    THROW

        HDR     4
        fcc     "QUIT"
QUIT    pshs    d               the data stack stays
        ldu     vR0
        clrd
        std     vSTATE
        std     vSID
        std     vLEVEL
        std     vBLK
        ldy     #QLOOP
        puls    d
        NEXT
QLOOP   fdb     REFILL,ZBRAN,qbye
QENTRY  fdb     LIT,INTERP,CATCH,QDUP,ZBRAN,qok
QERR    fdb     DUPE,LIT,-1,EQUAL,ZBRAN,qer1,BRAN,qer3
qer1    fdb     DUPE,LIT,-2,EQUAL,ZBRAN,qer2,AMSG,DAT,TYPE,BRAN,qer3
qer2    fdb     DUPE,LIT,-28,EQUAL,ZBRAN,qer4,LIT,BMSG,LIT,5,TYPE,BRAN,qer3
qer4    fdb     LIT,QMSG,LIT,QMSGL,TYPE,BASE,AT,OVER,DECDOT,BASE,STORE
qer3    fdb     CR,SPSTO,QUIT
qok     fdb     STATE,AT,ZBRAN,qok1,BRAN,QLOOP
qok1    fdb     LIT,QOKM,LIT,3,TYPE,CR,BRAN,QLOOP
qbye    fdb     BYE
DECDOT  jsr     DOCOL           . in decimal
        fdb     LIT,10,BASE,STORE,DOT,EXIT
QMSG    fcc     "? error "
QMSGL   equ     *-QMSG
QOKM    fcc     " ok"
BMSG    fcc     "Break"

* From boot.asm: X the parameters, D their length, Y the end of the memory.
* From the top: parameters, data stack, return stack, line buffers.
COLD    leas    -16,s
        sts     vS0
        stx     vSRC
        tstd
        beq     cold1
        subd    #1              not the CR
cold1   std     vSLEN
        tfr     s,d
        subd    #256
        std     vR0
        tfr     d,u
        subd    #RSIZE-48
        std     vRLIM
        subd    #48+LBUFSZ*LEVELS
        std     vLBUF
        std     vTOP
        ldd     iEND
        std     vDP
        ldd     iLATST
        std     vLATST
        clrd
        std     vSTATE
        std     vTOIN
        std     vSID
        std     vLEVEL
        std     vHND
        std     vLEAVE
        std     vOVF
        std     vATX
        ldx     #WINS
cold0   std     ,x++
        cmpx    #ZEROED
        blo     cold0
        ldd     #10
        std     vBASE
        leau    -2,u            an intercept routine is given U; it needs none
        ldx     #SIGNAL
        SYS     $09             F$Icpt
        ldu     vR0
        ldy     #START
        NEXT
START   fdb     LIT,iINIT,AT,QDUP,ZBRAN,start1,CATCH,QDUP,ZBRAN,start1
        fdb     BRAN,main0
start1  fdb     LIT,iMAIN,AT,QDUP,ZBRAN,QENTRY
* A saved program: the rest of the command line is its source
        fdb     CATCH,QDUP,ZBRAN,main1
main0   fdb     DUPE,LIT,-2,EQUAL,ZBRAN,main2,AMSG,DAT,TYPE,CR,BRAN,main1
main2   fdb     DUPE,ONEP,ZBRAN,main1  nothing for ABORT
        fdb     LIT,QMSG+2,LIT,QMSGL-2,TYPE,DECDOT,CR
main1   fdb     BYE
LASTHD  equ     LINK
IMGEND  equ     *

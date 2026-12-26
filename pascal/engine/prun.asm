* prun: runs p7's P-code under NitrOS-9 Level 2 on a 6309
*   prun file [parameters]
* docs/pcode.md describes the machine and the file. In short:
*   D  the top of the evaluation stack      S  the rest of it
*   Y  the next instruction                 U  the frame
*   E  always 1, the page of the jump table; W is an instruction's address
* The program's data is at 0, as Level 2 has it. The P-code is in blocks of
* its own, up to MAXWIN of them mapped at a time.
MEMORY  equ     $6000           data memory at least; more with #nnK
STKMIN  equ     $1000           what must be left for the stack and the heap
MAXWIN  equ     4
PGSIZE  equ     7680            a block can be mapped at $E000, and $FE00 is
*                               not the program's
TAB     equ     $0100           the jump table
OUTBUF  equ     $0200           what standard output has waiting
INBUF   equ     $0300
WORK    equ     $0400           the file's header, then lines for errors
PARMS   equ     $0480           the command line
HDR     equ     7               a frame's header

* (OS-9 allows a process 16 paths)

F$Exit  equ     $06
F$Mem   equ     $07
F$Icpt  equ     $09
F$ID    equ     $0C
F$AllRAM equ    $39
F$MapBlk equ    $4F
F$ClrBlk equ    $50
F$DelRAM equ    $51
I$Create equ    $83
I$Open  equ     $84
I$Delete equ    $87
I$Seek  equ     $88
I$Read  equ     $89
I$Write equ     $8A
I$ReadLn equ    $8B
I$WritLn equ    $8C
I$GetStt equ    $8D
I$SetStt equ    $8E
I$Close equ     $8F

* a file variable: 22 bytes, then its element. All 0: never opened
f.path  equ     0
f.mode  equ     1               0 closed, 1 for reading, 2 for writing
f.flag  equ     2
f.state equ     3               reading: 0 f^ not read yet, 1 there, 2 the end
f.buf   equ     4
f.cnt   equ     6               what waits in the buffer
f.size  equ     8               of an element
f.ptr   equ     10              reading: the next in the buffer
f.eoln  equ     12              text, reading: f^ stands for a line's end
f.last  equ     13              the last one read was a line's end, or none
*                               was; writing: f^ has a value for put
f.arg   equ     14              the parameter naming it, $FF f.name, 0 none
f.tmp   equ     15              a temporary file's number
f.name  equ     16
f.next  equ     20              the next open file
f.elt   equ     22
* f.flag:
FLINE   equ     1               not a disk file: a line at a time
FSTD    equ     2               input or output
FOPEN   equ     4
FTEMP   equ     8               temporary. It is on the disk, and must be deleted,
*                               once a buffer is full; its path is 0 until then
FTEXT   equ     16
FTTY    equ     32              a terminal
FEND    equ     64              no more to read

* ours, in the direct page
        org     0
WBASE   rmb     2               where the current page of code is mapped
PAGE    rmb     1               its number
HLIM    rmb     2               the stack must stay above
HTOP    rmb     2               the heap's end
FREEL   rmb     2               its free blocks, by address
T0      rmb     2
T1      rmb     2
T2      rmb     2
IPSAV   rmb     2               Y, while a run-time routine works
CODE    rmb     2               the first block of code
PAGES   rmb     1               and how many
NWIN    rmb     1
VICT    rmb     1
WINS    rmb     3*MAXWIN        each window: its page ($FF: none), its address
STOP    rmb     2               the top of memory
OUTF    rmb     2               the file output
FID     rmb     2               a write's file, string, length, width
WSTR    rmb     2
WLEN    rmb     2
WWID    rmb     2
NEG     rmb     1
NUM     rmb     8
NUMEND  equ     .
LFOUND  rmb     2
HAVE    rmb     1               the blocks are ours
ERRNO   rmb     1
WR      rmb     1               a file is being opened for writing
ANY     rmb     1               a digit was read
TMPNO   rmb     1               the last temporary file's number
TNAME   rmb     8               its name
OPENL   rmb     2               the open files, each with a link to the next
* two reals at work: 53 bits, 16 more, the exponent and the sign
XM      rmb     13
YM      rmb     13
w.e     equ     10
w.s     equ     12
XE      equ     XM+w.e
XS      equ     XM+w.s
YE      equ     YM+w.e
YS      equ     YM+w.s
PR      rmb     16              a product
CY      rmb     2
AW      rmb     2
MW      rmb     2
CNT     rmb     1
RERR    rmb     1               the error if a real does not fit
* a decimal number: 0.DIGITS times 10 to the DPT
DB      rmb     2               where they are, a byte each
DN      rmb     2               how many
DPT     rmb     2
STICKY  rmb     1               some that are not 0 were dropped
IX      rmb     2
FD      rmb     2               fraction digits

NEXT    macro
        ldf     ,y+
        jmp     [,w]
        endm
NEXTE   macro
        lde     #TAB/256
        ldf     ,y+
        jmp     [,w]
        endm
SYS     macro
        swi2
        fcb     \1
        endm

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
        ldy     #20
        SYS     I$Read
        lbcs    oserr
        ldd     WORK
        cmpd    #$7037          p7P1
        lbne    badfile
        ldd     WORK+2
        cmpd    #$5031
        lbne    badfile
        ldd     WORK+8          the end of static storage
        std     <HTOP
        addd    #256
        std     <HLIM
        ldd     #0
        std     <FREEL
        ldd     WORK+8
        addd    #STKMIN
        lbcs    badmem
        cmpd    <STOP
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
        lda     #1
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
* not there: in place of the window whose turn it is
        ldb     <VICT
        incb
        cmpb    <NWIN
        blo     sp2
        clrb
sp2     stb     <VICT
        ldx     #WINS
        abx
        abx
        abx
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
        ldb     ,y+
        ldd     b,u
        NEXT
o_ldlw  pshs    d
        ldd     ,y++
        ldd     d,u
        NEXT
o_stl   tfr     d,x
        ldb     ,y+
        stx     b,u
        puls    d
        NEXT
o_stlw  tfr     d,x
        ldd     ,y++
        stx     d,u
        puls    d
        NEXT
o_lal   pshs    d
        ldb     ,y+
        leax    b,u
        tfr     x,d
        NEXT
o_lalw  pshs    d
        ldd     ,y++
        leax    d,u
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
        pshs    d
        ldb     ,y+
        abx
        puls    d
        std     ,x
        puls    d
        NEXT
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
o_stx   pshs    d
        bsr    link
        ldd     ,y++
        leax    d,x
        puls    d
        std     ,x
        puls    d
        NEXT
o_lax   pshs    d
        bsr    link
        ldd     ,y++
        leax    d,x
        tfr     x,d
        NEXT
link    leax    ,u
        ldb     ,y+
lk1     ldx     5,x
        decb
        bne     lk1
        rts
o_adi   tfr     d,x
        ldb     ,y+
        sex
        pshs    x
        addd    ,s++
        lbvs    ovf
        NEXT
o_adiw  addd    ,y++
        lbvs    ovf
        NEXT
o_adp   tfr     d,x
        ldb     ,y+
        abx
        tfr     x,d
        NEXT
o_adpw  addd    ,y++
        NEXT
o_adu   ldx     ,s
        pshs    d
        ldd     ,y++
        leax    d,x
        puls    d
        stx     ,s
        NEXT
o_addp  addd    ,s++
        NEXT
o_idx1  subd    ,y++
        tsta
        lbne    badidx
        cmpb    ,y+
        lbhs    badidx
        NEXT
o_idx2  subd    ,y++
        tsta
        lbne    badidx
        cmpb    ,y+
        lbhs    badidx
        lslb
        rola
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
o_jmp   tfr     d,x
jmpb    ldb     ,y
        leay    b,y
xnext   tfr     x,d
        NEXT
o_jmpw  tfr     d,x
        ldd     ,y
        leay    d,y
        tfr     x,d
        NEXT
o_jf    tstb
        beq     jshort
        leay    1,y
        puls    d
        NEXT
jshort  ldb     ,y
        leay    b,y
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
        beq     o_jmp
        leay    1,y
        puls    d
        NEXT
o_jfkw  tstb
        beq     o_jmpw
        leay    2,y
        puls    d
        NEXT
o_jtk   tstb
        bne     o_jmp
        leay    1,y
        puls    d
        NEXT
o_jtkw  tstb
        bne     o_jmpw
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
o_caseq tfr     d,x
        ldb     ,y+
        sex
        cmpr    x,d
        lbeq     jmpb
        leay    1,y
        tfr     x,d
        NEXT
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
        lbra     xnext
* a for's end: x and its last value; unless they are equal, on by one and
* round again
o_nxtul tfr     d,x
        ldb     ,y+
        leas    -2,s
        stx     ,s
        leax    b,u
        ldb     ,y+
        ldd     b,u
        cmpd    ,x
        beq     nxend
        ldd     ,x
        incd
        std     ,x
nxgo    ldb     ,y
        leay    b,y
        puls    d
        NEXT
nxend   leay    1,y
        puls    d
        NEXT
o_nxtdl tfr     d,x
        ldb     ,y+
        leas    -2,s
        stx     ,s
        leax    b,u
        ldb     ,y+
        ldd     b,u
        cmpd    ,x
        beq     nxend
        ldd     ,x
        decd
        std     ,x
        bra     nxgo
o_nxtulw pshs   d
        ldd     ,y++
        leax    d,u
        bra     nxup
o_nxtug pshs    d
        ldx     ,y++
nxup    ldd     ,y++
        ldd     d,u
        cmpd    ,x
        beq     nxlend
        ldd     ,x
        incd
nxlgo   std     ,x
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
nxlend  leay    2,y
        puls    d
        NEXT
o_nxtdlw pshs   d
        ldd     ,y++
        leax    d,u
        bra     nxdn
o_nxtdg pshs    d
        ldx     ,y++
nxdn    ldd     ,y++
        ldd     d,u
        cmpd    ,x
        beq     nxlend
        ldd     ,x
        decd
        bra     nxlgo

* calls. A frame, from U up: the caller's U, its page, where to go on in
* it, the static link; then the arguments
o_call  pshs    d
        pshs    u
        bra     call2
o_callx pshs    d
        lbsr     link
        pshs    x
call2   ldb     ,y+
        ldx     ,y++
call3   stb     <T0             page T0, place X; the link is pushed
        tfr     y,d
        subd    <WBASE
        pshs    d
        lda     <PAGE
        pshs    a
        pshs    u
        lda     <T0
        cmpa    <PAGE
        beq     call4
        lbsr    setpage
call4   ldy     <WBASE
        addr    x,y
        leau    ,s
        tfr     s,d
        subd    ,y++            the frame
        blo     stkovf
        cmpd    <HLIM
        blo     stkovf
        tfr     d,s
        NEXT
stkovf  leay    1,y             in its first instruction
        sty     <IPSAV
stkov2  ldb     #25             (there are 256 bytes under S)
        lbra    rterr
* the procedure whose descriptor is under its static link
o_calli std     <T1
        puls    x
        ldd     <T1
        pshs    d
        ldb     ,x
        ldx     1,x
        bra     call3
o_ret   clra
        ldb     ,y+
        bra     ret2
o_retw  ldd     ,y++
ret2    std     <T1
        lbsr     unframe
        puls    d
        NEXT
o_retf  clra
        ldb     ,y+
        bra     retf2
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
o_sub   tfr     d,x
        puls    d
        pshs    x
        subd    ,s++
        lbvs     ovf
        NEXT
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
        ldy     #20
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
        std     <T2             bytes to come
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
        lda     f.mode,x        input and output: nothing is taken back
        deca
        cmpa    <WR
        lbeq    op9
        lda     <WR
        lbeq    notread
        ldb     #13
        lbra    rterr
op1     lda     f.arg,x
        beq     temp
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
nm2     SYS     I$Open
        lbcs    cannot
        lbra    op5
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

* ------------------------------------------------------------------ reals
* IEEE doubles, every operation correctly rounded, half to even. There are
* no infinities: what is too large is an error.

* the real at X to the work number at Y; Z if it is 0
unpack  ldq     ,x
        stq     ,y
        ldq     4,x
        stq     4,y
        clrd
        std     8,y
        ldd     ,y
        sta     w.s,y
        anda    #$7F
        lsrd
        lsrd
        lsrd
        lsrd
        std     w.e,y
        beq     un2
        clr     ,y
        ldb     1,y
        andb    #15
        orb     #16
        stb     1,y
        rts
un2     incb                    0, or a subnormal one
        std     w.e,y
        clr     ,y              (B was 0 to 15 with the exponent 0)
        ldd     ,y
        ord     2,y
        ord     4,y
        ord     6,y
        beq     up9
un3     ldb     1,y
        bitb    #16
        bne     up9
        bsr     shl
        ldd     w.e,y
        decd
        std     w.e,y
        bra     un3
up9     rts
* the work number at Y left by one; shl4 without its last 16 bits, and the
* carry in
shl     ldd     8,y
        asld
        std     8,y
shl4    ldw     6,y
        ldd     4,y
        rolw
        rold
        stw     6,y
        std     4,y
        ldw     2,y
        ldd     ,y
        rolw
        rold
        stw     2,y
        std     ,y
        rts
* right by one; the last bit stays 1 if a 1 went out
shr     ldd     ,y
        ldw     2,y
        lsrd
        rorw
        std     ,y
        stw     2,y
        ldd     4,y
        ldw     6,y
        rord
        rorw
        std     4,y
        stw     6,y
        ldd     8,y
        rord
        bcc     sr9
        orb     #1
sr9     std     8,y
        rts

* the work number at Y, not 0, rounded: the real at X
pack    ldd     ,y
        bne     pk2
        ldq     2,y             left by 16
        stq     ,y
        ldq     6,y
        stq     4,y
        clrd
        std     8,y
        ldd     w.e,y
        subd    #16
        std     w.e,y
        bra     pack
pk2     cmpd    #$20
        blo     pk3
        bsr     shr
        ldd     w.e,y
        incd
        std     w.e,y
        ldd     ,y
        bra     pk2
pk3     cmpd    #$10
        bhs     pk4
        lbsr     shl
        ldd     w.e,y
        decd
        std     w.e,y
        ldd     ,y
        bra     pk3
pk4     ldd     w.e,y
        bgt     pk5
        cmpd    #-60            subnormal
        bge     pk4a
        ldd     #-60
        std     w.e,y
pk4a    bsr     shr
        ldd     w.e,y
        incd
        std     w.e,y
        cmpd    #1
        blt     pk4a
pk5     ldd     8,y
        cmpd    #$8000
        blo     pk7
        bhi     pk6
        ldb     7,y
        bitb    #1
        beq     pk7
pk6     ldq     4,y
        addw    #1
        adcd    #0
        stq     4,y
        bcc     pk7
        ldq     ,y
        addw    #1
        adcd    #0
        stq     ,y
pk7     ldd     w.e,y
        decd
        cmpd    #$7FF
        bge     toolarge
        asld
        asld
        asld
        asld
        addd    ,y              the leading 1 adds the 1 to the exponent
        cmpd    #$7FF0
        bhs     toolarge
        tst     w.s,y
        bpl     pk8
        ora     #$80
pk8     std     ,x
        ldd     2,y
        std     2,x
        ldq     4,y
        stq     4,x
        rts
toolarge ldb    <RERR
        lbra    rterr

* x op y: y is at S, x at S+8 and so is the result
r_rsub  lda     ,s
        eora    #$80
        sta     ,s
r_radd  leax    8,s
        ldy     #XM
        lbsr    unpack
        bne     ra1
        ldq     ,s              0 + y
        stq     8,s
        ldq     4,s
        stq     12,s
        bra     ra9
ra1     leax    ,s
        ldy     #YM
        lbsr    unpack
        bne     ra2
ra9     leas    8,s
        lbra    rtend
ra2     ldd     <XE
        subd    <YE
        bge     ra4
        pshs    d               x becomes the one with the larger exponent
        ldx     #XM
        ldb     #13
ra3     lda     ,x
        lde     13,x
        ste     ,x+
        sta     12,x
        decb
        bne     ra3
        puls    d
        negd
ra4     cmpd    #60
        bls     ra5
        ldb     #60
ra5     stb     <CNT
        ldy     #YM
ra6     ldb     <CNT            y as far right as that
        subb    #16
        blo     ra7
        stb     <CNT
        ldx     8,y
        ldq     4,y
        stq     6,y
        ldq     ,y
        stq     2,y
        clrd
        std     ,y
        cmpx    #0
        beq     ra6
        ldb     9,y
        orb     #1
        stb     9,y
        bra     ra6
ra7     tst     <CNT
        beq     ra8
        lbsr    shr
        dec     <CNT
        bra     ra7
ra8     lda     <XS
        eora    <YS
        bmi     rs1
        ldd     <XM+8
        addd    <YM+8
        std     <XM+8
        ldd     <XM+6
        adcd    <YM+6
        std     <XM+6
        ldd     <XM+4
        adcd    <YM+4
        std     <XM+4
        ldd     <XM+2
        adcd    <YM+2
        std     <XM+2
        ldd     <XM
        adcd    <YM
        std     <XM
        bra     fit
rs1     ldd     <XM+8
        subd    <YM+8
        std     <XM+8
        ldd     <XM+6
        sbcd    <YM+6
        std     <XM+6
        ldd     <XM+4
        sbcd    <YM+4
        std     <XM+4
        ldd     <XM+2
        sbcd    <YM+2
        std     <XM+2
        ldd     <XM
        sbcd    <YM
        std     <XM
        bcc     rs3
        com     <XS             y was larger: turned round. (The exponents
        clrd                    were equal, and the last 16 bits are 0)
        subd    <XM+6
        std     <XM+6
        ldd     #0
        sbcd    <XM+4
        std     <XM+4
        ldd     #0
        sbcd    <XM+2
        std     <XM+2
        ldd     #0
        sbcd    <XM
        std     <XM
rs3     ldd     <XM
        ord     <XM+2
        ord     <XM+4
        ord     <XM+6
        ord     <XM+8
        bne     fit
rzero   clrd
        clrw
        stq     8,s
        stq     12,s
        lbra    ra9
fit     leax    8,s
        ldy     #XM
        lbsr    pack
        lbra    ra9

r_rsqr  ldq     4,s
        leas    -8,s
        stq     4,s
        ldq     8,s
        stq     ,s
r_rmul  leax    8,s
        ldy     #XM
        lbsr    unpack
        beq     rzero
        leax    ,s
        ldy     #YM
        lbsr    unpack
        beq     rzero
        lda     <XS
        eora    <YS
        sta     <XS
        ldd     <XE
        addd    <YE
        subd    #1023+4
        std     <XE
        clrd
        clrw
        stq     <PR
        stq     <PR+4
        stq     <PR+8
        stq     <PR+12
        pshs    u
        ldu     #YM+8
        ldy     #PR+16
        lda     #4
        sta     <CNT
mu1     ldd     ,--u
        std     <MW
        beq     mu5
        clrd
        std     <CY
        ldx     #XM+8
mu2     ldd     ,--x
        std     <AW
        muld    <MW             it takes both as signed
        tst     <AW
        bpl     mu3
        addd    <MW
mu3     tst     <MW
        bpl     mu4
        addd    <AW
mu4     addw    ,--y
        adcd    #0
        addw    <CY
        adcd    #0
        stw     ,y
        std     <CY
        cmpx    #XM
        bne     mu2
        std     ,--y
        leay    8,y
        bra     mu6
mu5     leay    -2,y
mu6     dec     <CNT
        bne     mu1
        puls    u
        ldq     <PR+2
        stq     <XM
        ldq     <PR+6
        stq     <XM+4
        ldd     <PR+12
        ord     <PR+14
        beq     mu7
        ldd     #1
mu7     ord     <PR+10
        std     <XM+8
        lbra    fit

r_rdiv  leax    ,s
        ldy     #YM
        lbsr    unpack
        lbeq    badzer2
        leax    8,s
        ldy     #XM
        lbsr    unpack
        lbeq    rzero
        lda     <XS
        eora    <YS
        sta     <XS
        ldd     <XE
        subd    <YE
        addd    #1023-3
        std     <XE
        bsr     cmpxy
        bcc     dv1
        ldy     #XM
        andcc   #$FE
        lbsr    shl4
        ldd     <XE
        decd
        std     <XE
dv1     ldx     #PR             56 bits of the quotient
dv2     ldb     #1
        stb     ,x              (the 1 comes out after 8)
dv3     bsr     cmpxy
        bcs     dv4
        ldy     #XM
        bsr     subxy
        orcc    #1
        bra     dv5
dv4     andcc   #$FE
dv5     rol     ,x
        pshs    cc
        ldy     #XM
        andcc   #$FE
        lbsr    shl4
        puls    cc
        bcc     dv3
        leax    1,x
        cmpx    #PR+7
        bne     dv2
        ldd     <XM             is there more?
        ord     <XM+2
        ord     <XM+4
        ord     <XM+6
        beq     dv6
        ldd     #1
dv6     std     <XM+8
        clr     <XM
        ldq     <PR
        stq     <XM+1
        lda     <PR+4
        sta     <XM+5
        ldd     <PR+5
        std     <XM+6
        lbra    fit
badzer2 ldb     #3
        lbra    rterr
* the first four words of x and y: C if x is lower
cmpxy   ldd     <XM
        cmpd    <YM
        bne     cx9
        ldd     <XM+2
        cmpd    <YM+2
        bne     cx9
        ldd     <XM+4
        cmpd    <YM+4
        bne     cx9
        ldd     <XM+6
        cmpd    <YM+6
cx9     rts
subxy   ldd     <XM+6
        subd    <YM+6
        std     <XM+6
        ldd     <XM+4
        sbcd    <YM+4
        std     <XM+4
        ldd     <XM+2
        sbcd    <YM+2
        std     <XM+2
        ldd     <XM
        sbcd    <YM
        std     <XM
        rts

* x, the remainder; y, twice the root so far; PR, the rest of the number
r_sqrt  leax    ,s
        ldy     #XM
        lbsr    unpack
        lbeq    rtend
        tst     <XS
        bpl     sq2
        ldb     #11
        lbra    rterr
sq2     ldd     <XE
        subd    #1023
        asrd
        pshs    cc
        addd    #1023-3
        std     <XE
        lda     #10             54 bits of it, at the top
        puls    cc
        bcc     sq3
        inca
sq3     sta     <CNT
sq4     andcc   #$FE
        lbsr    shl4
        dec     <CNT
        bne     sq4
        ldq     <XM
        stq     <PR
        ldq     <XM+4
        stq     <PR+4
        clrd
        clrw
        stq     <XM
        stq     <XM+4
        stq     <YM
        stq     <YM+4
        lda     #55
        sta     <CNT
sq5     lda     #2              two more bits
sq6     pshs    a
        ldy     #PR
        andcc   #$FE
        lbsr    shl4
        ldy     #XM
        lbsr    shl4
        puls    a
        deca
        bne     sq6
        ldy     #YM
        orcc    #1
        lbsr    shl4
        lbsr    cmpxy
        bcs     sq7
        lbsr     subxy
        ldb     <YM+7
        eorb    #3
        bra     sq8
sq7     ldb     <YM+7
        eorb    #1
sq8     stb     <YM+7
        dec     <CNT
        bne     sq5
        ldd     <XM
        ord     <XM+2
        ord     <XM+4
        ord     <XM+6
        beq     sq9
        ldd     #1
sq9     std     <XM+8
        ldq     <YM
        stq     <XM
        ldq     <YM+4
        stq     <XM+4
        leax    ,s
        ldy     #XM
        lbsr    pack
        lbra    rtend

* below 0, 0 or above it, as x is below, at or above y
r_rcmp  leax    ,s
        bsr     nozero
        leax    8,s
        bsr     nozero
        lda     8,s
        eora    ,s
        bmi     rc3             the signs differ
        ldd     8,s
        cmpd    ,s
        bne     rc1
        ldd     10,s
        cmpd    2,s
        bne     rc1
        ldd     12,s
        cmpd    4,s
        bne     rc1
        ldd     14,s
        cmpd    6,s
        bne     rc1
        clrd
        bra     rc9
rc1     blo     rc2
        lda     8,s
        bra     rc4
rc2     lda     8,s
        coma
        bra     rc4
rc3     lda     8,s
rc4     bmi     rc5             A negative: x is lower
        ldd     #1
        bra     rc9
rc5     ldd     #-1
rc9     leas    16,s
        lbra    rtres
* -0 at X is 0
nozero  ldd     ,x
        cmpd    #$8000
        bne     nz9
        ldd     2,x
        ord     4,x
        ord     6,x
        bne     nz9
        std     ,x
nz9     rts
r_rneg  lda     ,s
        eora    #$80
        sta     ,s
        lbra    rtend
r_rabs  lda     ,s
        anda    #$7F
        sta     ,s
        lbra    rtend
r_rswp  leax    ,s
        ldb     #8
rw1     lda     ,x
        lde     8,x
        ste     ,x+
        sta     7,x
        decb
        bne     rw1
        lbra    rtend

* integers made reals: the top one, and one under a real
r_flt   ldd     ,s
        leas    -6,s
        leax    ,s
        bsr     cvt
        lbra    rtend
r_flt2  ldd     8,s
        std     <T1
        leax    ,s
        leas    -6,s
        leay    ,s
        ldw     #8
        tfm     x+,y+
        ldd     <T1
        leax    8,s
        bsr     cvt
        lbra    rtend
* D: a real at X
cvt     sta     <XS
        bpl     cv1
        negd
cv1     cmpd    #0
        beq     cv9
        ldw     #1023+15
cv2     tsta
        bmi     cv3
        asld
        decw
        bra     cv2
cv3     anda    #$7F
        pshs    a
        asld
        asld
        asld
        asld
        asld
        std     2,x
        puls    a
        lsra
        lsra
        lsra
        sta     <T0
        tfr     w,d
        asld
        asld
        asld
        asld
        orb     <T0
        tst     <XS
        bpl     cv4
        ora     #$80
cv4     std     ,x
        clrd
        std     4,x
        std     6,x
        rts
cv9     std     ,x
        std     2,x
        std     4,x
        std     6,x
        rts

r_trunc ldb     #20
        bra     tn0
r_round ldb     #12
tn0     stb     <ANY            the error, and which it is
        leax    ,s
        ldy     #XM
        lbsr    unpack
        beq     tn8
        ldd     <XE
        subd    #1023
        cmpd    #-1
        blt     tn8
        cmpd    #15
        bgt     tn9
        negb
        addb    #20
        stb     <CNT
        ldq     <XM
tn1     lsrd
        rorw
        dec     <CNT
        bne     tn1
        tfr     w,d             C: the first bit after the point
        bcc     tn2
        lde     <ANY
        cmpe    #12
        bne     tn2
        incd
        beq     tn9
tn2     tst     <XS
        bmi     tn3
        cmpd    #32767
        bhi     tn9
        bra     tn7
tn3     cmpd    #32768
        bhi     tn9
        negd
tn7     leas    8,s
        lbra    rtres
tn8     clrd
        bra     tn7
tn9     ldb     <ANY
        lbra    rterr

* for the library: scale(x, n), x times 2 to the n; expo(x)
r_scale leax    2,s
        ldy     #XM
        lbsr    unpack
        lbeq    drop2
        ldd     <XE
        addd    ,s
        std     <XE
        leax    2,s
        lbsr    pack
        lbra    drop2
r_expo  leax    ,s
        ldy     #XM
        lbsr    unpack
        beq     tn8
        ldd     <XE
        subd    #1022
        bra     tn7
* x may be given to ln, to exp
r_lnok  ldd     ,s
        bmi     ln1
        ord     2,s
        ord     4,s
        ord     6,s
        lbne    rtend
ln1     ldb     #10
        lbra    rterr
r_expok ldd     ,s
        lbmi    rtend
        cmpd    #$4086          709.7827...
        lblo    rtend
        bhi     ek1
        ldd     2,s
        cmpd    #$2E42
        lblo    rtend
        bhi     ek1
        ldd     4,s
        cmpd    #$FEFA
        lblo    rtend
ek1     ldb     #26
        lbra    rterr

* ------------------------------------------------- reals and their digits
* Exact: a real is a whole number times a power of 2, and so has an end in
* decimal too. At most DMAX digits are kept.
DMAX    equ     800
dstart  ldd     <HTOP           in the free memory
        addd    #64
        std     <DB
        addd    #DMAX+4+120
        pshs    d
        tfr     s,d
        subd    ,s++
        bcc     dt1
        ldb     #25
        lbra    rterr
dt1     clrd
        std     <DN
        std     <DPT
        sta     <STICKY
        rts
* the last zeros go
dtrim   ldd     <DN
        beq     dt9
        ldx     <DB
        leax    d,x
dt2     tst     ,-x
        bne     dt9
        decd
        bne     dt2
dt9     std     <DN
        rts
* the number times B, to 64, with A added at the last digit
dmul    stb     <MW
        sta     <CY
        ldd     <DN
        beq     dm2
        tfr     d,y
        ldx     <DB
        leax    d,x
dm1     lda     ,-x
        ldb     <MW
        mul
        addb    <CY
        adca    #0
        divd    #10
        stb     <CY
        sta     ,x
        leay    -1,y
        bne     dm1
dm2     ldb     <CY             up to two more in front
        beq     dm9
        clra
        divd    #10
        std     <AW             the units, the tens
        ldw     #1
        tstb
        beq     dm3
        incw
dm3     ldd     <DN
        beq     dm4
        ldx     <DB
        leax    d,x
        leax    -1,x
        tfr     x,d
        addr    w,d
        tfr     d,y
        pshsw
        ldw     <DN
        tfm     x-,y-
        pulsw
dm4     ldx     <DB
        ldd     <AW
        tstb
        beq     dm5
        stb     ,x+
dm5     sta     ,x
        ldd     <DPT
        addr    w,d
        std     <DPT
        ldd     <DN
        addr    w,d
        std     <DN
        cmpd    #DMAX
        bls     dm9
        ldx     <DB             one or two too many
        leax    DMAX,x
        lda     ,x
        ldw     <DN
        cmpw    #DMAX+1
        beq     dm6
        ora     1,x
dm6     ora     <STICKY
        sta     <STICKY
        ldd     #DMAX
        std     <DN
dm9     rts
* the number divided by 256
dshr8   ldy     <DN
        beq     dm9
        pshs    u
        ldx     <DB
        tfr     x,u
        clrb
dr1     lda     #10
        mul
        addb    ,x+
        adca    #0
        bne     dr2
        cmpu    <DB
        beq     dr3
dr2     sta     ,u+
        bra     dr4
dr3     ldw     <DPT            no digit yet
        decw
        stw     <DPT
dr4     leay    -1,y
        bne     dr1
        ldx     <DB
        leax    DMAX,x
dr5     tstb
        beq     dr8
        lda     #10
        mul
        tsta
        bne     dr6
        cmpu    <DB
        bne     dr6
        ldw     <DPT
        decw
        stw     <DPT
        bra     dr5
dr6     pshs    x
        cmpu    ,s++
        bhs     dr7
        sta     ,u+
        bra     dr5
dr7     lda     #1              no more room
        sta     <STICKY
dr8     tfr     u,d
        subd    <DB
        std     <DN
        puls    u
        lbra    dtrim

* the digits of the work number x, not 0
dfrom   ldd     <XE
        subd    #1075
        std     <XE             times 2 to the XE
        lda     #7
        sta     <CNT
df1     tst     <XM+7           its last bytes, while they are 0, are left out
        bne     df2
        ldx     #XM+6
        ldy     #XM+7
        ldw     #7
        tfm     x-,y-
        clr     <XM
        ldd     <XE
        addd    #8
        std     <XE
        dec     <CNT
        bra     df1
df2     ldx     #XM+8
        ldb     <CNT
        negb
        leax    b,x
df3     lda     ,x+             half a byte at a time
        pshs    a,x
        lsra
        lsra
        lsra
        lsra
        ldb     #16
        lbsr    dmul
        lda     ,s
        anda    #15
        ldb     #16
        lbsr    dmul
        puls    a,x
        cmpx    #XM+8
        bne     df3
        lbsr    dtrim
* times 2 to the XE
df4     ldd     <XE
        beq     df9
        bmi     df6
        cmpd    #6
        blo     df5
        subd    #6
        std     <XE
        ldd     #64
        lbsr    dmul
        lbsr    dtrim
        bra     df4
df5     bsr    twoto
        clra
        lbsr    dmul
        lbra    dtrim
df6     addd    #8
        bgt     df7
        std     <XE
        lbsr    dshr8
        bra     df4
df7     cmpb    #7              -1 to -7: 7 to 1 up, then 8 down
        bne     df8
        ldd     #2
        lbsr    dmul
        ldb     #6
df8     bsr     twoto
        clra
        lbsr    dmul
        lbsr    dtrim
        lbra    dshr8
df9     rts
* B: 2 to the B
twoto   lda     #1
tw1     decb
        bmi     tw2
        lsla
        bra     tw1
tw2     tfr     a,b
        rts
* only the first D digits, rounded, a half away from 0
dround  tsta
        bpl     do1
        clrd
        std     <DN
        rts
do1     cmpd    <DN
        bhs     df9
        std     <DN
        ldx     <DB
        leax    d,x
        lda     ,x
        cmpa    #5
        lblo    dtrim
do2     cmpx    <DB
        beq     do3
        lda     ,-x
        inca
        cmpa    #10
        beq     do2
        sta     ,x+
        tfr     x,d
        subd    <DB
        std     <DN
        rts
do3     lda     #1
        sta     ,x
        ldd     #1
        std     <DN
        ldd     <DPT
        incd
        std     <DPT
        rts

* wrr(x, w, d, f)
r_wrr   ldd     ,s
        std     <FID
        ldd     4,s
        lbsr    width
        ldd     2,s
        cmpd    #-32767
        beq     wr1
        cmpd    #0
        bgt     wr0
        ldb     #23
        lbra    rterr
wr0     cmpd    #300
        ble     wr1
        ldd     #300
wr1     std     <FD
        lbsr    wfile
        lbsr    dstart
        ldd     #1
        std     <DPT
        leax    6,s
        ldy     #XM
        lbsr    unpack
        beq     wr2
        clrd
        std     <DPT
        lbsr    dfrom
wr2     clrd
        std     <IX
        lda     <FD
        lbmi    wre
* fixed point
        ldd     <DPT
        addd    <FD
        lbsr    dround
        bsr     wrsign
        ldd     <DPT
        bgt     wr3
        ldd     #1
wr3     addd    <FD
        incd
        bsr     wrpad
        ldd     <DPT
        bgt     wr4
        std     <IX
        lda     #'0
        lbsr    putc
        bra     wr5
wr4     bsr     wrdig
wr5     lda     #'.
        lbsr    putc
        ldd     <FD
        bsr     wrdig
drop14  leas    14,s
        lbra    rtend
* a minus only before a number that is not 0
wrsign  ldd     <DN
        bne     wg9
        clr     <XS
wg9     rts
* blanks before D characters and a minus, and the minus
wrpad   tst     <XS
        bpl     wp1
        incd
wp1     std     <WLEN
        ldx     <FID
        ldd     <WWID
        subd    <WLEN
        ble     wp3
        tfr     d,y
        lda     #32
wp2     lbsr    putc
        leay    -1,y
        bne     wp2
wp3     tst     <XS
        bpl     wg9
        lda     #'-
        lbra    putc
* D digits from number IX on
wrdig   tfr     d,y
wd2     ldx     <DB
        ldd     <IX
        bmi     wd3
        cmpd    <DN
        bhs     wd3
        lda     d,x
        adda    #'0
        bra     wd4
wd3     lda     #'0
wd4     ldx     <FID
        lbsr    putc
        ldd     <IX
        incd
        std     <IX
        leay    -1,y
        bne     wd2
        rts
* floating point
wre     ldd     <WWID
        subd    #7
        bgt     we1
        ldd     #1
we1     cmpd    #300
        ble     we2
        ldd     #300
we2     std     <FD
        ldd     <DPT            a third digit of the exponent takes one of
        decd                    the fraction's
        bpl     we3
        negd
we3     cmpd    #100
        blo     we6
        bne     we5
        tst     <DPT            1e-100, unless it is rounded to 1e-99
        bpl     we5
        ldw     <FD
        incw
        cmpw    <DN
        bhs     we5
        ldx     <DB
we4     lda     ,x+
        cmpa    #9
        bne     we5
        decw
        bne     we4
        lda     ,x
        cmpa    #5
        bhs     we6
we5     ldd     <FD
        cmpd    #1
        beq     we6
        decd
        std     <FD
we6     ldd     <FD
        incd
        lbsr    dround
        lbsr     wrsign
        ldd     <DPT
        decd
        std     <DPT            the exponent
        bpl     we7
        negd
we7     std     <T1
        ldd     <FD
        addd    #6
        ldx     <T1
        cmpx    #100
        blo     we8
        incd
we8     tst     <XS             a blank if there is no minus
        bmi     we9
        incd
we9     lbsr     wrpad
        tst     <XS
        bmi     we10
        lda     #32
        ldx     <FID
        lbsr    putc
we10    ldd     #1
        lbsr     wrdig
        lda     #'.
        lbsr    putc
        ldd     <FD
        lbsr     wrdig
        lda     #'e
        lbsr    putc
        lda     #'+
        tst     <DPT
        bpl     we11
        lda     #'-
we11    lbsr    putc
        ldd     <T1
        lbsr    digits
        cmpx    #NUMEND-1
        bne     we12
        lda     #'0
        sta     ,-x
we12    tfr     x,y
we13    lda     ,y+
        ldx     <FID
        lbsr    putc
        cmpy    #NUMEND
        bne     we13
        lbra    drop14

* rdr(f): a real
r_rdr   puls    x
        stx     <FID
        lbsr    blanks
        lbsr    dstart
        ldx     <FID
        clrd
        sta     <XS
        std     <T1             the exponent
        lda     f.elt+1,x
        cmpa    #'+
        beq     rr1
        cmpa    #'-
        bne     rr2
        sta     <XS
        com     <XS             (- is $2D)
rr1     clr     f.state,x
rr2     lbsr    needdig
rr3     lbsr     adddig
        beq     rr4
        ldd     <DPT
        incd
        std     <DPT
rr4     lbsr    nextdig
        blo     rr3
        cmpa    #'.-'0
        bne     rr6
        clr     f.state,x
        lbsr    needdig
rr5     lbsr     adddig
        bne     rr5a
        ldd     <DPT            a 0 before the first other digit
        decd
        std     <DPT
rr5a    lbsr    nextdig
        blo     rr5
rr6     anda    #$DF
        cmpa    #('e-'0)&$DF
        bne     rr10
        clr     f.state,x
        clr     <NEG
        lbsr    peek
        cmpa    #'+
        beq     rr7
        cmpa    #'-
        bne     rr8
        inc     <NEG
rr7     clr     f.state,x
rr8     lbsr    needdig
rr9     clr     f.state,x
        pshs    a
        ldd     <T1
        cmpd    #1000
        bhs     rr9a
        muld    #10
        tfr     w,d
        addb    ,s
        adca    #0
        std     <T1
rr9a    leas    1,s
        bsr     nextdig
        blo     rr9
        tst     <NEG
        beq     rr10
        ldd     #0
        subd    <T1
        std     <T1
rr10    leas    -8,s
        lbsr    dtrim
        ldd     <DN
        beq     rr0
        ldd     <DPT
        addd    <T1
        std     <DPT
        cmpd    #-330
        blt     rr0
        ldb     #27
        stb     <RERR
        ldd     <DPT
        cmpd    #310
        lbgt    toolarge
        bsr     dreal
        leax    ,s
        ldy     #XM
        lbsr    pack
        ldb     #26
        stb     <RERR
        lbra    rtend
rr0     clrd
        clrw
        stq     ,s
        stq     4,s
        lbra    rtend
* digit A at the end, and the character is taken; Z if it is a leading 0
adddig  clr     f.state,x
        ldw     <DN
        bne     ag1
        tsta
        beq     ag9
ag1     cmpw    #DMAX
        blo     ag2
        ora     <STICKY
        sta     <STICKY
        lda     #1              (not Z)
        rts
ag2     pshs    x
        ldx     <DB
        addr    w,x
        sta     ,x
        incw
        stw     <DN
        puls    x
        lda     #1
ag9     rts
* the next character less '0 in A; lower than 10 if it is a digit
nextdig lbsr    peek
        suba    #'0
        cmpa    #10
        rts
needdig bsr     nextdig
        blo     ag9
        ldb     #17
        lbra    rterr
* the decimal number, not 0, as work number x
dreal   ldd     #1021
        std     <XE
dl1     ldd     <DPT            down below 1
        ble     dl2
        lbsr    dshr8
        ldd     <XE
        addd    #8
        std     <XE
        bra     dl1
dl2     beq     dl4             and up to 0.5 or more
        cmpd    #-1
        beq     dl3
        ldb     #6
        bra     dl5
dl3     ldb     #3
        bra     dl5
dl4     lda     [DB]
        cmpa    #5
        bhs     dl6
        ldb     #1
dl5     clra
        tfr     d,w
        pshs    d
        ldd     <XE
        subd    ,s++
        std     <XE
        tfr     w,d             (kept there)
        bsr    twoto2
        bra     dl1
dl6     clrd                    54 bits, 6 at a time
        clrw
        stq     <XM
        stq     <XM+4
        lda     #9
        sta     <CNT
dl7     ldd     #64
        lbsr    dmul
        lbsr    dtrim
        clr     <ANY
dl8     ldd     <DPT            what is before the point
        ble     dl10
        decd
        std     <DPT
        lda     <ANY
        ldb     #10
        mul
        ldw     <DN
        beq     dl9
        decw
        stw     <DN
        ldx     <DB
        addb    ,x+
        stx     <DB
dl9     stb     <ANY
        bra     dl8
dl10    ldy     #XM
        lda     #6
dl11    pshs    a
        andcc   #$FE
        lbsr    shl4
        puls    a
        deca
        bne     dl11
        ldb     <XM+7
        orb     <ANY
        stb     <XM+7
        dec     <CNT
        bne     dl7
        clrd
        ldw     <DN
        beq     dl12
        incb
dl12    tst     <STICKY
        beq     dl13
        ldb     #1
dl13    std     <XM+8
        rts
* the decimal number times 2 to the B
twoto2  lbsr    twoto
        clra
        lbsr    dmul
        lbra    dtrim

        include tables.inc
        emod
eom     equ     *
        end

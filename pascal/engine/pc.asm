* pc prog       compile prog.pas into prog, which "prun prog" runs.
*
* It runs p7, then, if there were no errors, the assembler p7asm, and deletes
* prog.p, the text between them.  "pc prog.pas" is the same.  p7, p7asm, p7math
* and p7reals are in the execution directory, with prun.
*
* With BASIC defined it is bc prog: prog.bas into prog, for brun. The compiler is
* bc1 there, the assembler bcasm; crun runs both. Between them are two files,
* prog.p and prog.q.
        ifdef   BASIC
        nam     bc
        ttl     BASIC: compile and assemble
        else
        nam     pc
        ttl     Pascal: compile and assemble
        endc

F$Fork  equ     $03
F$Wait  equ     $04
F$Exit  equ     $06
I$Open  equ     $84
I$Delete equ    $87
I$Close equ     $8F
I$WritLn equ    $8C

SYS     macro
        swi2
        fcb     \1
        endm

        mod     size,name,$11,$81,start,data

nlen    rmb     1               the name's length
status  rmb     1
nm      rmb     80              the name
line    rmb     300             what a program is given
stack   rmb     300
data    equ     .

        ifdef   BASIC
name    fcs     /bc/
usage   fcc     "Usage: bc prog     compiles prog.bas into prog, for brun"
        else
name    fcs     /pc/
usage   fcc     "Usage: pc prog     compiles prog.pas into prog, for prun"
        endc
        fcb     13
ulen    equ     *-usage
        ifdef   BASIC
prun    fcc     "crun"
        else
prun    fcc     "prun"
        endc
        fcb     13
* the command lines: 1 stands for the name
        ifdef   BASIC
c1      fcc     "@bc1 "
        fcb     1
        fcc     ".bas "
        fcb     1
        fcc     ".p "
        fcb     1
        fcc     ".q"
        fcb     13
c2      fcc     "@bcasm "
        fcb     1
        fcc     ".p "
        fcb     1
        fcc     ".q "
        fcb     1
        fcb     13
c4      fcb     1
        fcc     ".q"
        fcb     13
c0      fcb     1
        fcc     ".bas"
        fcb     13
        else
c1      fcc     "@p7 "
        fcb     1
        fcc     ".pas "
        fcb     1
        fcc     ".p"
        fcb     13
c2      fcc     "@p7asm "
        fcb     1
        fcc     ".p "
        fcb     1
        fcc     " @p7math @p7reals"
        fcb     13
c0      fcb     1
        fcc     ".pas"
        fcb     13
        endc
c3      fcb     1
        fcc     ".p"
        fcb     13

start   leay    nm,u
        clrb
s1      lda     ,x+             blanks before it
        cmpa    #32
        beq     s1
s2      cmpa    #33             the name, to a blank or the line's end
        blo     s3
        sta     ,y+
        incb
        cmpb    #72
        bhs     help
        lda     ,x+
        bra     s2
s3      cmpa    #13             nothing may follow
        beq     s4
        lda     ,x+
        cmpa    #32
        beq     s3
        cmpa    #13
        bne     help
s4      cmpb    #5              .pas, or .bas, taken off
        blo     s5
        lda     -4,y
        cmpa    #'.
        bne     s5
        lda     -3,y
        anda    #$DF
        ifdef   BASIC
        cmpa    #'B
        else
        cmpa    #'P
        endc
        bne     s5
        lda     -2,y
        anda    #$DF
        cmpa    #'A
        bne     s5
        lda     -1,y
        anda    #$DF
        cmpa    #'S
        bne     s5
        subb    #4
s5      stb     nlen,u
        beq     help
        leax    c0,pcr          is it there
        lbsr    fill
        leax    line,u
        lda     #1
        SYS     I$Open
        bcs     none
        SYS     I$Close
        leax    c1,pcr
        bsr     run
        bne     quit
        leax    c2,pcr
        bsr     run
quit    stb     status,u
        ifdef   BASIC
        leax    c4,pcr
        lbsr    fill
        leax    line,u
        SYS     I$Delete
        endc
        leax    c3,pcr
        bsr     fill
        leax    line,u
        SYS     I$Delete
        ldb     status,u
none    SYS     F$Exit

help    leax    usage,pcr
        ldy     #ulen
        lda     #2
        SYS     I$WritLn
        ldb     #1
        SYS     F$Exit

* prun with the command line X; its status in B, and Z if that is 0
run     bsr     fill            Y: its length
        pshs    u
        leax    prun,pcr
        leau    line,u
        lda     #$11
        clrb
        SYS     F$Fork
        puls    u
        bcs     r9
        SYS     F$Wait
        bcs     r9
r9      tstb
        rts

* the text X, with the name in it, in line; its length in Y
fill    leay    line,u
f1      lda     ,x+
        cmpa    #1
        bne     f3
        pshs    x
        leax    nm,u
        ldb     nlen,u
f2      lda     ,x+
        sta     ,y+
        decb
        bne     f2
        puls    x
        bra     f1
f3      sta     ,y+
        cmpa    #13
        bne     f1
        pshs    u
        tfr     y,d
        subd    ,s++
        subd    #line
        tfr     d,y
        rts

        emod
size    equ     *
        end

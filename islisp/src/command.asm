* islisp: starts the P-code program @islisp0, which does the work, with the same command line:
* it becomes crun. (As ../../c/engine/cc.asm)
        nam     islisp
        ttl     ISLISP

F$Chain equ     $05
F$Exit  equ     $06

SYS     macro
        swi2
        fcb     \1
        endm

        mod     size,name,$11,$81,start,data

line    rmb     256
stack   rmb     300
data    equ     .

name    fcs     /islisp/
        fcb     1
crun    fcc     "crun"
        fcb     13
prog    fcc     "@islisp0 "
plen    equ     *-prog

start   leay    line,u
        pshs    x
        leax    prog,pcr
        ldb     #plen
s1      lda     ,x+
        sta     ,y+
        decb
        bne     s1
        puls    x
        ldb     #240            (what crun keeps is less)
s2      lda     ,x+
        sta     ,y+
        cmpa    #13
        beq     s3
        decb
        bne     s2
        lda     #13
        sta     -1,y
s3      pshs    u
        tfr     y,d
        subd    ,s++            how long it is
        tfr     d,y
        leax    crun,pcr
        lda     #$11
        clrb
        SYS     F$Chain
        SYS     F$Exit

        emod
size    equ     *
        end

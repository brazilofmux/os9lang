* A command that starts a P-code program, which does the work, with the same command line: it becomes crun. (As cc.asm)
* command.inc says which: NAME and PROG are macros, for "islisp" and "@islisp0 "
        include command.inc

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

name    NAME
        fcb     1
crun    fcc     "crun"
        fcb     13
prog    PROG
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

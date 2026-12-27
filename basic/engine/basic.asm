* basic [file]: type and run BASIC. It becomes crun with basic1, which is in the execution
* directory, as crun, brun and brunlib are.
        nam     basic
        ttl     BASIC: type and run
F$Exit  equ     $06
F$Chain equ     $05
SYS     macro
        swi2
        fcb     \1
        endm
        mod     size,name,$11,$81,start,data
line    rmb     200
stack   rmb     200
data    equ     .
name    fcs     /basic/
crun    fcc     "crun"
        fcb     13
what    fcc     "@basic1 "
start   leay    line,u
        pshs    u
        leau    what,pcr
        ldb     #8
s1      lda     ,u+
        sta     ,y+
        decb
        bne     s1
        ldb     #70             the parameters
s2      lda     ,x+
        sta     ,y+
        cmpa    #13
        beq     s3
        decb
        bne     s2
        lda     #13
        sta     ,y+
s3      puls    u
        leau    line,u
        tfr     y,d
        pshs    u
        subd    ,s++
        tfr     d,y
        leax    crun,pcr
        lda     #$11
        clrb
        SYS     F$Chain
        SYS     F$Exit
        emod
size    equ     *
        end

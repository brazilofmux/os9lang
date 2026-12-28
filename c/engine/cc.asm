* c89: starts the P-code program @cc0, which does the work, with the same command line:
* it becomes crun.  With PASCAL defined it is pc, for Pascal: cc0 is told by -pc;
* with COBOL, cobol, and -cobol
        ifdef   COBOL
        nam     cobol
        ttl     COBOL: compile and link
        else
        ifdef   PASCAL
        nam     pc
        ttl     Pascal: compile and link
        else
        nam     c89
        ttl     C: compile and link
        endc
        endc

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

        ifdef   COBOL
name    fcs     /cobol/
        else
        ifdef   PASCAL
name    fcs     /pc/
        else
name    fcs     /c89/
        endc
        endc
        fcb     1
crun    fcc     "crun"
        fcb     13
        ifdef   COBOL
prog    fcc     "@cc0 -cobol "
        else
        ifdef   PASCAL
prog    fcc     "@cc0 -pc "
        else
prog    fcc     "@cc0 "
        endc
        endc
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
        ldb     #250            (as much as crun keeps, and more)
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

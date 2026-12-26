* shared by prun and brun: the heap: a block taken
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
nomem   ldb     #E.MEM
        lbra    rterr

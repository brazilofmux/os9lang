* The memory from ARRB up is for arrays and files, in blocks: size, owner or 1 (0: free),
* and what they are for. It is in the native parts that need it
* a block of D bytes, all 0: X
aget    addd    #4
        bcs     agbig
        std     <T0
        ldx     <ARRB
ag1     cmpx    <ATOP
        bhs     ag4
        ldd     2,x
        bne     ag3
        ldd     ,x              free: with those behind it that are free too
ag2     leay    d,x
        cmpy    <ATOP
        bhs     ag2a
        ldw     2,y
        bne     ag2a
        addd    ,y
        std     ,x
        bra     ag2
ag2a    ldd     ,x
        cmpd    <T0
        blo     ag3
        subd    <T0             what is over stays free
        cmpd    #4
        blo     ag2b
        std     ,x
        leax    d,x
        ldd     <T0
        std     ,x
ag2b    ldd     <T0
        bra     ag6
ag3     ldd     ,x
        leax    d,x
        bra     ag1
ag4     ldd     <ARRB           none: below them all
        subd    <T0
        blo     ag5
        cmpd    <SPTR
        bhi     ag5a
ag5     lbsr    sgc
        ldd     <ARRB
        subd    <T0
        blo     agbig
        cmpd    <SPTR
        bls     agbig
ag5a    std     <ARRB
        tfr     d,x
        ldd     <T0
        std     ,x
ag6     ldd     #1
        std     2,x
        ldw     <T0
        subw    #4
        leax    4,x
        pshs    x
        clr     ,-s
        tfm     s,x+
        leas    1,s
        puls    x,pc
agbig   ldb     #7
        lbra    rterr
* the block of X is free. The lowest ones: the strings may have that
agive   clrd
        std     -2,x
        leax    -4,x
        cmpx    <ARRB
        bne     av9
av1     ldd     ,x
        leax    d,x
        stx     <ARRB
        cmpx    <ATOP
        bhs     av9
        ldd     2,x
        beq     av1
av9     rts

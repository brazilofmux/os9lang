* shared by prun and brun: the heap: a block given back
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

